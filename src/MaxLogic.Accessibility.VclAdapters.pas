unit MaxLogic.Accessibility.VclAdapters;

interface

uses
  System.Classes, System.Types,
  Winapi.ActiveX, Winapi.Windows,
  Vcl.Controls, Vcl.Forms, Vcl.Grids,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.UIAutomationCore,
  MaxLogic.Accessibility.VclControlProvider, MaxLogic.Accessibility.VclGridCore,
  MaxLogic.Accessibility.VclInvokeDispatch;

type
  IAccessibilityVclProviderAdapter = interface
    ['{D5B0E9EE-408D-426B-9FF8-7E3A2BB90057}']
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  IAccessibilityVclControlProviderInfo = MaxLogic.Accessibility.VclControlProvider.IAccessibilityVclControlProviderInfo;

  IAccessibilityVclProviderLookup = interface
    ['{BE71B85E-441E-45EE-96F6-504148877F0A}']
    function TryFindProviderForControl(aControl: TControl; out aProvider: IRawElementProviderSimple): Boolean;
  end;

  IAccessibilityVclProviderRuntimeInternal = interface
    ['{3318F903-76F0-48B2-90CC-203037295357}']
    function ReconcileProviderHierarchy(const aTree: IAccessibilityScanTree): Boolean;
  end;

  IAccessibilityVclHoverGeometryPartition =
    MaxLogic.Accessibility.VclControlProvider.IAccessibilityVclHoverGeometryPartition;
  IAccessibilityListBoxSelectionTracker =
    MaxLogic.Accessibility.VclControlProvider.IAccessibilityListBoxSelectionTracker;
  IAccessibilityCheckListStatePublisher =
    MaxLogic.Accessibility.VclControlProvider.IAccessibilityCheckListStatePublisher;

  TAccessibilityGridCellDescription = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridCellDescription;
  IAccessibilityGridCellText = MaxLogic.Accessibility.VclGridCore.IAccessibilityGridCellText;
  TAccessibilityGridCellProvider = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridCellProvider;
  TAccessibilityTmsGridCellMask = MaxLogic.Accessibility.VclGridCore.TAccessibilityTmsGridCellMask;
  TAccessibilityTmsGridStorageColumn = MaxLogic.Accessibility.VclGridCore.TAccessibilityTmsGridStorageColumn;
  TAccessibilityGridText = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridText;

  TGridHeaderAxis = MaxLogic.Accessibility.VclGridCore.TGridHeaderAxis;
  TGridHeaderAxes = MaxLogic.Accessibility.VclGridCore.TGridHeaderAxes;
  TAccessibilityGridTableProvider = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridTableProvider;
  TAccessibilityGridTableItemProvider = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridTableItemProvider;
  TAccessibilityHostedGridCellProvider = MaxLogic.Accessibility.VclGridCore.TAccessibilityHostedGridCellProvider;
  TAccessibilityHostedGridProvider = MaxLogic.Accessibility.VclGridCore.TAccessibilityHostedGridProvider;
  TAccessibilityGridSelectionEvents = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridSelectionEvents;
  TAccessibilityVclInvokeDispatch = MaxLogic.Accessibility.VclInvokeDispatch.TAccessibilityVclInvokeDispatch;
  TAccessibilityGridClock = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridClock;
  TAccessibilityGridPreparationWatch = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridPreparationWatch;
  TAccessibilityGridViewport = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridViewport;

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

  TAccessibilityVclProviderBuilder = record
  public
    class function BuildForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry = nil):
      IAccessibilityProviderNode; overload; static;
    class function BuildForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry;
      const aApi: IAccessibilityUiaApi):
      IAccessibilityProviderNode; overload; static;
  end;

  TAccessibilityGridDescriptionSuppressedFunc =
    MaxLogic.Accessibility.VclGridCore.TAccessibilityGridDescriptionSuppressedFunc;
  TAccessibilityGridNotificationProc = MaxLogic.Accessibility.VclGridCore.TAccessibilityGridNotificationProc;

  TAccessibilityVclAdaptersInternals = record
  public
    class function BuildFormFromTree(aForm: TCustomForm; const aTree: IAccessibilityScanTree;
      const aRegistry: IAccessibilityAdapterRegistry; const aApi: IAccessibilityUiaApi):
      IAccessibilityProviderNode; static;
    // Queues aAction on the invoke dispatcher that provider Invoke and MSAA default actions use.
    class function QueueTestInvoke(const aAction: TThreadProcedure): HResult; static;
    class procedure ReleaseIdleInvokeDispatch; static;
    class procedure ResetProcessCaches; static;
    class procedure SetGridManagerCallbacks(const aSuppressed: TAccessibilityGridDescriptionSuppressedFunc;
      const aOnDrawGridDescriptionChanged: TAccessibilityGridNotificationProc;
      const aOnGridHeadersChanged: TAccessibilityGridNotificationProc); static;
  end;

