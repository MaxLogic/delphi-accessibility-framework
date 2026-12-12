unit MaxLogic.Accessibility.TmsAdvStringGridAdapters;

interface

uses
  AdvGrid,
  MaxLogic.Accessibility.Scanner;

type
  TAccessibilityTmsAdvStringGridAdapters = record
  public
    class procedure RegisterAdapters(const aRegistry: IAccessibilityAdapterRegistry); static;
    class procedure SetGridHeadersFromNative(aGrid: TAdvStringGrid); static;
  end;

implementation

uses
  System.Classes, System.Diagnostics, System.Generics.Collections, System.Math, System.StrUtils, System.SysUtils,
  System.Types, System.TypInfo, System.Variants,
  Winapi.ActiveX, Winapi.Windows,
  Vcl.ComCtrls, Vcl.Controls, Vcl.Forms, Vcl.Grids,
  AdvHTML, AdvObj, AsgHTMLE, BaseGrid,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.UIAutomationCore,
  MaxLogic.Accessibility.VclAdapters;

type
  TAccessibilityAdvStringGridAccess = class(TAdvStringGrid);
  TAccessibilityPeerStringGridAccess = class(TStringGrid);

  TGridCellPolicyGuard = class(TComponent)
  private
    fGrid: TAdvStringGrid;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    constructor Create(aGrid: TAdvStringGrid); reintroduce;
    property Grid: TAdvStringGrid read fGrid;
  end;

  TGridSelectionAxis = (saRow, saColumn);

  TGridSelectionSnapshot = class(TComponent)
  private
    fGrid: TStringGrid;
    fPosition: TPoint;
    fSelection: TGridRect;
    fSelectionBounds: TRect;
    fSelectedRows: TArray<Integer>;
    fViewport: TPoint;
    function RestoreDisjunctRows(aGrid: TAdvStringGrid): Boolean;
    function RestoreSelection: Boolean;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    constructor Create(aGrid: TStringGrid); reintroduce;
    function Restore: Boolean;
    property Grid: TStringGrid read fGrid;
  end;

  TAdvStringGridAdapter = class(TInterfacedObject, IAccessibilityControlAdapter, IAccessibilityVclProviderAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  TAccessibilityAdvStringGridProvider = class;

  TAccessibilityAdvStringGridCellProvider = class(TAccessibilityGridTableItemProvider, IGridItemProvider,
    ISelectionItemProvider)
  private
    fGrid: TAdvStringGrid;
    fGridProvider: TAccessibilityAdvStringGridProvider;
    function IsVisibleCell: Boolean;
    function GetContainingGrid(out aRetVal: IRawElementProviderSimple): HResult;
    function IsCurrentSelection: Boolean;
    function SelectCore: HResult;
    function MoveSelectionAxis(const aChain: TObjectList<TGridSelectionSnapshot>; aAxis: TGridSelectionAxis;
      aTarget: Integer): HResult;
    function SelectionTargetExists: Boolean;
    function SelectWithRollback(aUseCoordinateSetters: Boolean): HResult;
  protected
    function CanReadCellDescription: Boolean; override;
    function CellDescriptionIsVisible: Boolean; override;
    function CellIsMasked: Boolean; override;
    function ReadCellText(aAllowMasked: Boolean): string; override;
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    function DoSetFocus: HResult; override;
  public
    constructor Create(aGridProvider: TAccessibilityAdvStringGridProvider; aGrid: TAdvStringGrid; aCol: Integer;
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

  TGridCellLayout = record
    Base: TPoint;
    Span: TPoint;
    HasMerge: Boolean;
    IsBase: Boolean;
  end;

  TGridScalarLayout = record
    FixedRightCols: Integer;
    FixedFooters: Integer;
    HiddenRows: Integer;
    HiddenColumns: Integer;
    GroupColumn: Integer;
    FilterActive: Boolean;
    FloatingFooterVisible: Boolean;
    SearchFooterVisible: Boolean;
    procedure Capture(aGrid: TAdvStringGrid);
    function Matches(aGrid: TAdvStringGrid): Boolean; inline;
  end;

  TAccessibilityAdvStringGridProvider = class(TAccessibilityGridTableProvider, IAccessibilityVclControlProviderInfo,
    IAccessibilityFocusedItemProvider, IGridProvider, ISelectionProvider)
  private
    fCells: TDictionary<Int64, IAccessibilityProviderNode>;
    fGrid: TAdvStringGrid;
    fHelpText: string;
    fLiveHelpText: Boolean;
    fLiveName: Boolean;
    fName: string;
    fPreparedCellLayout: TArray<TGridCellLayout>;
    fPreparedNoMergesOrControls: Boolean;
    fPreparedScalars: TGridScalarLayout;
    fPreparedExact: Boolean;
    fPreparedValid: Boolean;
    fPreparationWatch: TAccessibilityGridPreparationWatch;
    fPreparedViewport: TAccessibilityGridViewport;
    fProviderRuntimeId: Integer;
    fUiaApi: IAccessibilityUiaApi;
    function CellBelongsToMerge(aCol: Integer; aRow: Integer; const aBaseCell: TPoint): Boolean;
    function CellProvider(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
    function CellIsMasked(aCol, aRow: Integer): Boolean;
    function CellText(aCol: Integer; aRow: Integer; aAllowMasked: Boolean = False): string;
    function ChildrenPreparationIsCurrent: Boolean;
    function CheckCellLayout(aRemember: Boolean): Boolean;
    function CurrentProviderCell: TPoint;
    function TryGetFocusableCell(out aCell: TPoint): Boolean;
    function CreateSelectionArray(const aProvider: IRawElementProviderSimple): PSafeArray;
    function EnsureCellProvider(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
    function EnsureCellProviderDirect(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
    procedure EnsureVisibleCellProvider(aCol: Integer; aRow: Integer; aMetricsEnabled: Boolean;
      var aCellProbeCount: Integer; var aCreatedCount: Integer);
    function GridOwnsFocus: Boolean;
    function HitCell(const aPoint: TPoint; aCol: Integer; aRow: Integer): TPoint;
    function IsAccessibleCell(aCol: Integer; aRow: Integer): Boolean;
    function IsVisibleCell(aCol: Integer; aRow: Integer): Boolean;
    function MergeBaseCell(aCol: Integer; aRow: Integer): TPoint;
    function MergeBaseIsVisible(const aBaseCell: TPoint): Boolean;
    function MergeRepresentativeForMarker(aCol: Integer; aRow: Integer): TPoint;
    function NormalizedCell(aCol: Integer; aRow: Integer): TPoint;
    function PointHitsCell(const aPoint: TPoint; const aExpectedCell: TPoint): Boolean;
    function RealCell(aCol: Integer; aRow: Integer): TPoint;
    function VisibleCellRect(aCol: Integer; aRow: Integer; out aRect: TRect): Boolean;
    function VisibleColumnSpan(aCol: Integer; aRow: Integer): Integer;
    function VisibleRowSpan(aCol: Integer; aRow: Integer): Integer;
    procedure RefreshVisibleCells;
    procedure RememberChildrenPreparation;
  protected
    function CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean; override;
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    function DoSetFocus: HResult; override;
    function HeaderDisplayIndex(aAxis: TGridHeaderAxis; aIndex: Integer): Integer; override;
    function HeaderLogicalCell(aCol, aRow: Integer): TPoint; override;
    function HeaderRepresentative(aCol, aRow: Integer): TPoint; override;
    function HeaderProviderAt(aCol, aRow: Integer): IAccessibilityProviderNode; override;
    procedure PrepareChildrenForNavigation; override;
    procedure PrepareForOwnerDisconnect; override;
  public
    constructor Create(aGrid: TAdvStringGrid; aRuntimeId: Integer; const aName: string; const aHelpText: string;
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

constructor TGridCellPolicyGuard.Create(aGrid: TAdvStringGrid);
begin
  inherited Create(nil);
  fGrid := aGrid;
  aGrid.FreeNotification(Self);
end;

procedure TGridCellPolicyGuard.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fGrid) then
  begin
    fGrid := nil;
  end;
end;

constructor TGridSelectionSnapshot.Create(aGrid: TStringGrid);
var
  i: Integer;
  lAdvGrid: TAdvStringGrid;
begin
  inherited Create(nil);
  fGrid := aGrid;
  fGrid.FreeNotification(Self);
  fPosition := Point(fGrid.Col, fGrid.Row);
  fViewport := Point(fGrid.LeftCol, fGrid.TopRow);
  fSelection := fGrid.Selection;
  fSelectionBounds := TRect(fSelection);
  // The Selection getter normalizes the rectangle. The setter expects anchor, then current cell.
  if fPosition.X = fSelection.Left then
  begin
    fSelection.Left := fSelection.Right;
  end;
  if fPosition.Y = fSelection.Top then
  begin
    fSelection.Top := fSelection.Bottom;
  end;
  fSelection.Right := fPosition.X;
  fSelection.Bottom := fPosition.Y;
  if aGrid is TAdvStringGrid then
  begin
    lAdvGrid := TAdvStringGrid(aGrid);
    if lAdvGrid.MouseActions.DisjunctRowSelect then
    begin
      SetLength(fSelectedRows, lAdvGrid.SelectedRowCount);
      for i := 0 to High(fSelectedRows) do
      begin
        fSelectedRows[i] := lAdvGrid.SelectedRow[i];
      end;
      TArray.Sort<Integer>(fSelectedRows);
    end;
  end;
end;

procedure TGridSelectionSnapshot.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited;
  if (aOperation = opRemove) and (aComponent = fGrid) then
  begin
    fGrid := nil;
  end;
end;

function TGridSelectionSnapshot.RestoreDisjunctRows(aGrid: TAdvStringGrid): Boolean;
var
  i: Integer;
  lIndex: NativeInt;
  lRow: Integer;
begin
  Result := True;
  for i := aGrid.SelectedRowCount - 1 downto 0 do
  begin
    lRow := aGrid.SelectedRow[i];
    if (lRow >= 0) and not TArray.BinarySearch<Integer>(fSelectedRows, lRow, lIndex) then
    begin
      aGrid.RowSelect[lRow] := False;
      if fGrid = nil then
      begin
        Exit(False);
      end;
      Result := Result and not aGrid.RowSelect[lRow];
    end;
  end;
  for lRow in fSelectedRows do
  begin
    if (lRow >= aGrid.RowCount + aGrid.NumHiddenRows) or (lRow < 0) then
    begin
      Result := False;
    end else if not aGrid.RowSelect[lRow] then
    begin
      aGrid.RowSelect[lRow] := True;
      if fGrid = nil then
      begin
        Exit(False);
      end;
      Result := Result and aGrid.RowSelect[lRow];
    end;
  end;
end;

function TGridSelectionSnapshot.Restore: Boolean;
var
  lAdvGrid: TAdvStringGrid;
  lMoveRowOnScroll: Boolean;
  lRestoredSelection: Boolean;
  lScrollHorizontal: Boolean;
  lScrollVertical: Boolean;
begin
  if fGrid = nil then
  begin
    Exit(False);
  end;

  lMoveRowOnScroll := False;
  lScrollHorizontal := False;
  lScrollVertical := False;
  if fGrid is TAdvStringGrid then
  begin
    lAdvGrid := fGrid as TAdvStringGrid;
    lScrollHorizontal := lAdvGrid.SyncGrid.ScrollHorizontal;
    lScrollVertical := lAdvGrid.SyncGrid.ScrollVertical;
    lMoveRowOnScroll := lAdvGrid.Navigation.MoveRowOnScroll;
    // The grids can have distinct viewports even in a cyclic synchronization chain.
    lAdvGrid.SyncGrid.ScrollHorizontal := False;
    lAdvGrid.SyncGrid.ScrollVertical := False;
    lAdvGrid.Navigation.MoveRowOnScroll := False;
  end;
  try
    lRestoredSelection := RestoreSelection;
    if (fGrid = nil) or (fViewport.X >= fGrid.ColCount) or (fViewport.Y >= fGrid.RowCount) then
    begin
      Exit(False);
    end;
    fGrid.LeftCol := fViewport.X;
    if fGrid = nil then
    begin
      Exit(False);
    end;
    fGrid.TopRow := fViewport.Y;
    Result := lRestoredSelection and (fGrid <> nil) and (fGrid.Col = fPosition.X) and (fGrid.Row = fPosition.Y) and
      (TRect(fGrid.Selection) = fSelectionBounds) and (fGrid.LeftCol = fViewport.X) and (fGrid.TopRow = fViewport.Y);
  finally
    if fGrid is TAdvStringGrid then
    begin
      lAdvGrid := fGrid as TAdvStringGrid;
      lAdvGrid.Navigation.MoveRowOnScroll := lMoveRowOnScroll;
      lAdvGrid.SyncGrid.ScrollVertical := lScrollVertical;
      lAdvGrid.SyncGrid.ScrollHorizontal := lScrollHorizontal;
    end;
  end;
end;

function TGridSelectionSnapshot.RestoreSelection: Boolean;
var
  lRestoredRows: Boolean;
begin
  if (fGrid = nil) or (fPosition.X >= fGrid.ColCount) or (fPosition.Y >= fGrid.RowCount) then
  begin
    Exit(False);
  end;
  if (fGrid.Col <> fPosition.X) or (fGrid.Row <> fPosition.Y) then
  begin
    // Restore each grid independently. Its application veto still applies.
    if fGrid is TAdvStringGrid then
    begin
      TAccessibilityAdvStringGridAccess(fGrid).GotoCellInt(fPosition.X, fPosition.Y);
    end else begin
      // VCL's coordinate setters use FocusCell, which also updates the editor and calls OnClick.
      TAccessibilityPeerStringGridAccess(fGrid).FocusCell(fPosition.X, fPosition.Y, True);
    end;
  end;

  lRestoredRows := fGrid <> nil;
  if (fGrid is TAdvStringGrid) and TAdvStringGrid(fGrid).MouseActions.DisjunctRowSelect then
  begin
    lRestoredRows := RestoreDisjunctRows(TAdvStringGrid(fGrid));
  end;
  if (fGrid = nil) or (fGrid.Col <> fPosition.X) or (fGrid.Row <> fPosition.Y) then
  begin
    Exit(False);
  end;
  if (fSelection.Left >= fGrid.ColCount) or (fSelection.Top >= fGrid.RowCount) then
  begin
    Exit(False);
  end;
  if TRect(fGrid.Selection) <> fSelectionBounds then
  begin
    fGrid.Selection := fSelection;
  end;
  Result := lRestoredRows;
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

function IsNonEmptyRect(const aRect: TRect): Boolean;
begin
  Result := (aRect.Width > 0) and (aRect.Height > 0);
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

  lControl := TWinControl(aControl); //PALOFF STWA6 guarded by is TWinControl
  if not lControl.HandleAllocated or not IsWindowVisible(lControl.Handle) then
  begin
    Exit;
  end;

  lWindow := FindVCLWindow(aPoint);
  Result := (lWindow = lControl) or ((lWindow <> nil) and lControl.ContainsControl(lWindow));
end;

function TAdvStringGridAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  if aControl is TAdvStringGrid then
  begin
    Result := TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText);
  end else begin
    Result := TAccessibilityControlInfo.Omit;
  end;
end;

function TAdvStringGridAdapter.CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityAdvStringGridProvider.Create(aControl as TAdvStringGrid, aRuntimeId, aName, aHelpText,
    aApi) as IAccessibilityProviderNode;
end;

function TAccessibilityAdvStringGridCellProvider.AddToSelection: HResult;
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

function TAccessibilityAdvStringGridCellProvider.CellIsMasked: Boolean;
begin
  Result := not IsDisconnected and (fGridProvider <> nil) and fGridProvider.CellIsMasked(fCol, fRow);
end;

function TAccessibilityAdvStringGridCellProvider.ReadCellText(aAllowMasked: Boolean): string;
begin
  if fGridProvider = nil then
  begin
    Exit('');
  end;

  Result := fGridProvider.CellText(fCol, fRow, aAllowMasked);
end;

constructor TAccessibilityAdvStringGridCellProvider.Create(aGridProvider: TAccessibilityAdvStringGridProvider;
  aGrid: TAdvStringGrid; aCol: Integer; aRow: Integer; const aRuntimeId: array of Integer;
  const aApi: IAccessibilityUiaApi);
begin
  inherited CreateTableItem(aGridProvider, aGrid, aCol, aRow, aRuntimeId, aApi);
  fGridProvider := aGridProvider;
  fGrid := aGrid;
  SetStringProperty(UIA_ClassNamePropertyId, 'TAdvStringGridCell');
  SetStringProperty(UIA_HelpTextPropertyId, '');
end;

function TAccessibilityAdvStringGridCellProvider.CellDescriptionIsVisible: Boolean;
begin
  Result := IsVisibleCell;
end;

function TAccessibilityAdvStringGridCellProvider.CanReadCellDescription: Boolean;
begin
  Result := TAccessibilityEditProtection.ProcessAllowsReadback or not CellIsMasked;
end;

function TAccessibilityAdvStringGridCellProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lCellRect: TRect;
  lTopLeft: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if (fGrid = nil) or (fGridProvider = nil) or IsDisconnected or not ControlIsInActiveVisibleTree(fGrid) then
  begin
    Exit;
  end;

  if not fGridProvider.VisibleCellRect(fCol, fRow, lCellRect) then
  begin
    Exit;
  end;

  lTopLeft := fGrid.ClientToScreen(lCellRect.TopLeft);
  aValue.Left := lTopLeft.X;
  aValue.Top := lTopLeft.Y;
  aValue.Width := lCellRect.Width;
  aValue.Height := lCellRect.Height;
  Result := True;
end;

function TAccessibilityAdvStringGridCellProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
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

function TAccessibilityAdvStringGridCellProvider.DoSetFocus: HResult;
begin
  Result := UIA_E_NOTSUPPORTED;
end;

function TAccessibilityAdvStringGridCellProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
var
  lCurrentCell: TPoint;
begin
  Result := True;
  case aPropertyId of
    UIA_IsOffscreenPropertyId:
      aValue := not IsVisibleCell;
    UIA_HasKeyboardFocusPropertyId:
      aValue := (fGridProvider <> nil) and fGridProvider.GridOwnsFocus and
        fGridProvider.TryGetFocusableCell(lCurrentCell) and (lCurrentCell.X = fCol) and (lCurrentCell.Y = fRow);
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

function TAccessibilityAdvStringGridCellProvider.Get_Column(out aRetVal: Integer): HResult;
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

function TAccessibilityAdvStringGridCellProvider.Get_ColumnSpan(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_ColumnSpan');
    aRetVal := 1;
    if IsDisconnected or (fGrid = nil) or (fGridProvider = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fGridProvider.VisibleColumnSpan(fCol, fRow);
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_ColumnSpan', ExceptObject);
    aRetVal := 1;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityAdvStringGridCellProvider.Get_ContainingGrid(out aRetVal: IRawElementProviderSimple):
  HResult;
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

function TAccessibilityAdvStringGridCellProvider.GetContainingGrid(out aRetVal: IRawElementProviderSimple):
  HResult;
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

function TAccessibilityAdvStringGridCellProvider.Get_IsSelected(out aRetVal: BOOL): HResult;
var
  lCurrentCell: TPoint;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelected');
    aRetVal := False;
    if IsDisconnected or (fGridProvider = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    lCurrentCell := fGridProvider.CurrentProviderCell;
    if (lCurrentCell.X = fCol) and (lCurrentCell.Y = fRow) then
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

function TAccessibilityAdvStringGridCellProvider.Get_Row(out aRetVal: Integer): HResult;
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

function TAccessibilityAdvStringGridCellProvider.Get_RowSpan(out aRetVal: Integer): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_RowSpan');
    aRetVal := 1;
    if IsDisconnected or (fGrid = nil) or (fGridProvider = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fGridProvider.VisibleRowSpan(fCol, fRow);
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_RowSpan', ExceptObject);
    aRetVal := 1;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityAdvStringGridCellProvider.Get_SelectionContainer(out aRetVal: IRawElementProviderSimple):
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

function TAccessibilityAdvStringGridCellProvider.IsVisibleCell: Boolean;
begin
  Result := (fGridProvider <> nil) and fGridProvider.IsVisibleCell(fCol, fRow);
end;

function TAccessibilityAdvStringGridCellProvider.RemoveFromSelection: HResult;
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

function TAccessibilityAdvStringGridCellProvider.Select: HResult;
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

function TAccessibilityAdvStringGridCellProvider.IsCurrentSelection: Boolean;
var
  lCurrentCell: TPoint;
begin
  if goRowSelect in fGrid.Options then
  begin
    Exit(fGrid.Row = fRow);
  end;
  lCurrentCell := fGridProvider.CurrentProviderCell;
  Result := (lCurrentCell.Y = fRow) and (lCurrentCell.X = fCol);
end;

function SynchronizedPeer(aGrid: TStringGrid): TStringGrid;
var
  lAdvGrid: TAdvStringGrid;
begin
  Result := nil;
  if aGrid is TAdvStringGrid then
  begin
    lAdvGrid := aGrid as TAdvStringGrid;
    if lAdvGrid.SyncGrid.SelectionRow or lAdvGrid.SyncGrid.SelectionColumn or
      lAdvGrid.SyncGrid.ScrollVertical or lAdvGrid.SyncGrid.ScrollHorizontal then
    begin
      Result := lAdvGrid.SyncGrid.Grid;
    end;
  end;
end;

function TAccessibilityAdvStringGridCellProvider.SelectCore: HResult;
var
  lHasPeer: Boolean;
  lUseCoordinateSetters: Boolean;
begin
  if IsDisconnected or (fGrid = nil) or not IsVisibleCell then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;
  if IsCurrentSelection then
  begin
    Exit(S_OK);
  end;

  lHasPeer := SynchronizedPeer(fGrid) <> nil;
  lUseCoordinateSetters := fGrid.MouseActions.DisjunctRowSelect or
    (lHasPeer and (fGrid.SyncGrid.SelectionRow or fGrid.SyncGrid.SelectionColumn));
  Result := SelectWithRollback(lUseCoordinateSetters);
end;

function GridCoordinate(aGrid: TStringGrid; aAxis: TGridSelectionAxis): Integer;
begin
  if aAxis = saRow then
  begin
    Exit(aGrid.Row);
  end;

  Result := aGrid.Col;
end;

function TAccessibilityAdvStringGridCellProvider.MoveSelectionAxis(
  const aChain: TObjectList<TGridSelectionSnapshot>; aAxis: TGridSelectionAxis; aTarget: Integer): HResult;
var
  i: Integer;
  lAdvGrid: TAdvStringGrid;
  lExpected: Integer;
  lGrid: TStringGrid;
  lNewRequest: Boolean;
  lPrevious: TArray<Integer>;
begin
  SetLength(lPrevious, aChain.Count);
  for i := 0 to Pred(aChain.Count) do
  begin
    lGrid := aChain[i].Grid;
    if lGrid = nil then
    begin
      Exit(E_FAIL);
    end;
    lPrevious[i] := GridCoordinate(lGrid, aAxis);
  end;

  if aAxis = saRow then
  begin
    fGrid.Row := aTarget;
  end else begin
    fGrid.Col := aTarget;
  end;
  if aChain[0].Grid = nil then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  // A TMS setter forwards the resulting coordinate if it received a different request.
  // Each peer can reject that coordinate or stop forwarding when it has already reached it.
  for i := 0 to Pred(aChain.Count) do
  begin
    lGrid := aChain[i].Grid;
    if lGrid = nil then
    begin
      Exit(E_FAIL);
    end;
    lExpected := aTarget;
    if (i > 0) and (aAxis = saRow) and (lGrid is TAdvStringGrid) then
    begin
      lExpected := Max(aTarget, lGrid.FixedRows);
      lNewRequest := lPrevious[i] <> lExpected;
    end else begin
      lNewRequest := lPrevious[i] <> aTarget;
      if (aAxis = saColumn) and (goRowSelect in lGrid.Options) then
      begin
        lExpected := lGrid.FixedCols;
      end;
    end;
    if GridCoordinate(lGrid, aAxis) <> lExpected then
    begin
      Exit(E_FAIL);
    end;
    if not lNewRequest or (i = Pred(aChain.Count)) or not (lGrid is TAdvStringGrid) then
    begin
      Break;
    end;
    lAdvGrid := lGrid as TAdvStringGrid;
    if ((aAxis = saRow) and not lAdvGrid.SyncGrid.SelectionRow) or
      ((aAxis = saColumn) and not lAdvGrid.SyncGrid.SelectionColumn) then
    begin
      Break;
    end;
    if lAdvGrid.SyncGrid.Grid <> aChain[i + 1].Grid then
    begin
      Exit(E_FAIL);
    end;
    aTarget := lExpected;
  end;

  Result := S_OK;
end;

function RestoreSelectionChain(const aChain: TObjectList<TGridSelectionSnapshot>): Boolean;
var
  i: Integer;
  lPeerRestored: Boolean;
  lRestored: Boolean;
  lSourceRestored: Boolean;
begin
  lSourceRestored := False;
  lPeerRestored := True;
  for i := 0 to Pred(aChain.Count) do
  begin
    try
      lRestored := aChain[i].Restore;
    except
      TAccessibilityDiagnostics.LogBoundaryException('TMS grid selection rollback', ExceptObject);
      lRestored := False;
    end;
    if (i > 0) and (aChain[i].Grid = nil) then
    begin
      TAccessibilityDiagnostics.Log(Format('TMS grid selection rollback skipped destroyed peer %d', [i + 1]));
      Continue;
    end;
    if not lRestored then
    begin
      TAccessibilityDiagnostics.Log(Format('TMS grid selection rollback failed at grid %d', [i + 1]));
    end;
    if i = 0 then
    begin
      lSourceRestored := lRestored;
    end else begin
      lPeerRestored := lPeerRestored and lRestored;
    end;
  end;
  Result := lSourceRestored and lPeerRestored;
  if not Result then
  begin
    TAccessibilityDiagnostics.Log(Format('TMS grid selection rollback failed (source restored=%s, peer restored=%s)',
      [BoolToStr(lSourceRestored, True), BoolToStr(lPeerRestored, True)]));
  end;
end;

function TAccessibilityAdvStringGridCellProvider.SelectionTargetExists: Boolean;
var
  lRealCell: TPoint;
begin
  if (fCol >= fGrid.ColCount) or (fRow >= fGrid.RowCount) then
  begin
    Exit(False);
  end;
  lRealCell := fGridProvider.RealCell(fCol, fRow);
  Result := not fGrid.IsHiddenColumn(lRealCell.X) and not fGrid.IsHiddenRow(fGrid.RealRowIndex(fRow));
end;

function TAccessibilityAdvStringGridCellProvider.SelectWithRollback(aUseCoordinateSetters: Boolean): HResult;
var
  lAffected: TList<TWinControl>;
  lChain: TObjectList<TGridSelectionSnapshot>;
  lCommitted: Boolean;
  lEventPause: IInterface;
  lGrid: TStringGrid;
  lGridNode: IAccessibilityProviderNode;
begin
  lGridNode := fGridProvider;
  lChain := TObjectList<TGridSelectionSnapshot>.Create;
  try
    lAffected := TList<TWinControl>.Create;
    try
      lGrid := fGrid;
      while (lGrid <> nil) and not lAffected.Contains(lGrid) do
      begin
        lChain.Add(TGridSelectionSnapshot.Create(lGrid));
        lAffected.Add(lGrid);
        lGrid := SynchronizedPeer(lGrid);
      end;
      lEventPause := TAccessibilityGridSelectionEvents.Pause(lAffected.ToArray);
    finally
      lAffected.Free;
    end;

    lCommitted := False;
    try
      if aUseCoordinateSetters then
      begin
        Result := MoveSelectionAxis(lChain, saRow, fRow);
        if Result = S_OK then
        begin
          if not (goRowSelect in fGrid.Options) then
          begin
            Result := MoveSelectionAxis(lChain, saColumn, fCol);
          end;
        end;
      end else begin
        // GotoCellInt validates both coordinates together, unlike the two setters.
        TAccessibilityAdvStringGridAccess(fGrid).GotoCellInt(fCol, fRow);
        Result := S_OK;
      end;
      if Result = S_OK then
      begin
        // A callback can prune this provider by scrolling. The live selection still determines the result.
        if (lChain[0].Grid = nil) or lGridNode.IsDisconnected or not SelectionTargetExists then
        begin
          Result := UIA_E_ELEMENTNOTAVAILABLE;
        end else if not ((fGrid.Row = fRow) and (fGrid.Col = fCol)) and not IsCurrentSelection then
        begin
          Result := E_FAIL;
        end;
      end;
      lCommitted := Result = S_OK;
    finally
      if not lCommitted and not RestoreSelectionChain(lChain) then
      begin
        Result := E_ABORT;
      end;
    end;
  finally
    lEventPause := nil;
    lChain.Free;
  end;
end;

function TAccessibilityAdvStringGridProvider.CellProvider(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
begin
  if not fCells.TryGetValue(CellKey(aCol, aRow), Result) then
  begin
    Result := nil;
  end else if Result.IsDisconnected then
  begin
    Result := nil;
  end;
end;

function TAccessibilityAdvStringGridProvider.CellBelongsToMerge(aCol: Integer; aRow: Integer;
  const aBaseCell: TPoint): Boolean;
var
  lCandidateBase: TPoint;
  lMarkerCell: TPoint;
  lRealCell: TPoint;
begin
  Result := False;
  if (fGrid = nil) or (aCol < 0) or (aCol >= fGrid.ColCount) or (aRow < 0) or (aRow >= fGrid.RowCount) then
  begin
    Exit;
  end;

  lRealCell := RealCell(aCol, aRow);
  if fGrid.IsMergedNonBaseCell(lRealCell.X, lRealCell.Y) then
  begin
    lMarkerCell := fGrid.BaseCell(lRealCell.X, lRealCell.Y);
    lCandidateBase := Point(lMarkerCell.X, fGrid.RealRowIndex(aRow) - (aRow - lMarkerCell.Y));
  end else begin
    lCandidateBase := Point(lRealCell.X, fGrid.RealRowIndex(aRow));
  end;

  Result := (lCandidateBase.X = aBaseCell.X) and (lCandidateBase.Y = aBaseCell.Y);
end;

function AdvGridMergeBase(aGrid: TAdvStringGrid; aStoredCol, aRow: Integer): TPoint;
var
  lMarker: TPoint;
begin
  lMarker := aGrid.BaseCell(aStoredCol, aRow);
  Result := Point(lMarker.X, aGrid.RealRowIndex(lMarker.Y));
  if aGrid.IsMergedNonBaseCell(aStoredCol, aRow) then
  begin
    Result.Y := aGrid.RealRowIndex(aRow) - (aRow - lMarker.Y);
  end;
end;

function AdvGridStorageColumn(aGrid: TStringGrid; aDisplayCol: Integer): Integer;
begin
  Result := (aGrid as TAdvStringGrid).RealColIndex(aDisplayCol);
end;

function StringHasMarkupOrRtf(const aText: string): Boolean;
var
  lChar: PChar;
  lEnd: PChar;
begin
  if aText = '' then
  begin
    Exit(False);
  end;
  lChar := PChar(aText);
  lEnd := lChar + Length(aText);
  while lChar < lEnd do
  begin
    if (lChar^ = '<') or (lChar^ = '{') then
    begin
      Exit(True);
    end;
    Inc(lChar);
  end;
  Result := False;
end;

function TryReadAdvGridPasswordControl(const aText: string; out aValue: string): Boolean;
var
  lClose: Integer;
  lControlHeight: string;
  lControlId: string;
  lControlLength: string;
  lControlProp: string;
  lControlType: string;
  lControlWidth: string;
  lOpen: Integer;
  lUpperText: string;
begin
  aValue := '';
  if (aText = '') or (Pos('<', aText) = 0) or not AsgHTMLE.HasHTMLControl(aText) then
  begin
    Exit(False);
  end;
  lUpperText := UpperCase(aText);
  lOpen := Pos('<CONTROL ', lUpperText);
  while lOpen > 0 do
  begin
    lClose := PosEx('>', lUpperText, lOpen);
    if lClose = 0 then
    begin
      Break;
    end;
    AsgHTMLE.ParseControl(Copy(aText, lOpen, lClose - lOpen + 1), lControlType, lControlId, aValue,
      lControlWidth, lControlHeight, lControlProp, lControlLength);
    if lControlType = 'PASSWORD' then
    begin
      Exit(True);
    end;
    lOpen := PosEx('<CONTROL ', lUpperText, Succ(lClose));
  end;
  aValue := '';
  Result := False;
end;

function AdvGridColumnEditor(aGrid: TAdvStringGrid; aCol: Integer): TEditorType;
var
  lClass: TClass;
  lColumns: TCollection;
  lItem: TCollectionItem;
  lProp: PPropInfo;
begin
  Result := aGrid.DefaultEditor;
  lClass := aGrid.ClassType;
  while (lClass <> nil) and (lClass <> TAdvStringGrid) do
  begin
    if (lClass.ClassNameIs('TAdvColumnGrid') and SameText(lClass.UnitName, 'AdvCGrid')) or
      (lClass.ClassNameIs('TDBAdvGrid') and SameText(lClass.UnitName, 'DBAdvGrid')) then
    begin
      // Read the vendor's published collection. GetCellEditor can change the active EditLink and FloatFormat.
      lColumns := GetObjectProp(aGrid, GetPropInfo(lClass, 'Columns'), TCollection) as TCollection;
      if (lColumns <> nil) and (aCol < lColumns.Count) then
      begin
        lItem := lColumns.Items[aCol];
        lProp := GetPropInfo(lItem, 'Editor');
        if (lProp <> nil) and (lProp.PropType^ = TypeInfo(TEditorType)) then
        begin
          Result := TEditorType(GetOrdProp(lItem, lProp));
        end;
      end;
      Exit;
    end;
    lClass := lClass.ClassParent;
  end;
end;

function AdvGridEditorOrDisplayIsMasked(aGrid: TAdvStringGrid; aGuard: TGridCellPolicyGuard;
  aCol, aRow: Integer): Boolean;
var
  lEditor: TEditorType;
  lMasked: Boolean;
begin
  lMasked := False;
  TAccessibilityAdvStringGridAccess(aGrid).GetCellPassword(aCol, aRow, lMasked); //PALOFF STWA6 access class preserves the runtime type
  if lMasked or (aGuard.Grid = nil) then
  begin
    Exit(True);
  end;
  if (aCol < aGrid.FixedCols) or (aRow < aGrid.FixedRows) then
  begin
    Exit(False);
  end;
  lEditor := AdvGridColumnEditor(aGrid, aCol);
  if Assigned(aGrid.OnGetEditorType) then
  begin
    aGrid.OnGetEditorType(aGrid, aCol, aRow, lEditor);
  end;
  Result := (lEditor = edPassword) or (aGuard.Grid = nil);
end;

function AdvGridCellIsMasked(aGrid: TStringGrid; aStoredCol, aRow: Integer): Boolean;
var
  lBase: TPoint;
  lCol: Integer;
  lGrid: TAdvStringGrid;
  lGuard: TGridCellPolicyGuard;
  lMarker: TPoint;
  lRealRow: Integer;
  lRow: Integer;
  lSpan: TPoint;

  function HasPasswordControl(aCol, aRealRow: Integer): Boolean;
  var
    lDisplayText: string;
    lValue: string;
  begin
    Result := TryReadAdvGridPasswordControl(lGrid.AllGridCells[aCol, aRealRow], lValue);
    if not Result and (lGuard <> nil) and (Assigned(lGrid.OnGetDisplText) or Assigned(lGrid.OnGetDisplWideText)) then
    begin
      lDisplayText := lGrid.AllCells[aCol, aRealRow];
      Result := (lGuard.Grid = nil) or TryReadAdvGridPasswordControl(lDisplayText, lValue);
    end;
  end;

begin
  lGrid := aGrid as TAdvStringGrid;
  if (aStoredCol < 0) or (aStoredCol >= lGrid.AllColCount) or (aRow < 0) or (aRow >= lGrid.RowCount) then
  begin
    Exit(True);
  end;
  lGuard := nil;
  try
    if (lGrid.ClassType = TAdvStringGrid) and
      (TAccessibilityAdvStringGridAccess(lGrid).FMergeCount = 0) and //PALOFF STWA6 protected merge-count check
      not Assigned(lGrid.OnIsPasswordCell) and not Assigned(lGrid.OnGetEditorType) and
      not Assigned(lGrid.OnGetDisplText) and not Assigned(lGrid.OnGetDisplWideText) then
    begin
      if lGrid.NumHiddenRows = 0 then
      begin
        lRealRow := aRow;
      end else begin
        lRealRow := lGrid.RealRowIndex(aRow);
      end;
      Exit(((lGrid.DefaultEditor = edPassword) and (aStoredCol >= lGrid.FixedCols) and (aRow >= lGrid.FixedRows)) or
        ((aStoredCol = lGrid.RealCol) and (aRow = lGrid.Row) and
        TAccessibilityEditProtection.IsMaskedWithoutGridContext(lGrid.CellEditor)) or
        HasPasswordControl(aStoredCol, lRealRow));
    end;
    lMarker := lGrid.BaseCell(aStoredCol, aRow);
    lBase := AdvGridMergeBase(lGrid, aStoredCol, aRow);
    lSpan := lGrid.CellSpan(aStoredCol, aRow);
    lRealRow := lGrid.RealRowIndex(aRow);
    if (lGrid.ClassType = TAdvStringGrid) and (lBase.X = aStoredCol) and (lBase.Y = lRealRow) and
      (lSpan.X = 0) and (lSpan.Y = 0) and not Assigned(lGrid.OnIsPasswordCell) and
      not Assigned(lGrid.OnGetEditorType) and not Assigned(lGrid.OnGetDisplText) and
      not Assigned(lGrid.OnGetDisplWideText) then
    begin
      Exit(((lGrid.DefaultEditor = edPassword) and (aStoredCol >= lGrid.FixedCols) and (aRow >= lGrid.FixedRows)) or
        ((aStoredCol = lGrid.RealCol) and (aRow = lGrid.Row) and
        TAccessibilityEditProtection.IsMaskedWithoutGridContext(lGrid.CellEditor)) or
        HasPasswordControl(aStoredCol, lRealRow));
    end;
    lGuard := TGridCellPolicyGuard.Create(lGrid);
    try
      // The fallback reads the requested stored cell. The TMS provider reads the merge base.
      if HasPasswordControl(aStoredCol, lRealRow) or
        (((lBase.X <> aStoredCol) or (lBase.Y <> lRealRow)) and HasPasswordControl(lBase.X, lBase.Y)) then
      begin
        Exit(True);
      end;
      // Each position in a merge can supply the same accessible name or value.
      for lRow := lMarker.Y to Min(Pred(lGrid.RowCount), lMarker.Y + lSpan.Y) do
      begin
        for lCol := lMarker.X to Min(Pred(lGrid.AllColCount), lMarker.X + lSpan.X) do
        begin
          if AdvGridEditorOrDisplayIsMasked(lGrid, lGuard, lCol, lRow) or
            ((lCol = lGrid.RealCol) and (lRow = lGrid.Row) and
            TAccessibilityEditProtection.IsMaskedWithoutGridContext(lGrid.CellEditor)) then
          begin
            Exit(True);
          end;
        end;
      end;
      Result := False;
    finally
      lGuard.Free;
    end;
  except
    // A failed application password policy leaves the cell protected.
    TAccessibilityDiagnostics.LogBoundaryException('TMS grid password policy', ExceptObject,
      not TAccessibilityEditProtection.ProcessAllowsReadback);
    Result := True;
  end;
end;

function AdvGridInplaceEditorTextState(aEditor: TInplaceEdit;
  aCheckPassword: Boolean): TAccessibilityInplaceEditorTextState;
var
  lGrid: TAdvStringGrid;
begin
  if not (aEditor.Parent is TAdvStringGrid) then
  begin
    Exit(ietsOther);
  end;
  lGrid := aEditor.Parent as TAdvStringGrid;
  if aEditor <> lGrid.NormalEdit then
  begin
    Exit(ietsOther);
  end;

  // CellEditor falls back to NormalEdit for some separate editors, including the checkbox.
  if not lGrid.EditorMode or (lGrid.CellEditor <> aEditor) or
    not (lGrid.CurrentEditor in [edNormal, edValidChars, edNumeric, edPositiveNumeric, edFloat, edPositiveFloat,
      edCapital, edMixedCase, edPassword, edUpperCase, edLowerCase]) or
    not aEditor.HandleAllocated or not IsWindowVisible(aEditor.Handle) then
  begin
    Exit(ietsUnavailable);
  end;

  Result := TAccessibilityEditProtection.InplaceEditorLoadedText(aEditor);
  if aCheckPassword and (Result = ietsOrdinary) and AdvGridCellIsMasked(lGrid, lGrid.RealCol, lGrid.Row) then
  begin
    Result := ietsMasked;
  end;
end;

function TAccessibilityAdvStringGridProvider.CellIsMasked(aCol, aRow: Integer): Boolean;
begin
  Result := not IsDisconnected and (fGrid <> nil) and
    AdvGridCellIsMasked(fGrid, fGrid.RealColIndex(aCol), aRow);
end;

function TAccessibilityAdvStringGridProvider.CellText(aCol: Integer; aRow: Integer;
  aAllowMasked: Boolean): string;
var
  lBaseCell: TPoint;
  lDisplayRow: Integer;
  lMasked: Boolean;
  lRawText: string;
  lSize: TSize;

  function CellSourceCurrent: Boolean;
  begin
    Result := not IsDisconnected and (fGrid.ColCount = lSize.cx) and (fGrid.RowCount = lSize.cy);
  end;

begin
  Result := '';
  if IsDisconnected or (fGrid = nil) or (aCol < 0) or (aCol >= fGrid.ColCount) or
    (aRow < 0) or (aRow >= fGrid.RowCount) then
  begin
    Exit;
  end;

  lSize := TSize.Create(fGrid.ColCount, fGrid.RowCount);
  if (fGrid.ClassType = TAdvStringGrid) and
    (TAccessibilityAdvStringGridAccess(fGrid).FMergeCount = 0) and //PALOFF STWA6 protected merge-count check
    (fGrid.NumHiddenColumns = 0) and (fGrid.NumHiddenRows = 0) and
    not Assigned(fGrid.OnGetDisplText) and not Assigned(fGrid.OnGetDisplWideText) then
  begin
    lRawText := fGrid.Cells[aCol, aRow];
    if not StringHasMarkupOrRtf(lRawText) then
    begin
      Result := Trim(lRawText);
      if Result = '' then
      begin
        Result := Trim(string(fGrid.AllWideCells[aCol, aRow]));
      end;
      if not TAccessibilityEditProtection.CanReadMaskedText(aAllowMasked) then
      begin
        if not Assigned(fGrid.OnIsPasswordCell) and not Assigned(fGrid.OnGetEditorType) then
        begin
          lMasked := ((fGrid.DefaultEditor = edPassword) and (aCol >= fGrid.FixedCols) and
            (aRow >= fGrid.FixedRows)) or
            ((aCol = fGrid.RealCol) and (aRow = fGrid.Row) and
            TAccessibilityEditProtection.IsMaskedWithoutGridContext(fGrid.CellEditor));
        end else begin
          lMasked := CellIsMasked(aCol, aRow);
        end;
        if lMasked or not CellSourceCurrent then
        begin
          Result := '';
        end;
      end;
      Exit;
    end;
  end;

  lBaseCell := MergeBaseCell(aCol, aRow);
  if not TryReadAdvGridPasswordControl(fGrid.AllGridCells[lBaseCell.X, lBaseCell.Y], Result) then
  begin
    lDisplayRow := fGrid.DisplRowIndex(lBaseCell.Y);
    if fGrid.IsHiddenColumn(lBaseCell.X) or fGrid.IsHiddenRow(lBaseCell.Y) then
    begin
      lRawText := string(fGrid.AllCells[lBaseCell.X, lBaseCell.Y]);
      if StringHasMarkupOrRtf(lRawText) then
      begin
        Result := Trim(AdvHTML.HTMLStrip(lRawText));
      end else begin
        Result := Trim(lRawText);
      end;
    end else begin
      lRawText := string(fGrid.Cells[lBaseCell.X, lDisplayRow]);
      if StringHasMarkupOrRtf(lRawText) then
      begin
        Result := Trim(string(fGrid.StrippedCells[lBaseCell.X, lDisplayRow]));
      end else begin
        Result := Trim(lRawText);
      end;
    end;

    if not CellSourceCurrent then
    begin
      Exit('');
    end;
    if Result = '' then
    begin
      Result := Trim(string(fGrid.AllWideCells[lBaseCell.X, lBaseCell.Y]));
    end;
  end;

  // TMS can call the application while producing display text. Classify it afterward.
  if not CellSourceCurrent or
    (not TAccessibilityEditProtection.CanReadMaskedText(aAllowMasked) and CellIsMasked(aCol, aRow)) or
    not CellSourceCurrent then
  begin
    Result := '';
  end;
end;

constructor TAccessibilityAdvStringGridProvider.Create(aGrid: TAdvStringGrid; aRuntimeId: Integer;
  const aName: string; const aHelpText: string; const aApi: IAccessibilityUiaApi);
var
  lTextInfo: TAccessibilityTextInfo;
begin
  inherited CreateTableRoot(aGrid, aRuntimeId, aApi);
  fCells := TDictionary<Int64, IAccessibilityProviderNode>.Create;
  fGrid := aGrid;
  fHelpText := aHelpText;
  fName := aName;
  lTextInfo := TAccessibilityTextExtractor.Extract(aGrid);
  fLiveHelpText := SameText(fHelpText, lTextInfo.HelpText);
  fLiveName := SameText(fName, lTextInfo.Name);
  fProviderRuntimeId := aRuntimeId;
  fUiaApi := aApi;
  SetIntegerProperty(UIA_ControlTypePropertyId, UIA_DataGridControlTypeId);
  SetStringProperty(UIA_ClassNamePropertyId, aGrid.ClassName);
  RefreshVisibleCells;
  RememberChildrenPreparation;
end;

function TAccessibilityAdvStringGridProvider.CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode):
  Boolean;
begin
  Result := ChildrenPreparationIsCurrent and HasCurrentChildIndex(aChild);
end;

procedure TGridScalarLayout.Capture(aGrid: TAdvStringGrid);
begin
  FixedRightCols := aGrid.FixedRightCols;
  FixedFooters := aGrid.FixedFooters;
  HiddenRows := aGrid.NumHiddenRows;
  HiddenColumns := aGrid.NumHiddenColumns;
  GroupColumn := aGrid.GroupColumn;
  FilterActive := aGrid.FilterActive;
  FloatingFooterVisible := aGrid.FloatingFooter.Visible;
  SearchFooterVisible := aGrid.SearchFooter.Visible;
end;

function TGridScalarLayout.Matches(aGrid: TAdvStringGrid): Boolean;
begin
  Result := (FixedRightCols = aGrid.FixedRightCols) and (FixedFooters = aGrid.FixedFooters) and
    (HiddenRows = aGrid.NumHiddenRows) and (HiddenColumns = aGrid.NumHiddenColumns) and
    (GroupColumn = aGrid.GroupColumn) and (FilterActive = aGrid.FilterActive) and
    (FloatingFooterVisible = aGrid.FloatingFooter.Visible) and
    (SearchFooterVisible = aGrid.SearchFooter.Visible);
end;

function TAccessibilityAdvStringGridProvider.ChildrenPreparationIsCurrent: Boolean;
begin
  Result := False;
  if (fGrid = nil) or not fPreparedValid or IsDisconnected then
  begin
    Exit;
  end;

  if fPreparedExact then
  begin
    Exit(ControlIsInActiveVisibleTree(fGrid) and fPreparedScalars.Matches(fGrid) and
      fPreparedViewport.Matches(fGrid) and CheckCellLayout(False));
  end;

  Result := fGrid.Showing and not fGrid.IsUpdating and (fPreparationWatch <> nil) and
    fPreparationWatch.IsCurrent and fPreparedScalars.Matches(fGrid) and fPreparedViewport.Matches(fGrid);
end;

function TAccessibilityAdvStringGridProvider.CheckCellLayout(aRemember: Boolean): Boolean;
const
  cMaxTrackedCells = 4096;
var
  c, r: Integer;
  lCell: TGridCellLayout;
  lColCount: Integer;
  lRowCount: Integer;
  lIndex: Integer;
  lCol: Integer;
  lRow: Integer;
  lProperties: TCellProperties;
begin
  // The vendor's hidden-axis remapping can scan from the start of the grid.
  // A plain-grid key cannot prove reuse in grouped, filtered or remapped grids.
  if (fGrid.NumHiddenRows <> 0) or (fGrid.NumHiddenColumns <> 0) or (fGrid.GroupColumn >= 0) or
    fGrid.FilterActive then
  begin
    Exit(False);
  end;

  lColCount := fPreparedViewport.ColumnCount;
  lRowCount := fPreparedViewport.RowCount;
  if (lColCount = 0) or (lRowCount > cMaxTrackedCells div lColCount) then
  begin
    if aRemember then
    begin
      fPreparedCellLayout := nil;
      fPreparedNoMergesOrControls := False;
    end;
    Exit(False);
  end;
  if not TAccessibilityAdvStringGridAccess(fGrid).FHasCellProps then //PALOFF STWA6 protected empty-metadata check
  begin
    if aRemember then
    begin
      fPreparedCellLayout := nil;
      fPreparedNoMergesOrControls := False;
    end;
    Exit(not fPreparedNoMergesOrControls and (Length(fPreparedCellLayout) = 0));
  end;
  if not aRemember and fPreparedNoMergesOrControls then
  begin
    Exit((TAccessibilityAdvStringGridAccess(fGrid).FMergeCount = 0) and //PALOFF STWA6 protected merge-count check
      (fGrid.ControlCount = 0));
  end;
  if aRemember then
  begin
    fPreparedNoMergesOrControls := False;
    if (TAccessibilityAdvStringGridAccess(fGrid).FMergeCount = 0) and (fGrid.ControlCount = 0) then //PALOFF STWA6 protected merge-count check
    begin
      for r := 0 to Pred(lRowCount) do
      begin
        lRow := fPreparedViewport.RowAt(r);
        for c := 0 to Pred(lColCount) do
        begin
          lCol := fPreparedViewport.ColumnAt(c);
          if TAccessibilityAdvStringGridAccess(fGrid).HasCellProperties(lCol, lRow) and //PALOFF STWA6 protected probe avoids creating cell properties
            (fGrid.CellProperties[lCol, lRow].Control <> nil) then
          begin
            fPreparedCellLayout := nil;
            Exit(False);
          end;
        end;
      end;
      fPreparedCellLayout := nil;
      fPreparedNoMergesOrControls := True;
      Exit(True);
    end;
    SetLength(fPreparedCellLayout, lColCount * lRowCount);
  end else if Length(fPreparedCellLayout) <> lColCount * lRowCount then
  begin
    Exit(False);
  end;
  lIndex := 0;
  for r := 0 to Pred(lRowCount) do
  begin
    lRow := fPreparedViewport.RowAt(r);
    for c := 0 to Pred(lColCount) do
    begin
      lCol := fPreparedViewport.ColumnAt(c);
      lCell := Default(TGridCellLayout);
      if TAccessibilityAdvStringGridAccess(fGrid).HasCellProperties(lCol, lRow) then //PALOFF STWA6 protected probe avoids creating cell properties
      begin
        lProperties := fGrid.CellProperties[lCol, lRow];
        if lProperties.Control <> nil then
        begin
          if aRemember then
          begin
            fPreparedCellLayout := nil;
          end;
          Exit(False);
        end;
        if (lProperties.CellSpanX <> -1) or (lProperties.CellSpanY > 0) then
        begin
          lCell.HasMerge := True;
          lCell.Base := fGrid.BaseCell(lCol, lRow);
          lCell.Span := fGrid.CellSpan(lCol, lRow);
          lCell.IsBase := lProperties.IsBaseCell;
          if not fPreparedViewport.ContainsCell(lCell.Base.X, lCell.Base.Y) or
            not fPreparedViewport.ContainsCell(lCell.Base.X + lCell.Span.X, lCell.Base.Y + lCell.Span.Y) then
          begin
            if aRemember then
            begin
              fPreparedCellLayout := nil;
            end;
            Exit(False);
          end;
        end;
      end;
      if aRemember then
      begin
        fPreparedCellLayout[lIndex] := lCell;
      end else if (fPreparedCellLayout[lIndex].Base <> lCell.Base) or
        (fPreparedCellLayout[lIndex].Span <> lCell.Span) or
        (fPreparedCellLayout[lIndex].HasMerge <> lCell.HasMerge) or
        (fPreparedCellLayout[lIndex].IsBase <> lCell.IsBase) then
      begin
        Exit(False);
      end;
      Inc(lIndex);
    end;
  end;
  Result := True;
end;

function TAccessibilityAdvStringGridProvider.CreateSelectionArray(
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

  lUnknown := aProvider as IUnknown;
  lData := nil;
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

function TAccessibilityAdvStringGridProvider.CurrentProviderCell: TPoint;
var
  lRealCell: TPoint;
  lRepresentative: TPoint;
begin
  if fGrid = nil then
  begin
    Exit(Point(-1, -1));
  end;

  Result := NormalizedCell(fGrid.Col, fGrid.Row);
  if (fGrid.NumHiddenRows = 0) and (fGrid.NumHiddenColumns = 0) then
  begin
    Exit;
  end;
  lRealCell := RealCell(fGrid.Col, fGrid.Row);
  if not fGrid.IsMergedNonBaseCell(lRealCell.X, lRealCell.Y) then
  begin
    lRepresentative := MergeRepresentativeForMarker(fGrid.Col, fGrid.Row);
    if (lRepresentative.X >= 0) and (lRepresentative.Y >= 0) then
    begin
      Result := lRepresentative;
    end;
  end;
end;

destructor TAccessibilityAdvStringGridProvider.Destroy;
begin
  fPreparationWatch.Free;
  fCells.Free;
  inherited Destroy;
end;

function TAccessibilityAdvStringGridProvider.Control: TControl;
begin
  Result := fGrid;
end;

function TAccessibilityAdvStringGridProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lTopLeft: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if (fGrid = nil) or IsDisconnected or not fGrid.HandleAllocated or not ControlIsInActiveVisibleTree(fGrid) then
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

function TAccessibilityAdvStringGridProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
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

function TAccessibilityAdvStringGridProvider.HeaderDisplayIndex(aAxis: TGridHeaderAxis; aIndex: Integer): Integer;
begin
  Result := -1;
  if aAxis = TGridHeaderAxis.ghaColumn then
  begin
    if not fGrid.IsHiddenRow(aIndex) then
    begin
      Result := fGrid.DisplRowIndex(aIndex);
    end;
  end else if not fGrid.IsHiddenColumn(aIndex) then
  begin
    Result := fGrid.DisplColIndex(aIndex);
  end;
end;

function TAccessibilityAdvStringGridProvider.HeaderLogicalCell(aCol, aRow: Integer): TPoint;
begin
  Result := MergeBaseCell(aCol, aRow);
end;

function TAccessibilityAdvStringGridProvider.HeaderRepresentative(aCol, aRow: Integer): TPoint;
begin
  Result := NormalizedCell(aCol, aRow);
end;

function TAccessibilityAdvStringGridProvider.HeaderProviderAt(aCol, aRow: Integer): IAccessibilityProviderNode;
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

function TAccessibilityAdvStringGridProvider.TryGetFocusableCell(out aCell: TPoint): Boolean;
begin
  aCell := CurrentProviderCell;
  Result := IsVisibleCell(aCell.X, aCell.Y);
end;

function TAccessibilityAdvStringGridProvider.DoSetFocus: HResult;
begin
  Result := TAccessibilityVclAdapters.SetHostedGridFocus(fGrid);
end;

function TAccessibilityAdvStringGridProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
var
  lCell: TPoint;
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
      aValue := GridOwnsFocus and ControlIsInActiveVisibleTree(fGrid) and not TryGetFocusableCell(lCell);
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

function TAccessibilityAdvStringGridProvider.ElementProviderFromPoint(aX: Double; aY: Double;
  out aRetVal: IRawElementProviderFragment): HResult;
var
  lCell: IAccessibilityProviderNode;
  lCol: Integer;
  lClientPoint: TPoint;
  lPoint: TPoint;
  lRow: Integer;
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

    fGrid.ScreenToCell(lPoint, lCol, lRow);
    lClientPoint := HitCell(lClientPoint, lCol, lRow);
    lCol := lClientPoint.X;
    lRow := lClientPoint.Y;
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

function TAccessibilityAdvStringGridProvider.EnsureCellProvider(aCol: Integer; aRow: Integer):
  IAccessibilityProviderNode;
var
  lCell: TPoint;
begin
  PrepareChildrenForNavigation;
  lCell := NormalizedCell(aCol, aRow);
  Result := CellProvider(lCell.X, lCell.Y);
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

function TAccessibilityAdvStringGridProvider.EnsureCellProviderDirect(aCol: Integer; aRow: Integer):
  IAccessibilityProviderNode;
var
  lCell: TPoint;
  lKey: Int64;
begin
  if (fGrid = nil) or not fGrid.HandleAllocated then
  begin
    Exit(nil);
  end;

  lCell := NormalizedCell(aCol, aRow);
  lKey := CellKey(lCell.X, lCell.Y);
  Result := CellProvider(lCell.X, lCell.Y);
  if Result = nil then
  begin
    fCells.Remove(lKey);
  end;

  if (Result = nil) and IsAccessibleCell(lCell.X, lCell.Y) then
  begin
    Result := TAccessibilityAdvStringGridCellProvider.Create(Self, fGrid, lCell.X, lCell.Y,
      [fProviderRuntimeId, lCell.Y, lCell.X], fUiaApi) as IAccessibilityProviderNode;
    AddChild(Result);
    fCells.Add(lKey, Result);
  end;
end;

procedure TAccessibilityAdvStringGridProvider.EnsureVisibleCellProvider(aCol: Integer; aRow: Integer;
  aMetricsEnabled: Boolean; var aCellProbeCount: Integer; var aCreatedCount: Integer);
var
  lCell: IAccessibilityProviderNode;
  lCellRect: TRect;
begin
  if aMetricsEnabled then
  begin
    Inc(aCellProbeCount);
  end;

  if (CellProvider(aCol, aRow) = nil) and VisibleCellRect(aCol, aRow, lCellRect) then
  begin
    lCell := TAccessibilityAdvStringGridCellProvider.Create(Self, fGrid, aCol, aRow,
      [fProviderRuntimeId, aRow, aCol], fUiaApi) as IAccessibilityProviderNode;
    AddChild(lCell);
    fCells.Add(CellKey(aCol, aRow), lCell);
    if aMetricsEnabled then
    begin
      Inc(aCreatedCount);
    end;
  end;
end;

function TAccessibilityAdvStringGridProvider.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
var
  lCell: IAccessibilityProviderNode;
  lCurrentCell: TPoint;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetFocus');
    aRetVal := nil;
    if IsDisconnected or (fGrid = nil) or not ControlIsInActiveVisibleTree(fGrid) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not GridOwnsFocus or not TryGetFocusableCell(lCurrentCell) then
    begin
      Exit(S_OK);
    end;

    lCell := EnsureCellProvider(lCurrentCell.X, lCurrentCell.Y);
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

function TAccessibilityAdvStringGridProvider.GetItem(aRow: Integer; aColumn: Integer;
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

function TAccessibilityAdvStringGridProvider.Get_ColumnCount(out aRetVal: Integer): HResult;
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

function TAccessibilityAdvStringGridProvider.Get_CanSelectMultiple(out aRetVal: BOOL): HResult;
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

function TAccessibilityAdvStringGridProvider.Get_IsSelectionRequired(out aRetVal: BOOL): HResult;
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

function TAccessibilityAdvStringGridProvider.Get_RowCount(out aRetVal: Integer): HResult;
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

function TAccessibilityAdvStringGridProvider.GetSelection(out aRetVal: PSafeArray): HResult;
var
  lCell: IAccessibilityProviderNode;
  lCurrentCell: TPoint;
begin
  aRetVal := nil;
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetSelection');
    if IsDisconnected or (fGrid = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    lCurrentCell := CurrentProviderCell;
    lCell := EnsureCellProvider(lCurrentCell.X, lCurrentCell.Y);
    if lCell = nil then
    begin
      aRetVal := CreateSelectionArray(nil);
    end else begin
      aRetVal := CreateSelectionArray(lCell.RawElementProvider);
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

function TAccessibilityAdvStringGridProvider.TryGetFocusedItem(out aProvider: IRawElementProviderSimple;
  out aName: string): Boolean;
var
  lCurrentCell: TPoint;
  lItem: IAccessibilityProviderNode;
begin
  aProvider := nil;
  aName := '';
  Result := False;
  if IsDisconnected or (fGrid = nil) or not ControlIsInActiveVisibleTree(fGrid) or not GridOwnsFocus then
  begin
    Exit;
  end;

  if not TryGetFocusableCell(lCurrentCell) then
  begin
    Exit;
  end;

  lItem := EnsureCellProviderDirect(lCurrentCell.X, lCurrentCell.Y);
  if lItem = nil then
  begin
    Exit;
  end;

  aName := CellText(lCurrentCell.X, lCurrentCell.Y);
  aProvider := lItem.RawElementProvider;
  Result := aProvider <> nil;
end;

function TAccessibilityAdvStringGridProvider.GridOwnsFocus: Boolean;
begin
  Result := TAccessibilityVclAdapters.WindowControlOwnsFocus(fGrid);
end;

function TAccessibilityAdvStringGridProvider.HitCell(const aPoint: TPoint; aCol: Integer;
  aRow: Integer): TPoint;
var
  lCellRect: TRect;
  lRepresentative: TPoint;
begin
  Result := NormalizedCell(aCol, aRow);
  lRepresentative := MergeRepresentativeForMarker(aCol, aRow);
  if (lRepresentative.X >= 0) and (lRepresentative.Y >= 0) then
  begin
    lCellRect := fGrid.CellRect(lRepresentative.X, lRepresentative.Y);
    if PtInRect(lCellRect, aPoint) then
    begin
      Result := lRepresentative;
      Exit;
    end;
  end;
end;

function TAccessibilityAdvStringGridProvider.IsAccessibleCell(aCol: Integer; aRow: Integer): Boolean;
var
  lNormalizedCell: TPoint;
  lRealCell: TPoint;
begin
  Result := False;
  if (fGrid = nil) or (aCol < 0) or (aCol >= fGrid.ColCount) or (aRow < 0) or (aRow >= fGrid.RowCount) then
  begin
    Exit;
  end;

  lNormalizedCell := NormalizedCell(aCol, aRow);
  if (lNormalizedCell.X <> aCol) or (lNormalizedCell.Y <> aRow) then
  begin
    Exit;
  end;

  lRealCell := RealCell(aCol, aRow);
  Result := not fGrid.IsHiddenColumn(lRealCell.X) and not fGrid.IsHiddenRow(fGrid.RealRowIndex(aRow));
end;

function TAccessibilityAdvStringGridProvider.IsVisibleCell(aCol: Integer; aRow: Integer): Boolean;
var
  lCellRect: TRect;
begin
  if not ControlIsInActiveVisibleTree(fGrid) then
  begin
    Exit(False);
  end;

  Result := VisibleCellRect(aCol, aRow, lCellRect);
end;

function TAccessibilityAdvStringGridProvider.MergeBaseCell(aCol: Integer; aRow: Integer): TPoint;
begin
  Result := Point(aCol, aRow);
  if (fGrid = nil) or (aCol < 0) or (aCol >= fGrid.ColCount) or (aRow < 0) or (aRow >= fGrid.RowCount) then
  begin
    Exit;
  end;

  Result := AdvGridMergeBase(fGrid, fGrid.RealColIndex(aCol), aRow);
end;

function TAccessibilityAdvStringGridProvider.MergeBaseIsVisible(const aBaseCell: TPoint): Boolean;
var
  lDisplayRow: Integer;
  lSpan: TPoint;
begin
  Result := False;
  if (fGrid = nil) or (aBaseCell.X < 0) or (aBaseCell.X >= fGrid.AllColCount) or
    (aBaseCell.Y < 0) or (aBaseCell.Y >= fGrid.AllRowCount) or fGrid.IsHiddenColumn(aBaseCell.X) or
    fGrid.IsHiddenRow(aBaseCell.Y) then
  begin
    Exit;
  end;

  lDisplayRow := fGrid.DisplRowIndex(aBaseCell.Y);
  if (lDisplayRow < 0) or (lDisplayRow >= fGrid.RowCount) then
  begin
    Exit;
  end;

  lSpan := fGrid.CellSpan(aBaseCell.X, lDisplayRow);
  Result := (lSpan.X > 0) or (lSpan.Y > 0);
end;

function TAccessibilityAdvStringGridProvider.MergeRepresentativeForMarker(aCol: Integer;
  aRow: Integer): TPoint;
var
  lBaseCell: TPoint;
  lCandidateBase: TPoint;
  lCol: Integer;
  lFirstScrollableCol: Integer;
  lFirstScrollableRow: Integer;
  lFixedColCount: Integer;
  lFixedRowCount: Integer;
  lLastScrollableCol: Integer;
  lLastScrollableRow: Integer;
  lMarkerCell: TPoint;
  lPair: TPair<Int64, IAccessibilityProviderNode>;
  lRealCell: TPoint;
  lRepresentative: TPoint;
  lRow: Integer;
  function FindInRange(aFirstCol: Integer; aLastCol: Integer; aFirstRow: Integer;
    aLastRow: Integer; out aRepresentative: TPoint): Boolean;
  var
    lRangeBaseCell: TPoint;
    lRangeCandidateBase: TPoint;
    lRangeCol: Integer;
    lRangeRealCell: TPoint;
    lRangeRow: Integer;
  begin
    aRepresentative := Point(-1, -1);
    Result := False;
    if (aFirstCol > aLastCol) or (aFirstRow > aLastRow) then
    begin
      Exit;
    end;

    for lRangeRow := aFirstRow to aLastRow do
    begin
      for lRangeCol := aFirstCol to aLastCol do
      begin
        lRangeRealCell := RealCell(lRangeCol, lRangeRow);
        if fGrid.IsMergedNonBaseCell(lRangeRealCell.X, lRangeRealCell.Y) then
        begin
          lRangeCandidateBase := fGrid.BaseCell(lRangeRealCell.X, lRangeRealCell.Y);
          if (lRangeCandidateBase.X = lMarkerCell.X) and (lRangeCandidateBase.Y = lMarkerCell.Y) then
          begin
            lRangeBaseCell := MergeBaseCell(lRangeCol, lRangeRow);
            if fGrid.IsHiddenColumn(lRangeBaseCell.X) or fGrid.IsHiddenRow(lRangeBaseCell.Y) then
            begin
              aRepresentative := NormalizedCell(lRangeCol, lRangeRow);
              Exit(True);
            end;
          end;
        end;
      end;
    end;
  end;
begin
  Result := Point(-1, -1);
  if (fGrid = nil) or (aCol < 0) or (aCol >= fGrid.ColCount) or (aRow < 0) or
    (aRow >= fGrid.RowCount) then
  begin
    Exit;
  end;

  // A marker can stand for a different physical cell. Only skip the search when
  // no merge base can be hidden anywhere in the grid.
  if (TAccessibilityAdvStringGridAccess(fGrid).FMergeCount = 0) or //PALOFF STWA6 protected merge-count check
    ((fGrid.NumHiddenRows = 0) and (fGrid.NumHiddenColumns = 0)) then
  begin
    Exit;
  end;

  lRealCell := RealCell(aCol, aRow);
  lMarkerCell := Point(lRealCell.X, aRow);
  for lPair in fCells do
  begin
    lCol := CellKeyCol(lPair.Key);
    lRow := CellKeyRow(lPair.Key);
    lRealCell := RealCell(lCol, lRow);
    if fGrid.IsMergedNonBaseCell(lRealCell.X, lRealCell.Y) then
    begin
      lCandidateBase := fGrid.BaseCell(lRealCell.X, lRealCell.Y);
      if (lCandidateBase.X = lMarkerCell.X) and (lCandidateBase.Y = lMarkerCell.Y) then
      begin
        lBaseCell := MergeBaseCell(lCol, lRow);
        if fGrid.IsHiddenColumn(lBaseCell.X) or fGrid.IsHiddenRow(lBaseCell.Y) then
        begin
          Exit(NormalizedCell(lCol, lRow));
        end;
      end;
    end;
  end;

  lFixedColCount := Min(fGrid.FixedCols, fGrid.ColCount);
  lFixedRowCount := Min(fGrid.FixedRows, fGrid.RowCount);
  lFirstScrollableCol := EnsureRange(fGrid.LeftCol, 0, Pred(fGrid.ColCount));
  if lFirstScrollableCol < lFixedColCount then
  begin
    lFirstScrollableCol := lFixedColCount;
  end;
  lLastScrollableCol := Min(Pred(fGrid.ColCount),
    lFirstScrollableCol + Max(0, fGrid.VisibleColCount) + 1);
  lFirstScrollableRow := EnsureRange(fGrid.TopRow, 0, Pred(fGrid.RowCount));
  if lFirstScrollableRow < lFixedRowCount then
  begin
    lFirstScrollableRow := lFixedRowCount;
  end;
  lLastScrollableRow := Min(Pred(fGrid.RowCount),
    lFirstScrollableRow + Max(0, fGrid.VisibleRowCount) + 1);
  if FindInRange(0, Pred(lFixedColCount), 0, Pred(lFixedRowCount), lRepresentative) or
    FindInRange(lFirstScrollableCol, lLastScrollableCol, 0, Pred(lFixedRowCount), lRepresentative) or
    FindInRange(0, Pred(lFixedColCount), lFirstScrollableRow, lLastScrollableRow, lRepresentative) or
    FindInRange(lFirstScrollableCol, lLastScrollableCol, lFirstScrollableRow, lLastScrollableRow,
      lRepresentative) then
  begin
    Result := lRepresentative;
  end;
end;

function TAccessibilityAdvStringGridProvider.NormalizedCell(aCol: Integer; aRow: Integer): TPoint;
var
  lBaseCell: TPoint;
  lCol: Integer;
  lRealCell: TPoint;
  lRow: Integer;
  lSpan: TPoint;
begin
  Result := Point(aCol, aRow);
  if (fGrid = nil) or (aCol < 0) or (aCol >= fGrid.ColCount) or (aRow < 0) or (aRow >= fGrid.RowCount) or
    (TAccessibilityAdvStringGridAccess(fGrid).FMergeCount = 0) then //PALOFF STWA6 protected merge-count check
  begin
    Exit;
  end;

  lRealCell := RealCell(aCol, aRow);
  lSpan := fGrid.CellSpan(lRealCell.X, lRealCell.Y);
  if not fGrid.IsMergedNonBaseCell(lRealCell.X, lRealCell.Y) and (lSpan.X <= 0) and (lSpan.Y <= 0) then
  begin
    Exit;
  end;

  lBaseCell := MergeBaseCell(aCol, aRow);
  if MergeBaseIsVisible(lBaseCell) then
  begin
    Exit(Point(fGrid.DisplColIndex(lBaseCell.X), fGrid.DisplRowIndex(lBaseCell.Y)));
  end;

  for lRow := 0 to Pred(fGrid.RowCount) do
  begin
    for lCol := 0 to Pred(fGrid.ColCount) do
    begin
      if CellBelongsToMerge(lCol, lRow, lBaseCell) then
      begin
        Exit(Point(lCol, lRow));
      end;
    end;
  end;

  Result := Point(-1, -1);
end;

function TAccessibilityAdvStringGridProvider.PointHitsCell(const aPoint: TPoint;
  const aExpectedCell: TPoint): Boolean;
var
  lBaseCell: TPoint;
  lCellRect: TRect;
  lExpectedRealCell: TPoint;
  lHitCell: TPoint;
  lHitCol: Integer;
  lHitPoint: TPoint;
  lHitRealCell: TPoint;
  lHitRow: Integer;
begin
  Result := False;
  if fGrid = nil then
  begin
    Exit;
  end;

  lHitPoint := fGrid.ClientToScreen(aPoint);
  fGrid.ScreenToCell(lHitPoint, lHitCol, lHitRow);
  lHitCell := NormalizedCell(lHitCol, lHitRow);
  Result := (lHitCell.X = aExpectedCell.X) and (lHitCell.Y = aExpectedCell.Y);
  if Result then
  begin
    Exit;
  end;

  lExpectedRealCell := RealCell(aExpectedCell.X, aExpectedCell.Y);
  if not fGrid.IsMergedNonBaseCell(lExpectedRealCell.X, lExpectedRealCell.Y) then
  begin
    Exit;
  end;

  lBaseCell := fGrid.BaseCell(lExpectedRealCell.X, lExpectedRealCell.Y);
  lHitRealCell := RealCell(lHitCol, lHitRow);
  lCellRect := fGrid.CellRect(aExpectedCell.X, aExpectedCell.Y);
  Result := (lBaseCell.X = lHitRealCell.X) and (lBaseCell.Y = lHitRow) and
    PtInRect(lCellRect, aPoint);
end;

function TAccessibilityAdvStringGridProvider.RealCell(aCol: Integer; aRow: Integer): TPoint;
begin
  Result := Point(aCol, aRow);
  if (fGrid <> nil) and (aCol >= 0) and (aCol < fGrid.ColCount) and (aRow >= 0) and (aRow < fGrid.RowCount) then
  begin
    Result := Point(fGrid.RealColIndex(aCol), aRow);
  end;
end;

function TAccessibilityAdvStringGridProvider.VisibleCellRect(aCol: Integer; aRow: Integer;
  out aRect: TRect): Boolean;
var
  lCellRect: TRect;
  lClientRect: TRect;
  lBottom: Integer;
  lHitPoint: TPoint;
  lExpectedCell: TPoint;
  lLeft: Integer;
  lRealCell: TPoint;
  lRight: Integer;
  lTop: Integer;
  lVisibleRect: TRect;
begin
  aRect := TRect.Empty;
  Result := False;
  if (fGrid = nil) or not fGrid.HandleAllocated or (aCol < 0) or (aCol >= fGrid.ColCount) or
    (aRow < 0) or (aRow >= fGrid.RowCount) then
  begin
    Exit;
  end;

  if (TAccessibilityAdvStringGridAccess(fGrid).FMergeCount = 0) and //PALOFF STWA6 protected merge-count check
    (fGrid.NumHiddenColumns = 0) and (fGrid.NumHiddenRows = 0) and (fGrid.FixedRightCols = 0) and
    (fGrid.FixedFooters = 0) and (fGrid.GroupColumn < 0) and not fGrid.FilterActive and
    not fGrid.FloatingFooter.Visible and not fGrid.SearchFooter.Visible then
  begin
    // TBaseGrid.CellRect synthesizes a non-empty rect at (0,0) when inherited TStringGrid.CellRect
    // returns empty for a scrolled-off cell. Check the VCL viewport rect first.
    lCellRect := TStringGrid(fGrid).CellRect(aCol, aRow);
    if not IsNonEmptyRect(lCellRect) then
    begin
      Exit;
    end;
    lClientRect := Rect(0, 0, fGrid.ClientWidth, fGrid.ClientHeight);
    if IntersectRect(lVisibleRect, lCellRect, lClientRect) and IsNonEmptyRect(lVisibleRect) then
    begin
      aRect := lVisibleRect;
      Result := True;
    end;
    Exit;
  end;

  lExpectedCell := NormalizedCell(aCol, aRow);
  if (lExpectedCell.X <> aCol) or (lExpectedCell.Y <> aRow) then
  begin
    Exit;
  end;

  lRealCell := RealCell(aCol, aRow);
  if fGrid.IsHiddenColumn(lRealCell.X) or fGrid.IsHiddenRow(fGrid.RealRowIndex(aRow)) then
  begin
    Exit;
  end;

  lCellRect := fGrid.CellRect(aCol, aRow);
  lClientRect := Rect(0, 0, fGrid.ClientWidth, fGrid.ClientHeight);
  if not (IsNonEmptyRect(lCellRect) and IntersectRect(lVisibleRect, lCellRect, lClientRect) and
    IsNonEmptyRect(lVisibleRect)) then
  begin
    Exit;
  end;

  lHitPoint := Point((lVisibleRect.Left + lVisibleRect.Right) div 2,
    (lVisibleRect.Top + lVisibleRect.Bottom) div 2);
  if not PointHitsCell(lHitPoint, lExpectedCell) then
  begin
    lLeft := lVisibleRect.Left;
    lRight := Pred(lVisibleRect.Right);
    lTop := lVisibleRect.Top;
    lBottom := Pred(lVisibleRect.Bottom);
    if lRight > lLeft then
    begin
      Inc(lLeft);
      Dec(lRight);
    end;

    if lBottom > lTop then
    begin
      Inc(lTop);
      Dec(lBottom);
    end;

    if not (PointHitsCell(Point(lLeft, lTop), lExpectedCell) or
      PointHitsCell(Point(lRight, lTop), lExpectedCell) or
      PointHitsCell(Point(lLeft, lBottom), lExpectedCell) or
      PointHitsCell(Point(lRight, lBottom), lExpectedCell)) then
    begin
      Exit;
    end;
  end;

  aRect := lVisibleRect;
  Result := True;
end;

function TAccessibilityAdvStringGridProvider.VisibleColumnSpan(aCol: Integer; aRow: Integer): Integer;
var
  lBaseCell: TPoint;
  lCol: Integer;
  lRealCell: TPoint;
  lRepresentative: TPoint;
  lSpan: TPoint;
begin
  Result := 1;
  if (fGrid = nil) or (aCol < 0) or (aCol >= fGrid.ColCount) or (aRow < 0) or (aRow >= fGrid.RowCount) or
    (TAccessibilityAdvStringGridAccess(fGrid).FMergeCount = 0) then //PALOFF STWA6 protected merge-count check
  begin
    Exit;
  end;

  lRealCell := RealCell(aCol, aRow);
  lSpan := fGrid.CellSpan(lRealCell.X, lRealCell.Y);
  if (lSpan.X <= 0) and (lSpan.Y <= 0) and not fGrid.IsMergedNonBaseCell(lRealCell.X, lRealCell.Y) then
  begin
    Exit;
  end;

  lRepresentative := NormalizedCell(aCol, aRow);
  lBaseCell := MergeBaseCell(aCol, aRow);
  if not CellBelongsToMerge(lRepresentative.X, lRepresentative.Y, lBaseCell) then
  begin
    Exit;
  end;

  Result := 0;
  for lCol := 0 to Pred(fGrid.ColCount) do
  begin
    if CellBelongsToMerge(lCol, lRepresentative.Y, lBaseCell) then
    begin
      Inc(Result);
    end;
  end;

  if Result = 0 then
  begin
    Result := 1;
  end;
end;

function TAccessibilityAdvStringGridProvider.VisibleRowSpan(aCol: Integer; aRow: Integer): Integer;
var
  lBaseCell: TPoint;
  lRealCell: TPoint;
  lRepresentative: TPoint;
  lRow: Integer;
  lSpan: TPoint;
begin
  Result := 1;
  if (fGrid = nil) or (aCol < 0) or (aCol >= fGrid.ColCount) or (aRow < 0) or (aRow >= fGrid.RowCount) or
    (TAccessibilityAdvStringGridAccess(fGrid).FMergeCount = 0) then //PALOFF STWA6 protected merge-count check
  begin
    Exit;
  end;

  lRealCell := RealCell(aCol, aRow);
  lSpan := fGrid.CellSpan(lRealCell.X, lRealCell.Y);
  if (lSpan.X <= 0) and (lSpan.Y <= 0) and not fGrid.IsMergedNonBaseCell(lRealCell.X, lRealCell.Y) then
  begin
    Exit;
  end;

  lRepresentative := NormalizedCell(aCol, aRow);
  lBaseCell := MergeBaseCell(aCol, aRow);
  if not CellBelongsToMerge(lRepresentative.X, lRepresentative.Y, lBaseCell) then
  begin
    Exit;
  end;

  Result := 0;
  for lRow := 0 to Pred(fGrid.RowCount) do
  begin
    if CellBelongsToMerge(lRepresentative.X, lRow, lBaseCell) then
    begin
      Inc(Result);
    end;
  end;

  if Result = 0 then
  begin
    Result := 1;
  end;
end;

procedure TAccessibilityAdvStringGridProvider.PrepareForOwnerDisconnect;
begin
  fPreparedCellLayout := nil;
  fPreparedNoMergesOrControls := False;
  if fPreparationWatch <> nil then
  begin
    fPreparationWatch.Watch(0);
  end;
  inherited PrepareForOwnerDisconnect;
end;

procedure TAccessibilityAdvStringGridProvider.PrepareChildrenForNavigation;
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
  RememberChildrenPreparation;
end;

procedure TAccessibilityAdvStringGridProvider.RefreshVisibleCells;
var
  lCellRect: TRect;
  lCellProbeCount: Integer;
  lCol: Integer;
  lCreatedCount: Integer;
  lFixedColCount: Integer;
  lFixedRowCount: Integer;
  lFirstScrollableCol: Integer;
  lFirstScrollableRow: Integer;
  lGridHasWindow: Boolean;
  lGridIsVisible: Boolean;
  lKey: Int64;
  lRemovalIndex: Integer;
  lRemovedCells: TArray<IAccessibilityProviderNode>;
  lKeysToRemove: TList<Int64>;
  lLastScrollableCol: Integer;
  lLastScrollableRow: Integer;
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
        (lGridIsVisible and not VisibleCellRect(CellKeyCol(lPair.Key), CellKeyRow(lPair.Key), lCellRect)) then
      begin
        if lKeysToRemove = nil then
        begin
          lKeysToRemove := TList<Int64>.Create;
          if lMetricsEnabled then
          begin
            TAccessibilityDiagnostics.RecordTmsAdvStringGridRefreshScratchListAllocation(1);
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

  lFixedColCount := Min(fGrid.FixedCols, fGrid.ColCount);
  lFixedRowCount := Min(fGrid.FixedRows, fGrid.RowCount);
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
    TAccessibilityDiagnostics.RecordTmsAdvStringGridRefresh(lCellProbeCount, lCreatedCount,
      lStopwatch.ElapsedTicks);
  end;
end;

procedure TAccessibilityAdvStringGridProvider.RememberChildrenPreparation;
begin
  fPreparedValid := False;
  if (fGrid = nil) or IsDisconnected or not fGrid.HandleAllocated or
    not ControlIsInActiveVisibleTree(fGrid) then
  begin
    Exit;
  end;

  fPreparedViewport.Capture(fGrid);
  fPreparedScalars.Capture(fGrid);
  fPreparedExact := fPreparedViewport.IsExact and CheckCellLayout(True);
  if not fPreparedExact then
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

class procedure TAccessibilityTmsAdvStringGridAdapters.SetGridHeadersFromNative(aGrid: TAdvStringGrid);
var
  lColumnIndices: TArray<Integer>;
  lRowIndices: TArray<Integer>;
begin
  if aGrid = nil then
  begin
    raise EArgumentNilException.Create('Grid must not be nil.');
  end;
  if (aGrid.FixedRows > 0) and (aGrid.ColumnHeaders.Count > 0) then
  begin
    lRowIndices := [0];
  end;
  if (aGrid.FixedCols > 0) and (aGrid.RowHeaders.Count > 0) then
  begin
    lColumnIndices := [0];
  end;
  TAccessibilityVclAdapters.SetGridHeaders(aGrid, lRowIndices, lColumnIndices);
end;

class procedure TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(
  const aRegistry: IAccessibilityAdapterRegistry);
begin
  if aRegistry <> nil then
  begin
    aRegistry.RegisterAdapter(TAdvStringGrid, TAdvStringGridAdapter.Create);
  end;
end;

initialization
  TAccessibilityEditProtection.RegisterInplaceEditorTextPolicy(AdvGridInplaceEditorTextState);
  TAccessibilityGridText.RegisterTmsMaskPolicy(AdvGridCellIsMasked, AdvGridStorageColumn);

finalization
  TAccessibilityEditProtection.RegisterInplaceEditorTextPolicy(nil);
  TAccessibilityGridText.RegisterTmsMaskPolicy(nil, nil);

end.
