unit MaxLogic.Accessibility.VclStringGridProvider;

interface

uses
  Vcl.Grids,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.UIAutomationCore;

function CreateStringGridProvider(aGrid: TDrawGrid; aRuntimeId: Integer; const aName: string; const aHelpText: string;
  const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
function UsesStringGridProvider(const aProvider: IRawElementProviderSimple): Boolean;

implementation

uses
  System.Classes, System.Diagnostics, System.Generics.Collections, System.Math, System.SysUtils, System.Types,
  Winapi.ActiveX, Winapi.Windows,
  Vcl.Controls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclGridCore, MaxLogic.Accessibility.VclHelpers;

type
  TAccessibilityDrawGridAccess = class(TDrawGrid);

  TAccessibilityStringGridProvider = class;

  TAccessibilityStringGridCellProvider = class(TAccessibilityHostedGridCellProvider)
  private
    fGrid: TDrawGrid;
    fGridProvider: TAccessibilityStringGridProvider;
    function IsVisibleCell: Boolean;
  protected
    function CanReadCellDescription: Boolean; override;
    function CellDescriptionIsVisible: Boolean; override;
    function CellIsMasked: Boolean; override;
    function CellIsSelected: Boolean; override;
    function HasMaskedCellValue: Boolean; override;
    function ReadCellText(aAllowMasked: Boolean): string; override;
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    function SelectCore: HResult; override;
  public
    constructor Create(aGridProvider: TAccessibilityStringGridProvider; aGrid: TDrawGrid; aCol: Integer;
      aRow: Integer; const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi);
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

  TAccessibilityStringGridProvider = class(TAccessibilityHostedGridProvider)
  private
    fGrid: TDrawGrid;
    fRows: TDictionary<Integer, IAccessibilityProviderNode>;
    procedure BuildVisibleCells;
    function CellProvider(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
    function ChildrenPreparationIsCurrent: Boolean;
    procedure ClearRowProviders;
    function EnsureCellProvider(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
    function EnsureCellProviderDirect(aCol: Integer; aRow: Integer): IAccessibilityProviderNode;
    function EnsureRowProvider(aRow: Integer): IAccessibilityProviderNode;
    function EnsureRowProviderDirect(aRow: Integer): IAccessibilityProviderNode;
    function CanExposeFocusedItem: Boolean;
    procedure EnsureVisibleCellProvider(aCol: Integer; aRow: Integer; aMetricsEnabled: Boolean;
      var aCellProbeCount: Integer; var aCreatedCount: Integer);
    procedure EnsureVisibleRowProvider(aRow: Integer; aMetricsEnabled: Boolean; var aRowProbeCount: Integer;
      var aCreatedCount: Integer);
    function IsVisibleCell(aCol: Integer; aRow: Integer): Boolean;
    procedure RefreshVisibleCells;
    procedure RefreshVisibleRows;
    procedure RememberChildrenPreparation;
    function RowProvider(aRow: Integer): IAccessibilityProviderNode;
  protected
    function CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean; override;
    function HasFocusableGridItem: Boolean; override;
    function HeaderProviderAt(aCol, aRow: Integer): IAccessibilityProviderNode; override;
    procedure PrepareChildrenForNavigation; override;
    function ResolveFocusedChildProvider: IAccessibilityProviderNode; override;
    function ResolveGridItemProvider(aColumn: Integer; aRow: Integer): IAccessibilityProviderNode; override;
    function ResolveSelectedChildProvider: IAccessibilityProviderNode; override;
  public
    constructor Create(aGrid: TDrawGrid; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    destructor Destroy; override;
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment):
      HResult; override; stdcall;
    function TryGetFocusedItem(out aProvider: IRawElementProviderSimple; out aName: string): Boolean; override;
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
  lHasRect: Boolean;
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
  lCellProbeCount := 0;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
    Inc(lCellProbeCount);
  end else begin
    lStopwatch := Default(TStopwatch);
  end;

  try
    if fGrid is TStringGrid then
    begin
      lHasRect := TryGetVisibleGridCellRect(fGrid, fCol, fRow, lCellRect);
    end else begin
      lHasRect := TryGetClippedGridCellRect(fGrid, fCol, fRow, lCellRect);
    end;
    if not lHasRect then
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

function TAccessibilityStringGridCellProvider.IsVisibleCell: Boolean;
begin
  Result := (fGrid <> nil) and ControlIsInActiveVisibleTree(fGrid) and GridCellIsVisible(fGrid, fCol, fRow);
end;


function TAccessibilityStringGridCellProvider.CellIsSelected: Boolean;
begin
  Result := (fGrid.Col = fCol) and (fGrid.Row = fRow);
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
  if (fGrid = nil) or IsDisconnected or ShouldRetainGridChildren(fGrid) then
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
  if ShouldRetainGridChildren(fGrid) then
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
begin
  inherited CreateHostedGrid(aGrid, aRuntimeId, aName, aHelpText, aApi);
  fRows := TDictionary<Integer, IAccessibilityProviderNode>.Create;
  fGrid := aGrid;
  BuildVisibleCells;
end;

destructor TAccessibilityStringGridProvider.Destroy;
begin
  fRows.Free;
  inherited Destroy;
end;

function TAccessibilityStringGridProvider.HasFocusableGridItem: Boolean;
begin
  Result := CanExposeFocusedItem;
end;

function TAccessibilityStringGridProvider.ResolveFocusedChildProvider: IAccessibilityProviderNode;
begin
  Result := nil;
  if not CanExposeFocusedItem then
  begin
    Exit;
  end;

  if GridUsesRowSelection(fGrid) then
  begin
    Result := EnsureRowProvider(fGrid.Row);
  end else begin
    Result := EnsureCellProvider(fGrid.Col, fGrid.Row);
  end;
end;

function TAccessibilityStringGridProvider.ResolveGridItemProvider(aColumn: Integer; aRow: Integer):
  IAccessibilityProviderNode;
begin
  Result := EnsureCellProvider(aColumn, aRow);
end;

function TAccessibilityStringGridProvider.ResolveSelectedChildProvider: IAccessibilityProviderNode;
begin
  if GridUsesRowSelection(fGrid) then
  begin
    Result := EnsureRowProvider(fGrid.Row);
  end else begin
    Result := EnsureCellProvider(fGrid.Col, fGrid.Row);
  end;
end;


function TAccessibilityStringGridProvider.CanExposeFocusedItem: Boolean;
begin
  if GridUsesRowSelection(fGrid) then
  begin
    Exit(GridRowIsVisible(fGrid, fGrid.Row));
  end;
  Result := IsVisibleCell(fGrid.Col, fGrid.Row);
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


procedure TAccessibilityStringGridProvider.PrepareChildrenForNavigation;
begin
  if ChildrenPreparationIsCurrent then
  begin
    inherited PrepareChildrenForNavigation;
    Exit;
  end;
  // Keep the prepared semantic items until VCL creates the replacement HWND.
  if ShouldRetainGridChildren(fGrid) then
  begin
    Exit;
  end;
  inherited PrepareChildrenForNavigation;

  RefreshVisibleCells;
  RefreshVisibleRows;
  RememberChildrenPreparation;
end;



function CreateStringGridProvider(aGrid: TDrawGrid; aRuntimeId: Integer; const aName: string; const aHelpText: string;
  const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityStringGridProvider.Create(aGrid, aRuntimeId, aName, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

function UsesStringGridProvider(const aProvider: IRawElementProviderSimple): Boolean;
var
  lNode: IAccessibilityProviderNodeInternal;
begin
  Result := Supports(aProvider, IAccessibilityProviderNodeInternal, lNode) and
    (lNode.ProviderObject is TAccessibilityStringGridProvider);
end;

end.