implementation

uses
  System.Actions, System.Generics.Collections, System.SysUtils, System.Variants,
  Winapi.CommCtrl, Winapi.Messages,
  Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Hints, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclHelpers, MaxLogic.Accessibility.VclListMemoProviders,
  MaxLogic.Accessibility.VclStringGridProvider;

type
  TAccessibilityVclControlAccess = class(TControl);
  TAccessibilityVclWinControlAccess = class(TWinControl);

  IAccessibilityVclRootProvider = interface
    ['{28654175-22FB-4F34-BDE7-8D82E7087897}']
    procedure AddHitTestRoot(const aRoot: IRawElementProviderFragmentRoot);
    procedure RegisterControlProvider(aControl: TControl; const aNode: IAccessibilityProviderNode);
  end;

  TExplicitTextAdapter = class(TInterfacedObject, IAccessibilityControlAdapter)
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
    procedure RegisterControlProvider(aControl: TControl; const aNode: IAccessibilityProviderNode);
    function ReconcileProviderHierarchy(const aTree: IAccessibilityScanTree): Boolean;
    function TryFindProviderForControl(aControl: TControl; out aProvider: IRawElementProviderSimple): Boolean;
    function VclGeometryPartitionsHoverTargets: Boolean;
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
    Exit(CreateStringGridProvider(aNode.Control as TDrawGrid, aNextRuntimeId, aNode.Name, aNode.HelpText, aApi));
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
      aRootProvider.RegisterControlProvider(aScanNode.Child(i).Control, lChildProvider);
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
  Result := CreateStringGridProvider(aControl as TStringGrid, aRuntimeId, aName, aHelpText, aApi);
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
  Result := CreateMemoProvider(aControl as TCustomMemo, aRuntimeId, aName, aHelpText, aApi);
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
  Result := CreateListBoxProvider(aControl as TCustomListBox, aRuntimeId, aName, aHelpText, aApi);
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
  Result := CreateStatusBarProvider(aControl as TCustomStatusBar, [aRuntimeId], aHelpText, aApi);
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
      RegisterControlProvider(aScanNode.Child(i).Control, lChildProvider);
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
end;

destructor TAccessibilityVclFormProviderRoot.Destroy;
begin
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
  const aNode: IAccessibilityProviderNode);
var
  lNodeInternal: IAccessibilityProviderNodeInternal;
begin
  if (aControl <> nil) and (aNode <> nil) then
  begin
    if (aControl is TPageControl) or (aControl is TTabSheet) then
    begin
      fHasPageControls := True;
    end;
    fProviderNodesByControl.AddOrSetValue(Pointer(aControl), aNode);
    if not Supports(aNode, IAccessibilityProviderNodeInternal, lNodeInternal) or
      not (lNodeInternal.ProviderObject is TAccessibilityVclControlProvider) then
    begin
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
    lControlProvider.SyncScannerName(lScanNode.Name);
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
  lNode: IAccessibilityProviderNode;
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
    if fProviderNodesByControl.TryGetValue(Pointer(lControl), lNode) and (lNode <> nil) then
    begin
      aProvider := lNode.FragmentProvider;
      if aProvider <> nil then
      begin
        Exit(True);
      end;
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


class function TAccessibilityVclAdapters.ControlActionIsReachable(aControl: TControl): Boolean;
begin
  Result := MaxLogic.Accessibility.VclHelpers.ControlActionIsReachable(aControl);
end;

class function TAccessibilityVclAdapters.ShouldRetainGridChildren(aGrid: TWinControl): Boolean;
begin
  Result := MaxLogic.Accessibility.VclGridCore.ShouldRetainGridChildren(aGrid);
end;

class function TAccessibilityVclAdapters.WindowControlOwnsFocus(aControl: TWinControl): Boolean;
begin
  Result := MaxLogic.Accessibility.VclHelpers.WindowControlOwnsFocus(aControl);
end;

class function TAccessibilityVclAdapters.SetHostedGridFocus(aGrid: TWinControl): HResult;
begin
  Result := MaxLogic.Accessibility.VclGridCore.SetHostedGridFocus(aGrid);
end;

class function TAccessibilityVclAdapters.HasDrawGridCellDescription(aControl: TControl): Boolean;
begin
  Result := MaxLogic.Accessibility.VclGridCore.HasDrawGridCellDescription(aControl);
end;

class procedure TAccessibilityVclAdapters.ClearGridCellDescription(aGrid: TDrawGrid);
begin
  MaxLogic.Accessibility.VclGridCore.ClearGridCellDescription(aGrid);
end;

class procedure TAccessibilityVclAdapters.SetGridCellDescription(aGrid: TDrawGrid;
  aDescription: TAccessibilityGridCellDescription);
begin
  MaxLogic.Accessibility.VclGridCore.SetGridCellDescription(aGrid, aDescription);
end;

class procedure TAccessibilityVclAdapters.ClearGridHeaders(aGrid: TStringGrid);
begin
  MaxLogic.Accessibility.VclGridCore.ClearGridHeaders(aGrid);
end;

class procedure TAccessibilityVclAdapters.SetGridHeaders(aGrid: TStringGrid;
  const aHeaderRows, aHeaderColumns: array of Integer);
begin
  MaxLogic.Accessibility.VclGridCore.SetGridHeaders(aGrid, aHeaderRows, aHeaderColumns);
end;

class function TAccessibilityVclAdapters.CreateTmsInplaceEditorProvider(aEditor: TInplaceEdit;
  const aApi: IAccessibilityUiaApi): IRawElementProviderSimple;
begin
  Result := MaxLogic.Accessibility.VclGridCore.CreateTmsInplaceEditorProvider(aEditor, aApi);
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
  aRegistry.RegisterAdapter(TCustomPanel, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TCustomMemo, TMemoAdapter.Create);
  aRegistry.RegisterAdapter(TCustomListBox, TListBoxAdapter.Create);
  aRegistry.RegisterAdapter(TCustomStatusBar, TStatusBarAdapter.Create);
  aRegistry.RegisterAdapter(TGraphicControl, TExplicitTextAdapter.Create);
  aRegistry.RegisterAdapter(TStringGrid, TStringGridAdapter.Create);
end;

class function TAccessibilityVclAdapters.UsesStringGridProvider(const aProvider: IRawElementProviderSimple): Boolean;
begin
  Result := MaxLogic.Accessibility.VclStringGridProvider.UsesStringGridProvider(aProvider);
end;

class procedure TAccessibilityVclAdaptersInternals.ReleaseIdleInvokeDispatch;
begin
  TAccessibilityVclInvokeDispatch.ReleaseIdleInvokeDispatch;
end;

class function TAccessibilityVclAdaptersInternals.QueueTestInvoke(const aAction: TThreadProcedure): HResult;
begin
  // Test hook: provider Invoke needs an active form, which a non-interactive session cannot have.
  Result := TAccessibilityVclInvokeDispatch.QueueInvoke(aAction);
end;

class procedure TAccessibilityVclAdaptersInternals.ResetProcessCaches;
begin
  ResetVclAdapterRttiPropertyCache;
end;

class procedure TAccessibilityVclAdaptersInternals.SetGridManagerCallbacks(
  const aSuppressed: TAccessibilityGridDescriptionSuppressedFunc;
  const aOnDrawGridDescriptionChanged: TAccessibilityGridNotificationProc;
  const aOnGridHeadersChanged: TAccessibilityGridNotificationProc);
begin
  MaxLogic.Accessibility.VclGridCore.SetGridManagerCallbacks(aSuppressed, aOnDrawGridDescriptionChanged,
    aOnGridHeadersChanged);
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

TAccessibilityHintControllerInternals.SetGridCellMaskCheck(HintControlCellIsMasked);

finalization

TAccessibilityHintControllerInternals.SetGridCellMaskCheck(nil);
TAccessibilityVclInvokeDispatch.FinalizeDispatch;

end.
