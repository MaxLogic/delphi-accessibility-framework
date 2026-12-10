unit MaxLogic.Accessibility.Scanner;

interface

uses
  System.Classes, System.Generics.Collections,
  Winapi.Windows,
  Vcl.Controls, Vcl.Forms, Vcl.Grids;

type
  TAccessibilityGridCellDescription = function(aGrid: TDrawGrid; aCol, aRow: Integer): string of object;

  TAccessibilityGridDescriptionDeclaration = class(TComponent)
  public
    Callback: TAccessibilityGridCellDescription;
    class function Find(aGrid: TDrawGrid): TAccessibilityGridDescriptionDeclaration; static;
    class function IsForDrawGrid(aControl: TControl): Boolean; static;
  end;

  TAccessibilityTextInfo = record
    Name: string;
    HelpText: string;
    function IsEmpty: Boolean;
  end;

  TAccessibilityControlInfo = record
    Control: TControl;
    Name: string;
    HelpText: string;
    IncludeInTree: Boolean;
    class function Include(aControl: TControl; const aName: string; const aHelpText: string):
      TAccessibilityControlInfo; static;
    class function Omit: TAccessibilityControlInfo; static;
  end;

  IAccessibilityControlAdapter = interface
    ['{E88A19B1-623E-4F1F-8908-F18ACAF50B0E}']
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
  end;

  IAccessibilityAdapterRegistry = interface
    ['{C4B7B873-E5AF-467C-89D8-9049B64C682E}']
    procedure RegisterAdapter(aControlClass: TControlClass; const aAdapter: IAccessibilityControlAdapter);
    function ResolveAdapter(aControl: TControl): IAccessibilityControlAdapter;
  end;

  TAccessibilityAdapterRegistrar = procedure(const aRegistry: IAccessibilityAdapterRegistry);

  IAccessibilityScanNode = interface
    ['{23EEB75F-8D0F-4EF0-BBFE-F172BBA2D1BF}']
    function Child(aIndex: Integer): IAccessibilityScanNode;
    function ChildCount: Integer;
    function Control: TControl;
    function HelpText: string;
    function Name: string;
  end;

  IAccessibilityScanNodeLabelRelationship = interface
    ['{58CE40D0-810D-462B-A75F-F6820F735B43}']
    function AssociatedLabelControl: TControl;
  end;

  TAccessibilityNativeLabelAssociation = record
    Control: TWinControl;
    IsCollection: Boolean;
    LabelControl: TControl;
  end;

  IAccessibilityScanTreeNativeLabels = interface
    ['{13C8BCFA-B1AA-4178-8EE2-4813773C3DE6}']
    function NativeLabels: TArray<TAccessibilityNativeLabelAssociation>;
  end;

  IAccessibilityScanTree = interface
    ['{CC3744F4-72A1-4E26-A20F-21CED9C5CC03}']
    function FindNode(aControl: TControl): IAccessibilityScanNode;
    function FlattenedNodes: TArray<IAccessibilityScanNode>;
    function Revision: Integer;
    function Root: IAccessibilityScanNode;
  end;

  IAccessibilityObservedFormScan = interface
    ['{2753C9B1-3587-4C4D-AB63-C4D8B79E1F3A}']
    procedure Refresh;
    function Revision: Integer;
    function Tree: IAccessibilityScanTree;
  end;

  TAccessibilityAdapterRegistry = class(TInterfacedObject, IAccessibilityAdapterRegistry)
  private
    fAdapters: TDictionary<TControlClass, IAccessibilityControlAdapter>;
  public
    class function Compose(const aRegistrars: array of TAccessibilityAdapterRegistrar):
      IAccessibilityAdapterRegistry; static;
    constructor Create;
    destructor Destroy; override;
    procedure RegisterAdapter(aControlClass: TControlClass; const aAdapter: IAccessibilityControlAdapter);
    function ResolveAdapter(aControl: TControl): IAccessibilityControlAdapter;
  end;

  TAccessibilityInplaceEditorTextState = (ietsOther, ietsUnavailable, ietsOrdinary, ietsMasked);
  TAccessibilityInplaceEditorTextPolicy = function(aEditor: TInplaceEdit;
    aCheckPassword: Boolean): TAccessibilityInplaceEditorTextState;
  TAccessibilityInplaceEditorLoadPolicy = function(aEditor: TInplaceEdit): TAccessibilityInplaceEditorTextState;

  TAccessibilityEditProtection = record
  public
    class function CanReadMaskedText(aAllowMasked: Boolean = False): Boolean; static;
    class function BoundaryMessageIsProtected(aControl: TControl): Boolean; static;
    class function CanMask(aControl: TControl): Boolean; static;
    class function IsMasked(aControl: TControl): Boolean; static;
    class function IsMaskedWithoutGridContext(aControl: TControl): Boolean; static;
    class function InplaceEditorTextIsUnavailable(aControl: TControl): Boolean; static;
    class function InplaceEditorLoadedText(aEditor: TInplaceEdit): TAccessibilityInplaceEditorTextState; static;
    class procedure RegisterInplaceEditorTextPolicy(aPolicy: TAccessibilityInplaceEditorTextPolicy); static;
    class procedure RegisterInplaceEditorLoadedText(aPolicy: TAccessibilityInplaceEditorLoadPolicy); static;
    class function MustCheckStoredName(aControl: TControl): Boolean; static;
    class function ProcessAllowsReadback: Boolean; static;
    class function ReadEditText(aControl: TControl): string; static;
    class function ReadMaskedEditText(aControl: TControl): string; static;
    class function ReadMaskAndName(aControl: TControl; const aNode: IAccessibilityScanNode;
      out aName: string): Boolean; static;
    class function SafeHint(aControl: TControl; const aHint: string): string; static;
    class function ProtectText(aControl: TControl; const aText: string; aRedact: Boolean;
      aAllowSafeText: Boolean = False): string; static;
  end;

  TAccessibilityTextExtractor = record
  public
    class function Extract(aControl: TControl): TAccessibilityTextInfo; static;
  end;

  TAccessibilityNameAuditKind = (nakMissingName, nakFallbackName, nakAmbiguousLabel, nakProtected);

  TAccessibilityNameAuditIssue = record
    ControlName: string;
    ControlClass: string;
    Kind: TAccessibilityNameAuditKind;
  end;

  TAccessibilityNameAuditReport = record
    ControlsExamined: Integer;
    Truncated: Boolean;
    Issues: TArray<TAccessibilityNameAuditIssue>;
  end;

  TAccessibilityScanner = record
  public
    // Explicit VCL-thread audit. The report contains component identifiers and reason codes.
    class function AuditFormNames(aForm: TCustomForm; aMaxControls: Integer = 512):
      TAccessibilityNameAuditReport; static;

    class function AllocatedControlHandle(aControl: TControl): HWND; static;
    class function ObserveForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry = nil):
      IAccessibilityObservedFormScan; overload; static;
    class function ObserveForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry;
      aNativeLabelNames: Boolean): IAccessibilityObservedFormScan; overload; static;
    class procedure ReleaseRetainedControlHooks; static;
    class function ScanForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry = nil):
      IAccessibilityScanTree; static;
  end;

  TAccessibilityScannerInternals = record
  public
    class procedure ResetProcessCaches; static;
  end;

implementation

uses
  System.Actions, System.Generics.Defaults, System.Rtti, System.StrUtils, System.SysUtils, System.Types,
  System.TypInfo, System.Variants,
  Winapi.Messages,
  Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.ToolWin,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Text;

type
  TSortedChildEntry = record
    Control: TControl;
    OriginalIndex: Integer;
    SortKey: Integer;
  end;

  TScannerLabelResolution = (slrNone, slrResolved, slrAmbiguous);

  TScannerLabelCandidate = record
    Control: TControl;
    FocusControl: TControl;
    Text: string;
  end;

  TScannerCollectionGeometry = record
    Bounds: TRect;
    Control: TControl;
    HasAdjacentLabel: Boolean;
    Labels: TArray<TScannerLabelCandidate>;
  end;

  TScannerLabelRelationshipState = record
    ActiveVisible: Boolean;
    Bounds: TRect;
    Control: TControl;
    FocusControl: TControl;
    Hint: string;
    IsLabel: Boolean;
    IsLabelTarget: Boolean;
    Parent: TWinControl;
    Text: string;
  end;

  TScannerControlAccess = class(TControl);
  TScannerEditAccess = class(TCustomEdit);
  TScannerGridAccess = class(TCustomGrid);
  TScannerWinControlAccess = class(TWinControl);

  TScanEditNameNotifications = class(TComponent)
  private
    fControls: THashSet<Pointer>;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;
    function HasCapacity: Boolean;
    function IsLive(aControl: TControl): Boolean;
    procedure Watch(aControl: TControl);
    function MayExposeName(aControl: TControl): Boolean;
    function SafeHelpText(aControl: TControl; const aHelpText: string): string;
  end;

  IScanEditNames = interface
    ['{D81A6B4E-247D-4BA1-B850-A301469DEF2D}']
    function HasCapacity: Boolean;
    function IsLive(aControl: TControl): Boolean;
    procedure Watch(aControl: TControl);
    function MayExposeName(aControl: TControl): Boolean;
    function SafeHelpText(aControl: TControl; const aHelpText: string): string;
  end;

  TScanEditNames = class(TInterfacedObject, IScanEditNames)
  private
    fNotifications: TScanEditNameNotifications;
  public
    constructor Create;
    destructor Destroy; override;
    function HasCapacity: Boolean;
    function IsLive(aControl: TControl): Boolean;
    procedure Watch(aControl: TControl);
    function MayExposeName(aControl: TControl): Boolean;
    function SafeHelpText(aControl: TControl; const aHelpText: string): string;
  end;
  IScannedNameForMask = interface
    ['{107C7E90-39D0-48D6-996D-F2263A6E0A19}']
    function NameForMask(aMasked: Boolean): string;
  end;

  TScannerLabelAccess = class(TCustomLabel);

  TRttiPropertyCache = class
  private
    fPropsByClass: TObjectDictionary<NativeUInt, TDictionary<string, PPropInfo>>;
  public
    constructor Create;
    destructor Destroy; override;
    function Find(aObject: TObject; const aPropertyName: string): PPropInfo;
  end;

  TAccessibilityScanNode = class(TInterfacedObject, IAccessibilityScanNode,
    IAccessibilityScanNodeLabelRelationship, IScannedNameForMask)
  private
    fAssociatedLabelControl: TControl;
    fChildren: TList<IAccessibilityScanNode>;
    fControl: TControl;
    fEditNames: IScanEditNames;
    fHelpText: string;
    fName: string;
    fWatchName: Boolean;
  public
    constructor Create(aControl: TControl; const aName: string; const aHelpText: string;
      aAssociatedLabelControl: TControl; const aEditNames: IScanEditNames = nil; aWatchName: Boolean = False);
    function AssociatedLabelControl: TControl;
    destructor Destroy; override;
    procedure AddChild(const aChild: IAccessibilityScanNode);
    function Child(aIndex: Integer): IAccessibilityScanNode;
    function ChildCount: Integer;
    function Control: TControl;
    function HelpText: string;
    function Name: string;
    function NameForMask(aMasked: Boolean): string;
  end;

  TAccessibilityScanTree = class(TInterfacedObject, IAccessibilityScanTree, IAccessibilityScanTreeNativeLabels)
  private
    fFlattenedNodes: TArray<IAccessibilityScanNode>;
    fNativeLabels: TArray<TAccessibilityNativeLabelAssociation>;
    fNodeCount: Integer;
    fNodesByControl: TDictionary<Pointer, IAccessibilityScanNode>;
    fRevision: Integer;
    fRoot: IAccessibilityScanNode;
    procedure AddFlattenedChildren(const aNode: IAccessibilityScanNode; var aNodes:
      TArray<IAccessibilityScanNode>; var aIndex: Integer);
    procedure BuildFlattenedNodes;
    procedure IndexNode(const aNode: IAccessibilityScanNode);
  public
    constructor Create(const aRoot: IAccessibilityScanNode; aRevision: Integer;
      const aNativeLabels: TArray<TAccessibilityNativeLabelAssociation>);
    destructor Destroy; override;
    function FindNode(aControl: TControl): IAccessibilityScanNode;
    function FlattenedNodes: TArray<IAccessibilityScanNode>;
    function NativeLabels: TArray<TAccessibilityNativeLabelAssociation>;
    function Revision: Integer;
    function Root: IAccessibilityScanNode;
  end;

  TAccessibilityObservedFormScan = class;

  TAccessibilityControlHook = class(TComponent)
  private
    fControl: TWinControl;
    fDispatchDepth: Integer;
    fObservedScan: TAccessibilityObservedFormScan;
    fOriginalWindowProc: TWndMethod;
    fPassive: Boolean;
    fRetained: Boolean;
    procedure Detach;
    function Passivate: Boolean;
    procedure ReleaseIfUnchained;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    class procedure ReleaseRetainedHooks; static;
    constructor Create(aObservedScan: TAccessibilityObservedFormScan; aControl: TWinControl); reintroduce;
    destructor Destroy; override;
    procedure WindowProc(var aMessage: TMessage);
  end;

  TAccessibilityObservedFormScan = class(TInterfacedObject, IAccessibilityObservedFormScan)
  private
    fCollectionGeometry: TArray<TScannerCollectionGeometry>;
    fForm: TCustomForm;
    fHooks: TDictionary<Pointer, TAccessibilityControlHook>;
    fLabelRelationshipState: TArray<TScannerLabelRelationshipState>;
    fNativeLabelNames: Boolean;
    fRegistry: IAccessibilityAdapterRegistry;
    fRefreshPending: Boolean;
    fRevision: Integer;
    fTree: IAccessibilityScanTree;
    function CollectionGeometryChanged: Boolean;
    procedure EnsureFresh;
    procedure HookWinControls(aControl: TWinControl);
    procedure Rebuild;
    procedure RemoveControlHook(aControl: TWinControl; aHook: TAccessibilityControlHook);
  public
    constructor Create(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry; aNativeLabelNames: Boolean);
    destructor Destroy; override;
    procedure ControlChanged;
    procedure Refresh;
    function Revision: Integer;
    function Tree: IAccessibilityScanTree;
  end;

var
  gRetainedHooks: TList<TAccessibilityControlHook>;

function SameWndMethod(const aLeft: TWndMethod; const aRight: TWndMethod): Boolean;
begin
  Result := (TMethod(aLeft).Code = TMethod(aRight).Code) and (TMethod(aLeft).Data = TMethod(aRight).Data);
end;

constructor TRttiPropertyCache.Create;
begin
  inherited Create;
  fPropsByClass := TObjectDictionary<NativeUInt, TDictionary<string, PPropInfo>>.Create([doOwnsValues]);
end;

destructor TRttiPropertyCache.Destroy;
begin
  fPropsByClass.Free;
  inherited Destroy;
end;

function TRttiPropertyCache.Find(aObject: TObject; const aPropertyName: string): PPropInfo;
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

  lClassKey := NativeUInt(lClassInfo);
  if not fPropsByClass.TryGetValue(lClassKey, lProperties) then
  begin
    lProperties := TDictionary<string, PPropInfo>.Create;
    fPropsByClass.Add(lClassKey, lProperties);
  end;

  if not lProperties.TryGetValue(aPropertyName, Result) then
  begin
    TAccessibilityDiagnostics.RecordScannerRttiPropertyLookup;
    Result := GetPropInfo(lClassInfo, aPropertyName);
    lProperties.Add(aPropertyName, Result);
  end;
end;

function ControlHasDirectCaption(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomForm) or (aControl is TCustomLabel) or (aControl is TStaticText) or
    (aControl is TCustomButton) or (aControl is TCustomCheckBox) or (aControl is TRadioButton) or
    (aControl is TCustomGroupBox) or (aControl is TCustomPanel) or (aControl is TTabSheet) or
    (aControl is TToolButton);
end;

function TryReadDirectObjectProperty(aObject: TObject; const aPropertyName: string; out aValue: TObject): Boolean;
begin
  Result := False;
  aValue := nil;
  if (aPropertyName = 'Action') and (aObject is TControl) then
  begin
    aValue := TScannerControlAccess(aObject).Action;
    Exit(True);
  end;

  if (aPropertyName = 'FocusControl') and (aObject is TCustomLabel) then
  begin
    aValue := TScannerLabelAccess(aObject).FocusControl;
    Exit(True);
  end;

  if (aPropertyName = 'EditLabel') and (aObject is TCustomLabeledEdit) then
  begin
    aValue := TCustomLabeledEdit(aObject).EditLabel;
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
    aValue := TAccessibilityText.Clean(TScannerControlAccess(lControl).Caption);
    Exit(True);
  end;

  if (aPropertyName = 'Text') and
    ((lControl is TCustomEdit) or (lControl is TCustomMemo) or (lControl is TCustomComboBox)) then
  begin
    aValue := TAccessibilityText.Clean(TScannerControlAccess(lControl).Text);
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

function LookupPropInfo(aObject: TObject; const aPropertyName: string; aCache: TRttiPropertyCache): PPropInfo;
begin
  if aCache <> nil then
  begin
    Exit(aCache.Find(aObject, aPropertyName));
  end;

  TAccessibilityDiagnostics.RecordScannerRttiPropertyLookup;
  Result := GetPropInfo(aObject.ClassInfo, aPropertyName);
end;

function ReadObjectProperty(aObject: TObject; const aPropertyName: string; aCache: TRttiPropertyCache = nil):
  TObject;
var
  lPropInfo: PPropInfo;
begin
  Result := nil;
  if TryReadDirectObjectProperty(aObject, aPropertyName, Result) then
  begin
    Exit;
  end;

  lPropInfo := LookupPropInfo(aObject, aPropertyName, aCache);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind = tkClass) then
  begin
    Result := GetObjectProp(aObject, lPropInfo);
  end;
end;

function ReadStringProperty(aObject: TObject; const aPropertyName: string; aCache: TRttiPropertyCache = nil): string;
var
  lPropInfo: PPropInfo;
begin
  Result := '';
  if TryReadDirectStringProperty(aObject, aPropertyName, Result) then
  begin
    Exit;
  end;

  lPropInfo := LookupPropInfo(aObject, aPropertyName, aCache);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind in [tkString, tkLString, tkWString, tkUString]) then
  begin
    Result := TAccessibilityText.Clean(GetStrProp(aObject, lPropInfo));
  end;
end;

function ReadNestedStringProperty(aObject: TObject; const aObjectPropertyName: string; const aStringPropertyName:
  string; aCache: TRttiPropertyCache = nil): string;
var
  lObject: TObject;
begin
  Result := '';
  lObject := ReadObjectProperty(aObject, aObjectPropertyName, aCache);
  if lObject <> nil then
  begin
    Result := ReadStringProperty(lObject, aStringPropertyName, aCache);
  end;
end;

function IsTextInputControl(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomEdit) or (aControl is TCustomComboBox);
end;

function IsNativeCollectionLabelTarget(aControl: TControl): Boolean;
begin
  Result := (aControl is TListBox) or (aControl is TCheckListBox) or
    (aControl is TTreeView) or (aControl is TListView);
end;

function IsLabelControl(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomLabel) or (aControl is TStaticText);
end;

function ControlIsInActiveVisibleTree(aControl: TControl): Boolean;
var
  lControl: TControl;
begin
  Result := False;
  lControl := aControl;
  while lControl <> nil do
  begin
    if not (lControl is TCustomForm) and not lControl.Visible then
    begin
      Exit;
    end;

    lControl := lControl.Parent;
  end;

  Result := True;
end;

function SortedChildren(aParent: TWinControl; aOwnerOrder: TDictionary<TComponent, Integer> = nil):
  TArray<TControl>; forward;

procedure CollectLabelRelationshipState(aParent: TWinControl; //PALOFF WARN19 bounded VCL parent/child tree walk
  aState: TList<TScannerLabelRelationshipState>);
var
  i: Integer;
  lChild: TControl;
  lChildren: TArray<TControl>;
  lFocusControl: TObject;
  lState: TScannerLabelRelationshipState;
begin
  lChildren := SortedChildren(aParent);
  for i := 0 to High(lChildren) do
  begin
    lChild := lChildren[i];
    lState := Default(TScannerLabelRelationshipState);
    lState.ActiveVisible := ControlIsInActiveVisibleTree(lChild);
    lState.Bounds := lChild.BoundsRect;
    lState.Control := lChild;
    lState.IsLabel := IsLabelControl(lChild);
    lState.IsLabelTarget := IsTextInputControl(lChild);
    lState.Hint := lChild.Hint;
    lState.Parent := lChild.Parent;
    if lState.IsLabel then
    begin
      lState.Text := TAccessibilityTextExtractor.Extract(lChild).Name;
      lFocusControl := ReadObjectProperty(lChild, 'FocusControl');
      if lFocusControl is TControl then
      begin
        lState.FocusControl := TControl(lFocusControl); //PALOFF STWA6 guarded by is TControl
      end;
    end;
    aState.Add(lState);

    if lChild is TWinControl then
    begin
      CollectLabelRelationshipState(TWinControl(lChild), aState); //PALOFF STWA6 guarded by is TWinControl
    end;
  end;
end;

function CaptureLabelRelationshipState(aForm: TCustomForm): TArray<TScannerLabelRelationshipState>;
var
  lFormState: TScannerLabelRelationshipState;
  lState: TList<TScannerLabelRelationshipState>;
begin
  lState := TList<TScannerLabelRelationshipState>.Create;
  try
    lFormState := Default(TScannerLabelRelationshipState);
    lFormState.ActiveVisible := True;
    lFormState.Bounds := aForm.BoundsRect;
    lFormState.Control := aForm;
    lFormState.Hint := aForm.Hint;
    lState.Add(lFormState);
    CollectLabelRelationshipState(aForm, lState);
    Result := lState.ToArray;
  finally
    lState.Free;
  end;
end;

function CurrentLabelRelationshipStateMatches(
  const aState: TArray<TScannerLabelRelationshipState>): Boolean;
var
  i: Integer;
  lControl: TControl;
  lFocusControl: TControl;
  lFocusObject: TObject;
  lText: string;
begin
  for i := 0 to High(aState) do
  begin
    TAccessibilityDiagnostics.RecordIdleProbe(aipLabelState);
    lControl := aState[i].Control;
    if (lControl = nil) or (csDestroying in lControl.ComponentState) then
    begin
      Exit(False);
    end;
    lFocusControl := nil;
    lText := '';
    if aState[i].IsLabel then
    begin
      lText := TAccessibilityTextExtractor.Extract(lControl).Name;
      lFocusObject := ReadObjectProperty(lControl, 'FocusControl');
      if lFocusObject is TControl then
      begin
        lFocusControl := TControl(lFocusObject); //PALOFF STWA6 guarded by is TControl
      end;
    end;
    if (aState[i].Hint <> lControl.Hint) or
      ((aState[i].IsLabel or aState[i].IsLabelTarget) and
      ((aState[i].ActiveVisible <> ControlIsInActiveVisibleTree(lControl)) or
      not System.Types.EqualRect(aState[i].Bounds, lControl.BoundsRect) or
      (aState[i].FocusControl <> lFocusControl) or (aState[i].Parent <> lControl.Parent) or
      (aState[i].Text <> lText))) then
    begin
      Exit(False);
    end;
  end;
  Result := True;
end;

function LabelScore(const aLabel: TScannerLabelCandidate; aControl: TControl): Integer;
const
  cMaximumLabelGap = 32;
  cOverlapTolerance = 8;
var
  lControlCenter: TPoint;
  lControlRect: TRect;
  lGap: Integer;
  lLabelCenter: TPoint;
  lLabelRect: TRect;
  lMaximumLabelGap: Integer;
  lOverlapTolerance: Integer;
begin
  if aLabel.FocusControl = aControl then
  begin
    Exit(0);
  end;

  lControlRect := aControl.BoundsRect;
  lLabelRect := aLabel.Control.BoundsRect;
  lControlCenter := Point((lControlRect.Left + lControlRect.Right) div 2,
    (lControlRect.Top + lControlRect.Bottom) div 2);
  lLabelCenter := Point((lLabelRect.Left + lLabelRect.Right) div 2,
    (lLabelRect.Top + lLabelRect.Bottom) div 2);
  lMaximumLabelGap := aControl.ScaleValue(cMaximumLabelGap);
  lOverlapTolerance := aControl.ScaleValue(cOverlapTolerance);
  lGap := lControlRect.Left - lLabelRect.Right;
  if (lLabelRect.Top <= lControlCenter.Y) and (lLabelRect.Bottom >= lControlCenter.Y) and
    (lGap >= -lOverlapTolerance) and (lGap <= lMaximumLabelGap) then
  begin
    Exit(1000 + Abs(lGap) + Abs(lControlCenter.Y - lLabelCenter.Y));
  end;

  lGap := lControlRect.Top - lLabelRect.Bottom;
  if (lGap >= -lOverlapTolerance) and (lGap <= lMaximumLabelGap) and
    (lLabelRect.Right >= lControlRect.Left) and (lLabelRect.Left <= lControlRect.Right) then
  begin
    Exit(2000 + Abs(lGap) + Abs(lControlCenter.X - lLabelCenter.X));
  end;

  Result := MaxInt;
end;

function HasAdjacentCollectionLabel(aControl: TControl; const aLabels: TArray<TScannerLabelCandidate>): Boolean;
begin
  for var lLabel in aLabels do
  begin
    if LabelScore(lLabel, aControl) < MaxInt then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

function FindAssociatedLabel(aControl: TControl; const aLabels: TArray<TScannerLabelCandidate>;
  aFocusLabels: TDictionary<TControl, TScannerLabelCandidate>; out aLabel: TScannerLabelCandidate;
  aNativeLinkedInputs: THashSet<TControl> = nil): TScannerLabelResolution;
var
  i: Integer;
  lAmbiguous: Boolean;
  lBestScore: Integer;
  lCandidate: TScannerLabelCandidate;
  lCandidateScore: Integer;
begin
  Result := slrNone;
  aLabel := Default(TScannerLabelCandidate);
  if (aControl = nil) or (aControl.Parent = nil) then
  begin
    Exit;
  end;

  if (aFocusLabels <> nil) and aFocusLabels.TryGetValue(aControl, aLabel) then
  begin
    Exit(slrResolved);
  end;

  // The form-wide native link set includes explicit labels omitted from the same-parent candidates.
  if (aNativeLinkedInputs <> nil) and aNativeLinkedInputs.Contains(aControl) then
  begin
    Exit;
  end;

  lAmbiguous := False;
  lBestScore := MaxInt;
  for i := 0 to High(aLabels) do
  begin
    lCandidate := aLabels[i];
    if (lCandidate.Control = aControl) or
      ((aNativeLinkedInputs <> nil) and (lCandidate.FocusControl <> nil)) then
    begin
      Continue;
    end;

    lCandidateScore := LabelScore(lCandidate, aControl);
    if lCandidateScore < lBestScore then
    begin
      lBestScore := lCandidateScore;
      aLabel := lCandidate;
      lAmbiguous := False;
    end else if lCandidateScore = lBestScore then
    begin
      lAmbiguous := True;
    end;
  end;
  if lBestScore < MaxInt then
  begin
    if lAmbiguous then
    begin
      Result := slrAmbiguous;
    end else begin
      Result := slrResolved;
    end;
  end;
end;

function BuildLabelCandidates(const aChildren: TArray<TControl>;
  out aFocusLabels: TDictionary<TControl, TScannerLabelCandidate>;
  aCache: TRttiPropertyCache; aIncludeHiddenParents: Boolean = False): TArray<TScannerLabelCandidate>;
var
  i: Integer;
  lCount: Integer;
  lFocusControl: TObject;
  lText: string;
begin
  aFocusLabels := nil;
  SetLength(Result, Length(aChildren));
  lCount := 0;
  for i := 0 to High(aChildren) do
  begin
    if not IsLabelControl(aChildren[i]) or not aChildren[i].Visible or
      (not aIncludeHiddenParents and not ControlIsInActiveVisibleTree(aChildren[i])) then
    begin
      Continue;
    end;

    if aIncludeHiddenParents and TAccessibilityEditProtection.IsMasked(aChildren[i]) then
    begin
      Continue;
    end;
    lText := TAccessibilityText.Clean(ReadStringProperty(aChildren[i], 'Caption', aCache));
    if lText = '' then
    begin
      Continue;
    end;

    Result[lCount].Control := aChildren[i];
    Result[lCount].Text := lText;
    lFocusControl := ReadObjectProperty(aChildren[i], 'FocusControl', aCache);
    if lFocusControl is TControl then
    begin
      Result[lCount].FocusControl := lFocusControl as TControl;
      if aFocusLabels = nil then
      begin
        aFocusLabels := TDictionary<TControl, TScannerLabelCandidate>.Create;
      end;

      if not aFocusLabels.ContainsKey(Result[lCount].FocusControl) then
      begin
        aFocusLabels.Add(Result[lCount].FocusControl, Result[lCount]);
      end;
    end;

    Inc(lCount);
  end;

  SetLength(Result, lCount);
end;

function ControlSortKey(aControl: TControl; aFallbackIndex: Integer;
  aOwnerOrder: TDictionary<TComponent, Integer>): Integer;
begin
  if (aOwnerOrder <> nil) and aOwnerOrder.TryGetValue(aControl, Result) then
  begin
    Exit;
  end;
  if aControl.Owner <> nil then
  begin
    Result := aControl.ComponentIndex;
  end else begin
    Result := MaxInt div 2 + aFallbackIndex;
  end;
end;

function CompareSortedChildEntry(const aLeft: TSortedChildEntry; const aRight: TSortedChildEntry): Integer;
begin
  if aLeft.SortKey < aRight.SortKey then
  begin
    Exit(-1);
  end;

  if aLeft.SortKey > aRight.SortKey then
  begin
    Exit(1);
  end;

  if aLeft.OriginalIndex < aRight.OriginalIndex then
  begin
    Exit(-1);
  end;

  if aLeft.OriginalIndex > aRight.OriginalIndex then
  begin
    Exit(1);
  end;

  Result := 0;
end;

function SortedChildren(aParent: TWinControl; aOwnerOrder: TDictionary<TComponent, Integer>): TArray<TControl>;
var
  i: Integer;
  lEntries: TArray<TSortedChildEntry>;
  lIsSorted: Boolean;
  lPreviousSortKey: Integer;
  lSortKey: Integer;
begin
  SetLength(Result, aParent.ControlCount);
  lIsSorted := True;
  lPreviousSortKey := Low(Integer);
  for i := 0 to Pred(aParent.ControlCount) do
  begin
    Result[i] := aParent.Controls[i];
    lSortKey := ControlSortKey(Result[i], i, aOwnerOrder);
    if (i > 0) and (lSortKey < lPreviousSortKey) then
    begin
      lIsSorted := False;
    end;

    lPreviousSortKey := lSortKey;
  end;

  if lIsSorted then
  begin
    TAccessibilityDiagnostics.RecordScannerSortedChildren(Length(Result), False);
    Exit;
  end;

  TAccessibilityDiagnostics.RecordScannerSortedChildren(Length(Result), True);
  SetLength(lEntries, Length(Result));
  for i := 0 to High(Result) do
  begin
    lEntries[i].Control := Result[i];
    lEntries[i].OriginalIndex := i;
    lEntries[i].SortKey := ControlSortKey(lEntries[i].Control, i, aOwnerOrder);
  end;

  TArray.Sort<TSortedChildEntry>(lEntries, TComparer<TSortedChildEntry>.Construct(CompareSortedChildEntry));

  for i := 0 to High(lEntries) do
  begin
    Result[i] := lEntries[i].Control;
  end;
end;

function TAccessibilityTextInfo.IsEmpty: Boolean;
begin
  Result := (Name = '') and (HelpText = '');
end;

class function TAccessibilityGridDescriptionDeclaration.Find(aGrid: TDrawGrid): TAccessibilityGridDescriptionDeclaration;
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
      if lComponent is TAccessibilityGridDescriptionDeclaration then
      begin
        Exit(lComponent as TAccessibilityGridDescriptionDeclaration);
      end;
    end;
  end;
end;

class function TAccessibilityGridDescriptionDeclaration.IsForDrawGrid(aControl: TControl): Boolean;
begin
  Result := (aControl is TDrawGrid) and not (aControl is TStringGrid) and (Find(aControl as TDrawGrid) <> nil);
end;

class function TAccessibilityControlInfo.Include(aControl: TControl; const aName: string; const aHelpText: string):
  TAccessibilityControlInfo;
begin
  Result := Default(TAccessibilityControlInfo);
  Result.Control := aControl;
  Result.Name := aName;
  Result.HelpText := aHelpText;
  Result.IncludeInTree := True;
end;

class function TAccessibilityControlInfo.Omit: TAccessibilityControlInfo;
begin
  Result := Default(TAccessibilityControlInfo);
end;

constructor TAccessibilityAdapterRegistry.Create;
begin
  inherited Create;
  fAdapters := TDictionary<TControlClass, IAccessibilityControlAdapter>.Create;
end;

class function TAccessibilityAdapterRegistry.Compose(
  const aRegistrars: array of TAccessibilityAdapterRegistrar): IAccessibilityAdapterRegistry;
var
  i: Integer;
begin
  Result := TAccessibilityAdapterRegistry.Create;
  for i := 0 to High(aRegistrars) do
  begin
    if not Assigned(aRegistrars[i]) then
    begin
      raise EArgumentException.Create('Adapter registrar must not be nil.');
    end;
    aRegistrars[i](Result);
  end;
end;

destructor TAccessibilityAdapterRegistry.Destroy;
begin
  fAdapters.Free;
  inherited Destroy;
end;

procedure TAccessibilityAdapterRegistry.RegisterAdapter(aControlClass: TControlClass;
  const aAdapter: IAccessibilityControlAdapter);
begin
  if aControlClass = nil then
  begin
    raise EArgumentException.Create('Control class must not be nil.');
  end;

  if aAdapter = nil then
  begin
    fAdapters.Remove(aControlClass);
  end else begin
    fAdapters.AddOrSetValue(aControlClass, aAdapter);
  end;
end;

function TAccessibilityAdapterRegistry.ResolveAdapter(aControl: TControl): IAccessibilityControlAdapter;
var
  lClass: TClass;
begin
  Result := nil;
  if aControl = nil then
  begin
    Exit;
  end;

  lClass := aControl.ClassType;
  while (lClass <> nil) and lClass.InheritsFrom(TControl) do
  begin
    if fAdapters.TryGetValue(TControlClass(lClass), Result) then
    begin
      Exit;
    end;

    lClass := lClass.ClassParent;
  end;
end;

type
  TMaskProperties = record
    PasswordChar: TRttiProperty;
    Password: TRttiProperty;
    IsPassword: TRttiProperty;
    PasswordMode: TRttiProperty;
    TextValue: TRttiProperty;
    HasMaskProperty: Boolean;
    SingleText: Boolean;
  end;

var
  gExposeMaskedText: Boolean;
  gMaskProperties: TDictionary<TClass, TMaskProperties>;
  gMaskRtti: TRttiContext;
  gStandardEditAtom: NativeUInt;
  gUser32Module: HMODULE;

function ReadMaskedTextOption: Boolean;
var
  lSetting: string;
begin
  lSetting := System.SysUtils.GetEnvironmentVariable('MAXLOGIC_A11Y_EXPOSE_MASKED_TEXT');
  Result := (lSetting = '1') or SameText(lSetting, 'true');
end;

function FindBooleanMaskProperty(aType: TRttiType; const aName: string): TRttiProperty;
begin
  Result := aType.GetProperty(aName);
  if (Result <> nil) and ((Result.PropertyType = nil) or (Result.PropertyType.Handle <> TypeInfo(Boolean))) then
  begin
    Result := nil;
  end;
end;

function FindTextProperty(aType: TRttiType): TRttiProperty;
const
  cNames: array[0..3] of string = ('Text', 'EditText', 'EditValue', 'Value');
var
  lName: string;
begin
  for lName in cNames do
  begin
    Result := aType.GetProperty(lName);
    if (Result <> nil) and Result.IsReadable and (Result.PropertyType <> nil) and
      (Result.PropertyType.TypeKind in [tkString, tkLString, tkWString, tkUString, tkVariant]) then
    begin
      Exit;
    end;
  end;
  Result := nil;
end;

function IsMultiItemControl(aControl: TControl): Boolean;
var
  lClass: TClass;
begin
  if (aControl is TCustomGrid) or (aControl is TCustomListBox) or
    (aControl is TCustomTreeView) or (aControl is TCustomListView) then
  begin
    Exit(True);
  end;

  // Keep vendor packages optional. Match the declaring unit and base class so
  // a text wrapper with an unrelated Items property can still be protected.
  lClass := aControl.ClassType;
  while lClass <> TControl do
  begin
    if MatchText(lClass.QualifiedClassName, [
      'AdvListBox.TAdvCustomListBox', 'AdvRatingGrid.TAdvCustomRatingGrid',
      'AdvSmoothImageListBox.TAdvSmoothImageListBox', 'AdvSmoothListBox.TAdvSmoothListBox',
      'AdvTreeViewBase.TAdvTreeViewBase', 'VCL.TMSFNCCustomGrid.TTMSFNCCustomGrid',
      'VCL.TMSFNCDataGridBase.TTMSFNCDataGridBase', 'VCL.TMSFNCListBox.TTMSFNCCustomListBox',
      'VCL.TMSFNCTreeViewBase.TTMSFNCTreeViewBase']) then
    begin
      Exit(True);
    end;
    lClass := lClass.ClassParent;
  end;
  Result := False;
end;

function MaskProperties(aControl: TControl): TMaskProperties;
var
  lClass: TClass;
  lType: TRttiType;
begin
  lClass := aControl.ClassType;
  if gMaskProperties.TryGetValue(lClass, Result) then
  begin
    Exit;
  end;

  Result := Default(TMaskProperties);
  lType := gMaskRtti.GetType(lClass);
  if lType <> nil then
  begin
    Result.TextValue := FindTextProperty(lType);
    Result.SingleText := (aControl is TCustomEdit) or ((Result.TextValue <> nil) and not IsMultiItemControl(aControl));
    if Result.SingleText and (lClass <> TEdit) and (lClass <> TMemo) then
    begin
      Result.PasswordChar := lType.GetProperty('PasswordChar');
      if (Result.PasswordChar <> nil) and ((Result.PasswordChar.PropertyType = nil) or
        not (Result.PasswordChar.PropertyType.TypeKind in [tkChar, tkWChar, tkString, tkLString, tkWString, tkUString])) then
      begin
        Result.PasswordChar := nil;
      end;
      Result.Password := FindBooleanMaskProperty(lType, 'Password');
      Result.IsPassword := FindBooleanMaskProperty(lType, 'IsPassword');
      Result.PasswordMode := FindBooleanMaskProperty(lType, 'PasswordMode');
      Result.HasMaskProperty := (Result.PasswordChar <> nil) or (Result.Password <> nil) or
        (Result.IsPassword <> nil) or (Result.PasswordMode <> nil);
    end;
  end;

  gMaskProperties.Add(lClass, Result);
end;

function PasswordCharIsSet(aControl: TControl; aProperty: TRttiProperty): Boolean;
var
  lValue: TValue;
  lText: string;
  i: Integer;
begin
  if aProperty = nil then
  begin
    Exit(False);
  end;
  lValue := aProperty.GetValue(aControl);
  if lValue.Kind in [tkChar, tkWChar] then
  begin
    Exit(lValue.AsOrdinal <> 0);
  end;
  lText := lValue.AsString;
  for i := 1 to Length(lText) do
  begin
    if lText[i] <> #0 then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

function PasswordFlagIsSet(aControl: TControl; aProperty: TRttiProperty): Boolean;
begin
  Result := (aProperty <> nil) and aProperty.GetValue(aControl).AsBoolean;
end;

function HasMaskedProperty(aControl: TControl; const aProperties: TMaskProperties): Boolean;
begin
  try
    Result := PasswordCharIsSet(aControl, aProperties.PasswordChar) or
      PasswordFlagIsSet(aControl, aProperties.Password) or PasswordFlagIsSet(aControl, aProperties.IsPassword) or
      PasswordFlagIsSet(aControl, aProperties.PasswordMode);
  except
    // A failing mask getter provides no basis for disclosing the control's text.
    Result := True;
  end;
end;

class function TAccessibilityScanner.AllocatedControlHandle(aControl: TControl): HWND;
begin
  Result := 0;
  if aControl is TWinControl then
  begin
    Result := TScannerWinControlAccess(aControl).WindowHandle;
  end;
end;

function IsNativeEdit(aHwnd: HWND): Boolean;
var
  lAtom: NativeUInt;
  lClassName: array[0..31] of Char;
  lLength: UINT;
begin
  lAtom := GetClassLongPtr(aHwnd, GCW_ATOM);
  if (lAtom <> 0) and (lAtom = gStandardEditAtom) and
    (GetClassLongPtr(aHwnd, GCL_HMODULE) = gUser32Module) then
  begin
    Exit(True);
  end;

  lLength := RealGetWindowClass(aHwnd, lClassName, Length(lClassName));
  if lLength = 4 then
  begin
    Result := CompareStringOrdinal(lClassName, 4, 'Edit', 4, Ord(True)) = CSTR_EQUAL;
    // The system Edit class stays registered with User32. Custom and rich
    // edit classes can be unloaded, so check their class names each time.
    if Result and (lAtom <> 0) and (GetClassLongPtr(aHwnd, GCL_HMODULE) = gUser32Module) then
    begin
      gStandardEditAtom := lAtom;
    end;
    Exit;
  end;
  case lLength of
    8: Result := CompareStringOrdinal(lClassName, 8, 'RichEdit', 8, Ord(True)) = CSTR_EQUAL;
    11: Result := MatchText(lClassName, ['RichEdit20A', 'RichEdit20W', 'RichEdit50W', 'RichEdit60W']);
  else
    Result := False;
  end;
end;

function WindowReportsPasswordChar(aHwnd: HWND): Boolean;
var
  lWindowProc: Pointer;
begin
  // Dispatch on the owning thread. The character can remain set with ES_PASSWORD clear.
  lWindowProc := Pointer(GetWindowLongPtr(aHwnd, GWLP_WNDPROC));
  Result := (lWindowProc = nil) or (CallWindowProc(lWindowProc, aHwnd, EM_GETPASSWORDCHAR, 0, 0) <> 0);
end;

function ControlWindowIsMasked(aHwnd: HWND; aControl: TControl): Boolean;
begin
  Result := (GetWindowThreadProcessId(aHwnd, nil) = GetCurrentThreadId) and
    ((((GetWindowLongPtr(aHwnd, GWL_STYLE) and ES_PASSWORD) <> 0) and
      ((aControl is TCustomEdit) or IsNativeEdit(aHwnd))) or WindowReportsPasswordChar(aHwnd));
end;

function CanInspectComposite(aControl: TControl; const aProperties: TMaskProperties): Boolean;
begin
  Result := (aProperties.TextValue <> nil) and (aControl is TWinControl) and not (aControl is TCustomGrid) and
    (aProperties.SingleText or not (csAcceptsControls in aControl.ControlStyle));
end;

function ReadMaskTextProperty(aControl: TControl; aProperty: TRttiProperty): string;
var
  lValue: TValue;
  lVariant: Variant;
begin
  Result := '';
  if aProperty = nil then
  begin
    Exit;
  end;
  lValue := aProperty.GetValue(aControl);
  if lValue.Kind <> tkVariant then
  begin
    Exit(lValue.AsString);
  end;
  lVariant := lValue.AsVariant;
  if VarIsStr(lVariant) then
  begin
    Result := VarToStr(lVariant);
  end;
end;

function HasMaskedCompositeChild(aParent: TWinControl; aHandle: HWND; aTextProperty: TRttiProperty): Boolean;
const
  cMaxCompositeChildren = 16;
  cMaxCompositeDepth = 2;
var
  lCount: Integer;
  lMasked: Boolean;
  lThreadId: DWORD;
  lFirstChild: HWND;
  lCompareText: Boolean;
  lParentText: string;
  lParentLength: Integer;

  function MaskedChildMatchesText(aChildHandle: HWND): Boolean;
  var
    lChildText: string;
  begin
    if GetWindowTextLength(aChildHandle) <> lParentLength then
    begin
      Exit(False);
    end;
    // Keep room to reject a longer value if the text changes between messages.
    SetLength(lChildText, lParentLength + 1);
    if GetWindowText(aChildHandle, PChar(lChildText), lParentLength + 2) <> lParentLength then
    begin
      Exit(False);
    end;
    SetLength(lChildText, lParentLength);
    Result := lChildText = lParentText;
  end;

  function InspectChildren(aParentControl: TWinControl; aChildHandle: HWND; aDepth: Integer): Boolean;
  var
    i, j: Integer;
    lChild: TControl;
    lChildWinControl: TWinControl;
    lKnownCount: Integer;
    lFirstGrandchild: HWND;
    lKnownHandles: array[0..cMaxCompositeChildren - 1] of HWND;
    lKnownHandle: HWND;
    lProperties: TMaskProperties;
  begin
    lKnownCount := 0;
    if aParentControl <> nil then
    begin
      Inc(lCount, aParentControl.ControlCount);
      if lCount > cMaxCompositeChildren then
      begin
        Exit(False);
      end;
      for i := 0 to Pred(aParentControl.ControlCount) do
      begin
        lChild := aParentControl.Controls[i];
        lChildWinControl := nil;
        lKnownHandle := 0;
        if lChild is TWinControl then
        begin
          lChildWinControl := lChild as TWinControl;
          lKnownHandle := TScannerWinControlAccess(lChildWinControl).WindowHandle;
          if lKnownHandle <> 0 then
          begin
            lKnownHandles[lKnownCount] := lKnownHandle;
            Inc(lKnownCount);
            if GetWindowThreadProcessId(lKnownHandle, nil) <> lThreadId then
            begin
              Continue;
            end;
          end;
        end;
        // After the first match, only the combined child count still matters.
        if not lMasked and (not lCompareText or
          ((lKnownHandle <> 0) and ((lChild is TCustomEdit) or IsNativeEdit(lKnownHandle)))) then
        begin
          lProperties := MaskProperties(lChild);
          lMasked := ((lProperties.HasMaskProperty and HasMaskedProperty(lChild, lProperties)) or
            ((lChild is TCustomEdit) and (TScannerEditAccess(lChild).PasswordChar <> #0)) or
            ((lKnownHandle <> 0) and (lProperties.SingleText or lCompareText) and
              ControlWindowIsMasked(lKnownHandle, lChild))) and
            (not lCompareText or MaskedChildMatchesText(lKnownHandle));
        end;
        if (aDepth < cMaxCompositeDepth) and (lChildWinControl <> nil) then
        begin
          lFirstGrandchild := 0;
          if lKnownHandle <> 0 then
          begin
            lFirstGrandchild := GetWindow(lKnownHandle, GW_CHILD);
          end;
          if ((lFirstGrandchild <> 0) or (lChildWinControl.ControlCount <> 0)) and
            not InspectChildren(lChildWinControl, lFirstGrandchild, Succ(aDepth)) then
          begin
            Exit(False);
          end;
        end;
      end;
    end;

    while aChildHandle <> 0 do
    begin
      j := 0;
      while (j < lKnownCount) and (aChildHandle <> lKnownHandles[j]) do
      begin
        Inc(j);
      end;
      if j = lKnownCount then
      begin
        Inc(lCount);
        if lCount > cMaxCompositeChildren then
        begin
          Exit(False);
        end;
        if GetWindowThreadProcessId(aChildHandle, nil) = lThreadId then
        begin
          if not lMasked then
          begin
            lMasked := IsNativeEdit(aChildHandle) and
              (((GetWindowLongPtr(aChildHandle, GWL_STYLE) and ES_PASSWORD) <> 0) or
              WindowReportsPasswordChar(aChildHandle)) and
              (not lCompareText or MaskedChildMatchesText(aChildHandle));
          end;
          if aDepth < cMaxCompositeDepth then
          begin
            lFirstGrandchild := GetWindow(aChildHandle, GW_CHILD);
            if (lFirstGrandchild <> 0) and not InspectChildren(nil, lFirstGrandchild, Succ(aDepth)) then
            begin
              Exit(False);
            end;
          end;
        end;
      end;
      aChildHandle := GetWindow(aChildHandle, GW_HWNDNEXT);
    end;
    Result := True;
  end;

begin
  lThreadId := GetCurrentThreadId;
  if GetWindowThreadProcessId(aHandle, nil) <> lThreadId then
  begin
    Exit(False);
  end;
  lFirstChild := GetWindow(aHandle, GW_CHILD);
  if lFirstChild = 0 then
  begin
    Exit(False);
  end;
  lCompareText := csAcceptsControls in aParent.ControlStyle;
  lParentLength := 0;
  if lCompareText then
  begin
    try
      lParentText := ReadMaskTextProperty(aParent, aTextProperty);
    except
      // A failing getter cannot establish a match.
      Exit(False);
    end;
    lParentLength := Length(lParentText);
    if lParentLength = 0 then
    begin
      Exit(False);
    end;
  end;

  lCount := 0;
  lMasked := False;
  Result := InspectChildren(aParent, lFirstChild, 1) and lMasked;
end;

class function TAccessibilityEditProtection.CanReadMaskedText(aAllowMasked: Boolean): Boolean;
begin
  Result := aAllowMasked or ProcessAllowsReadback;
end;

class function TAccessibilityEditProtection.BoundaryMessageIsProtected(aControl: TControl): Boolean;
begin
  try
    Result := InplaceEditorTextIsUnavailable(aControl) or
      (not ProcessAllowsReadback and IsMasked(aControl));
  except
    // A mask getter can itself raise. Keep the original message private when the mask is unknown.
    Result := True;
  end;
end;

class function TAccessibilityEditProtection.CanMask(aControl: TControl): Boolean;
var
  lProperties: TMaskProperties;
begin
  if aControl = nil then
  begin
    Exit(False);
  end;
  if aControl is TCustomEdit then
  begin
    Exit(True);
  end;
  lProperties := MaskProperties(aControl);
  Result := lProperties.HasMaskProperty or (lProperties.SingleText and (aControl is TWinControl)) or
    CanInspectComposite(aControl, lProperties);
end;

var
  gInplaceEditorTextPolicy: TAccessibilityInplaceEditorTextPolicy;
  gInplaceEditorLoadedText: TAccessibilityInplaceEditorLoadPolicy;

function InplaceEditorTextState(aControl: TControl; aCheckPassword: Boolean): TAccessibilityInplaceEditorTextState;
begin
  if Assigned(gInplaceEditorTextPolicy) and (aControl is TInplaceEdit) then
  begin
    Exit(gInplaceEditorTextPolicy(aControl as TInplaceEdit, aCheckPassword));
  end;
  Result := ietsOther;
end;

class procedure TAccessibilityEditProtection.RegisterInplaceEditorTextPolicy(
  aPolicy: TAccessibilityInplaceEditorTextPolicy);
begin
  gInplaceEditorTextPolicy := aPolicy;
end;

class procedure TAccessibilityEditProtection.RegisterInplaceEditorLoadedText(
  aPolicy: TAccessibilityInplaceEditorLoadPolicy);
begin
  gInplaceEditorLoadedText := aPolicy;
end;

class function TAccessibilityEditProtection.InplaceEditorLoadedText(
  aEditor: TInplaceEdit): TAccessibilityInplaceEditorTextState;
begin
  if Assigned(gInplaceEditorLoadedText) then
  begin
    Exit(gInplaceEditorLoadedText(aEditor));
  end;
  Result := ietsUnavailable;
end;

class function TAccessibilityEditProtection.InplaceEditorTextIsUnavailable(aControl: TControl): Boolean;
begin
  Result := InplaceEditorTextState(aControl, False) = ietsUnavailable;
end;

class function TAccessibilityEditProtection.IsMasked(aControl: TControl): Boolean;
begin
  Result := (InplaceEditorTextState(aControl, True) in [ietsUnavailable, ietsMasked]) or
    IsMaskedWithoutGridContext(aControl);
end;

class function TAccessibilityEditProtection.IsMaskedWithoutGridContext(aControl: TControl): Boolean;
var
  lHandle: HWND;
  lProperties: TMaskProperties;
begin
  if aControl = nil then
  begin
    Exit(False);
  end;
  if (aControl.ClassType = TButton) or (aControl.ClassType = TPageControl) then
  begin
    Exit(False);
  end;
  if (aControl.ClassType = TEdit) or (aControl.ClassType = TMemo) then
  begin
    lHandle := TAccessibilityScanner.AllocatedControlHandle(aControl);
    Exit((TScannerEditAccess(aControl).PasswordChar <> #0) or
      ((lHandle <> 0) and ControlWindowIsMasked(lHandle, aControl)));
  end;
  lProperties := MaskProperties(aControl);
  if (lProperties.HasMaskProperty and HasMaskedProperty(aControl, lProperties)) or
    ((aControl is TCustomEdit) and (TScannerEditAccess(aControl).PasswordChar <> #0)) then
  begin
    Exit(True);
  end;
  if not lProperties.SingleText and (lProperties.TextValue = nil) then
  begin
    Exit(False);
  end;
  lHandle := TAccessibilityScanner.AllocatedControlHandle(aControl);
  if lHandle = 0 then
  begin
    Exit(False);
  end;
  if (aControl is TCustomCombo) and CanInspectComposite(aControl, lProperties) then
  begin
    // Most masked combos carry the password state on their native edit.
    Exit(HasMaskedCompositeChild(aControl as TWinControl, lHandle, lProperties.TextValue) or
      (lProperties.SingleText and ControlWindowIsMasked(lHandle, aControl)));
  end;
  if lProperties.SingleText and ControlWindowIsMasked(lHandle, aControl) then
  begin
    Exit(True);
  end;
  Result := CanInspectComposite(aControl, lProperties) and HasMaskedCompositeChild(aControl as TWinControl, lHandle, lProperties.TextValue);
end;

class function TAccessibilityEditProtection.MustCheckStoredName(aControl: TControl): Boolean;
begin
  Result := not gExposeMaskedText and CanMask(aControl);
end;

class function TAccessibilityEditProtection.ReadEditText(aControl: TControl): string;
var
  lBuffer: array[0..63] of Char;
  lLength: Integer;
begin
  // Stock edits can return short text without a separate WM_GETTEXTLENGTH call.
  if (aControl.ClassType = TEdit) and (TAccessibilityScanner.AllocatedControlHandle(aControl) <> 0) then
  begin
    FillChar(lBuffer, SizeOf(lBuffer), 0);
    lLength := aControl.GetTextBuf(lBuffer, Length(lBuffer));
    if (lLength >= 0) and (lLength < High(lBuffer) - 1) then
    begin
      SetString(Result, PChar(@lBuffer[0]), lLength);
      Exit;
    end;
  end;
  Result := TScannerControlAccess(aControl).Text;
end;

class function TAccessibilityEditProtection.ReadMaskedEditText(aControl: TControl): string;
begin
  if (aControl = nil) or InplaceEditorTextIsUnavailable(aControl) then
  begin
    Exit('');
  end;
  if (aControl is TCustomEdit) or (aControl is TCustomComboBox) then
  begin
    Exit(ReadEditText(aControl));
  end;
  Result := ReadMaskTextProperty(aControl, MaskProperties(aControl).TextValue);
end;

class function TAccessibilityEditProtection.ReadMaskAndName(aControl: TControl;
  const aNode: IAccessibilityScanNode; out aName: string): Boolean;
var
  lScannedName: IScannedNameForMask;
begin
  Result := IsMasked(aControl);
  aName := '';
  if (aNode <> nil) and (aControl <> nil) then
  begin
    // The bridge can use the same live check for the value and the stored stock edit name.
    if (aControl.ClassType = TEdit) and (aNode.Control = aControl) and Supports(aNode, IScannedNameForMask,
      lScannedName) then
    begin
      aName := lScannedName.NameForMask(Result);
    end else begin
      aName := aNode.Name;
    end;
  end;
end;

class function TAccessibilityEditProtection.ProcessAllowsReadback: Boolean;
begin
  Result := gExposeMaskedText;
end;

function RemoveHintTextAlias(aControl: TControl; const aHint: string): string;
var
  lValue: string;
begin
  if aHint = '' then
  begin
    Exit('');
  end;

  // Application instructions still belong in HelpText. A hint echoing the edit does not.
  try
    lValue := TAccessibilityText.Clean(TAccessibilityEditProtection.ReadMaskedEditText(aControl));
  except
    // If the control cannot supply its protected value, the candidate text cannot be proven safe.
    Exit('');
  end;
  if (lValue <> '') and (Pos(lValue, aHint) > 0) then
  begin
    Exit('');
  end;
  Result := aHint;
end;

class function TAccessibilityEditProtection.ProtectText(aControl: TControl; const aText: string;
  aRedact, aAllowSafeText: Boolean): string;
begin
  if (aText = '') or InplaceEditorTextIsUnavailable(aControl) then
  begin
    Exit('');
  end;
  if not aRedact then
  begin
    Exit(aText);
  end;
  Result := '';
  if aAllowSafeText then
  begin
    Result := RemoveHintTextAlias(aControl, aText);
  end;
end;

class function TAccessibilityEditProtection.SafeHint(aControl: TControl; const aHint: string): string;
begin
  Result := ProtectText(aControl, aHint, (aHint <> '') and not gExposeMaskedText and IsMasked(aControl), True);
end;

constructor TScanEditNameNotifications.Create(aOwner: TComponent);
begin
  inherited Create(aOwner);
  fControls := THashSet<Pointer>.Create;
end;

destructor TScanEditNameNotifications.Destroy;
begin
  inherited Destroy;
  fControls.Free;
end;

procedure TScanEditNameNotifications.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent is TControl) then
  begin
    fControls.Remove(Pointer(aComponent));
  end;
end;

function TScanEditNameNotifications.HasCapacity: Boolean;
const
  cMaxWatchedControls = 32;
begin
  // VCL scans a component's notification list when it adds or removes an entry.
  Result := fControls.Count < cMaxWatchedControls;
end;

procedure TScanEditNameNotifications.Watch(aControl: TControl);
begin
  if not (csDestroying in aControl.ComponentState) and fControls.Add(Pointer(aControl)) then
  begin
    aControl.FreeNotification(Self);
  end;
end;

function TScanEditNameNotifications.IsLive(aControl: TControl): Boolean;
begin
  Result := fControls.Contains(Pointer(aControl)) and not (csDestroying in aControl.ComponentState);
end;

function TScanEditNameNotifications.MayExposeName(aControl: TControl): Boolean;
begin
  Result := IsLive(aControl) and not TAccessibilityEditProtection.IsMasked(aControl);
end;

function TScanEditNameNotifications.SafeHelpText(aControl: TControl; const aHelpText: string): string;
begin
  Result := '';
  if fControls.Contains(Pointer(aControl)) and not (csDestroying in aControl.ComponentState) then
  begin
    Result := TAccessibilityEditProtection.SafeHint(aControl, aHelpText);
  end;
end;

constructor TScanEditNames.Create;
begin
  inherited Create;
  fNotifications := TScanEditNameNotifications.Create(nil);
end;

destructor TScanEditNames.Destroy;
begin
  fNotifications.Free;
  inherited Destroy;
end;

function TScanEditNames.HasCapacity: Boolean;
begin
  Result := fNotifications.HasCapacity;
end;

function TScanEditNames.IsLive(aControl: TControl): Boolean;
begin
  Result := fNotifications.IsLive(aControl);
end;

procedure TScanEditNames.Watch(aControl: TControl);
begin
  fNotifications.Watch(aControl);
end;

function TScanEditNames.MayExposeName(aControl: TControl): Boolean;
begin
  Result := fNotifications.MayExposeName(aControl);
end;

function TScanEditNames.SafeHelpText(aControl: TControl; const aHelpText: string): string;
begin
  Result := fNotifications.SafeHelpText(aControl, aHelpText);
end;

function ExtractText(aControl: TControl; aCache: TRttiPropertyCache; aMasked: Boolean; out aEditTextName: Boolean):
  TAccessibilityTextInfo;
var
  lAction: TObject;
  lActionHintName: string;
  lCaption: string;
  lHelpText: string;
  lHint: string;
  lIconOnly: Boolean;
  lLabelText: string;
  lRedactEdit: Boolean;
  lText: string;
  lTextHint: string;
begin
  Result := Default(TAccessibilityTextInfo);
  aEditTextName := False;
  if (aControl = nil) or TAccessibilityEditProtection.InplaceEditorTextIsUnavailable(aControl) then
  begin
    Exit;
  end;

  lRedactEdit := not gExposeMaskedText and aMasked;
  // Stock TEdit has no AccessibleName, Caption or EditLabel. With no other naming inputs,
  // use the same text/name fallbacks without performing three RTTI lookups on every edit.
  if (aControl.ClassType = TEdit) and (aControl.Hint = '') and (TEdit(aControl).TextHint = '') and
    (TScannerControlAccess(aControl).Action = nil) then
  begin
    if not lRedactEdit then
    begin
      lText := TAccessibilityText.Clean(TAccessibilityEditProtection.ReadEditText(aControl));
      if lText <> '' then
      begin
        if not TAccessibilityText.IsIconFontOnly(lText) then
        begin
          Result.Name := lText;
          aEditTextName := not gExposeMaskedText;
        end;
        Exit;
      end;
    end;
    Result.Name := TAccessibilityText.Clean(aControl.Name);
    Exit;
  end;

  Result.Name := ReadStringProperty(aControl, 'AccessibleName', aCache);
  lHint := ReadStringProperty(aControl, 'Hint', aCache);
  lTextHint := ReadStringProperty(aControl, 'TextHint', aCache);
  if lRedactEdit then
  begin
    Result.Name := TAccessibilityEditProtection.ProtectText(aControl, Result.Name, True, True);
    lHint := TAccessibilityEditProtection.ProtectText(aControl, lHint, True, True);
    lTextHint := TAccessibilityEditProtection.ProtectText(aControl, lTextHint, True, True);
  end;
  TAccessibilityText.SplitHint(lHint, lActionHintName, Result.HelpText);
  if lTextHint <> '' then
  begin
    if Result.HelpText = '' then
    begin
      Result.HelpText := lTextHint;
    end else if not SameText(Result.HelpText, lTextHint) then
    begin
      Result.HelpText := lTextHint + '. ' + Result.HelpText;
    end;
  end;

  if Result.Name <> '' then
  begin
    Exit;
  end;

  lAction := ReadObjectProperty(aControl, 'Action', aCache);
  if lAction is TContainedAction then
  begin
    Result.Name := TAccessibilityText.Clean(TContainedAction(lAction).Caption);
    lHint := TContainedAction(lAction).Hint;
    if lRedactEdit then
    begin
      Result.Name := TAccessibilityEditProtection.ProtectText(aControl, Result.Name, True, True);
      lHint := TAccessibilityEditProtection.ProtectText(aControl, TAccessibilityText.Clean(lHint), True, True);
    end;
    TAccessibilityText.SplitHint(lHint, lActionHintName, lHelpText);
    if lHelpText <> '' then
    begin
      Result.HelpText := lHelpText;
    end;

    if Result.Name = '' then
    begin
      Result.Name := lActionHintName;
    end;

    if Result.Name <> '' then
    begin
      Exit;
    end;
  end;

  lIconOnly := False;
  lCaption := '';
  if not lRedactEdit then
  begin
    lCaption := ReadStringProperty(aControl, 'Caption', aCache);
  end;
  if lCaption <> '' then
  begin
    lIconOnly := TAccessibilityText.IsIconFontOnly(lCaption);
    if not lIconOnly then
    begin
      Result.Name := lCaption;
      aEditTextName := TAccessibilityEditProtection.MustCheckStoredName(aControl);
      Exit;
    end;
  end;

  lLabelText := ReadNestedStringProperty(aControl, 'EditLabel', 'Caption', aCache);
  if lLabelText <> '' then
  begin
    lIconOnly := lIconOnly or TAccessibilityText.IsIconFontOnly(lLabelText);
    if not TAccessibilityText.IsIconFontOnly(lLabelText) then
    begin
      Result.Name := lLabelText;
      Exit;
    end;
  end;

  if not lRedactEdit then
  begin
    lText := ReadStringProperty(aControl, 'Text', aCache);
    if lText <> '' then
    begin
      lIconOnly := lIconOnly or TAccessibilityText.IsIconFontOnly(lText);
      if not TAccessibilityText.IsIconFontOnly(lText) then
      begin
        Result.Name := lText;
        aEditTextName := TAccessibilityEditProtection.MustCheckStoredName(aControl);
        Exit;
      end;
    end;
  end;

  if lActionHintName <> '' then
  begin
    Result.Name := lActionHintName;
    Exit;
  end;

  if lIconOnly then
  begin
    Result.HelpText := '';
    Exit;
  end;

  Result.Name := TAccessibilityText.Clean(aControl.Name);
end;

class function TAccessibilityTextExtractor.Extract(aControl: TControl): TAccessibilityTextInfo;
var
  lEditTextName: Boolean;
begin
  Result := ExtractText(aControl, nil, not gExposeMaskedText and TAccessibilityEditProtection.IsMasked(aControl),
    lEditTextName);
end;

constructor TAccessibilityScanNode.Create(aControl: TControl; const aName: string; const aHelpText: string;
  aAssociatedLabelControl: TControl; const aEditNames: IScanEditNames; aWatchName: Boolean);
begin
  inherited Create;
  fAssociatedLabelControl := aAssociatedLabelControl;
  fControl := aControl;
  fName := aName;
  fHelpText := aHelpText;
  fEditNames := aEditNames;
  fWatchName := aWatchName;
  if fEditNames <> nil then
  begin
    fEditNames.Watch(aControl);
  end;
end;

function TAccessibilityScanNode.AssociatedLabelControl: TControl;
begin
  Result := fAssociatedLabelControl;
end;

destructor TAccessibilityScanNode.Destroy;
begin
  fChildren.Free;
  inherited Destroy;
end;

procedure TAccessibilityScanNode.AddChild(const aChild: IAccessibilityScanNode);
begin
  if fChildren = nil then
  begin
    fChildren := TList<IAccessibilityScanNode>.Create;
  end;
  fChildren.Add(aChild);
end;

function TAccessibilityScanNode.Child(aIndex: Integer): IAccessibilityScanNode;
begin
  if fChildren = nil then
  begin
    ErrorArgumentOutOfRange(aIndex, -1, Self);
  end;
  Result := fChildren[aIndex];
end;

function TAccessibilityScanNode.ChildCount: Integer;
begin
  if fChildren = nil then
  begin
    Exit(0);
  end;
  Result := fChildren.Count;
end;

function TAccessibilityScanNode.Control: TControl;
begin
  Result := fControl;
end;

function TAccessibilityScanNode.HelpText: string;
begin
  if (fHelpText <> '') and (fEditNames <> nil) then
  begin
    Exit(fEditNames.SafeHelpText(fControl, fHelpText));
  end;
  Result := fHelpText;
end;

function TAccessibilityScanNode.Name: string;
begin
  if fWatchName and not fEditNames.MayExposeName(fControl) then
  begin
    Exit('');
  end;

  Result := fName;
end;

function TAccessibilityScanNode.NameForMask(aMasked: Boolean): string;
begin
  if fWatchName and (aMasked or not fEditNames.IsLive(fControl)) then
  begin
    Exit('');
  end;
  Result := fName;
end;

constructor TAccessibilityScanTree.Create(const aRoot: IAccessibilityScanNode; aRevision: Integer;
  const aNativeLabels: TArray<TAccessibilityNativeLabelAssociation>);
begin
  inherited Create;
  fNativeLabels := aNativeLabels;
  fNodesByControl := TDictionary<Pointer, IAccessibilityScanNode>.Create;
  fRoot := aRoot;
  fRevision := aRevision;
  IndexNode(fRoot);
  BuildFlattenedNodes;
end;

destructor TAccessibilityScanTree.Destroy;
begin
  fNodesByControl.Free;
  inherited Destroy;
end;

procedure TAccessibilityScanTree.AddFlattenedChildren(const aNode: IAccessibilityScanNode;
  var aNodes: TArray<IAccessibilityScanNode>; var aIndex: Integer);
var
  i: Integer;
  lChild: IAccessibilityScanNode;
begin
  for i := 0 to Pred(aNode.ChildCount) do
  begin
    lChild := aNode.Child(i);
    aNodes[aIndex] := lChild;
    Inc(aIndex);
    AddFlattenedChildren(lChild, aNodes, aIndex);
  end;
end;

procedure TAccessibilityScanTree.BuildFlattenedNodes;
var
  lIndex: Integer;
begin
  fFlattenedNodes := nil;
  if fNodeCount <= 1 then
  begin
    TAccessibilityDiagnostics.RecordScannerFlattenedNodesBuild(0);
    Exit;
  end;

  SetLength(fFlattenedNodes, fNodeCount - 1);
  TAccessibilityDiagnostics.RecordScannerFlattenedNodesBuild(Length(fFlattenedNodes));
  lIndex := 0;
  AddFlattenedChildren(fRoot, fFlattenedNodes, lIndex);
end;

function TAccessibilityScanTree.FindNode(aControl: TControl): IAccessibilityScanNode;
begin
  if aControl = nil then
  begin
    Exit(nil);
  end;

  if not fNodesByControl.TryGetValue(Pointer(aControl), Result) then
  begin
    Result := nil;
  end;
end;

procedure TAccessibilityScanTree.IndexNode(const aNode: IAccessibilityScanNode);
var
  i: Integer;
begin
  if aNode = nil then
  begin
    Exit;
  end;

  Inc(fNodeCount);
  if (aNode.Control <> nil) and not fNodesByControl.ContainsKey(Pointer(aNode.Control)) then
  begin
    fNodesByControl.Add(Pointer(aNode.Control), aNode);
  end;

  for i := 0 to Pred(aNode.ChildCount) do
  begin
    IndexNode(aNode.Child(i));
  end;
end;

function TAccessibilityScanTree.FlattenedNodes: TArray<IAccessibilityScanNode>;
begin
  TAccessibilityDiagnostics.RecordScannerFlattenedNodesSnapshot(Length(fFlattenedNodes));
  Result := Copy(fFlattenedNodes);
end;

function TAccessibilityScanTree.NativeLabels: TArray<TAccessibilityNativeLabelAssociation>;
begin
  Result := Copy(fNativeLabels);
end;

function TAccessibilityScanTree.Revision: Integer;
begin
  Result := fRevision;
end;

function TAccessibilityScanTree.Root: IAccessibilityScanNode;
begin
  Result := fRoot;
end;

constructor TAccessibilityControlHook.Create(aObservedScan: TAccessibilityObservedFormScan; aControl: TWinControl);
begin
  inherited Create(nil);
  fObservedScan := aObservedScan;
  fControl := aControl;
  fOriginalWindowProc := aControl.WindowProc;
  fControl.FreeNotification(Self);
  aControl.WindowProc := WindowProc;
end;

destructor TAccessibilityControlHook.Destroy;
begin
  if fRetained then
  begin
    gRetainedHooks.Remove(Self); //PALOFF WARN44 retention list does not own hooks
  end;
  Detach;

  inherited Destroy;
end;

procedure TAccessibilityControlHook.Detach;
begin
  if fControl <> nil then
  begin
    if SameWndMethod(fControl.WindowProc, WindowProc) then
    begin
      fControl.WindowProc := fOriginalWindowProc;
    end;

    fControl.RemoveFreeNotification(Self);
    fControl := nil;
  end;
end;

procedure TAccessibilityControlHook.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fControl) then
  begin
    if fObservedScan <> nil then
    begin
      fObservedScan.RemoveControlHook(fControl, Self);
      fObservedScan := nil;
    end;
    fPassive := True;

    if SameWndMethod(fControl.WindowProc, WindowProc) then
    begin
      fControl.WindowProc := fOriginalWindowProc;
    end;

    fControl := nil;
    ReleaseIfUnchained;
  end;
end;

function TAccessibilityControlHook.Passivate: Boolean;
begin
  fObservedScan := nil;
  fPassive := True;
  if fControl = nil then
  begin
    Exit(fDispatchDepth > 0);
  end;

  if SameWndMethod(fControl.WindowProc, WindowProc) then
  begin
    Detach;
    Exit(fDispatchDepth > 0);
  end;

  if gRetainedHooks = nil then
  begin
    gRetainedHooks := TList<TAccessibilityControlHook>.Create;
  end;
  gRetainedHooks.Add(Self);
  fRetained := True;
  Result := True;
end;

procedure TAccessibilityControlHook.ReleaseIfUnchained;
begin
  if (fDispatchDepth = 0) and fPassive and
    ((fControl = nil) or SameWndMethod(fControl.WindowProc, WindowProc)) then
  begin
    Free; //FI:W515 - Safe when the retired scanner hook is idle and detached or ready to restore its predecessor.
  end;
end;

class procedure TAccessibilityControlHook.ReleaseRetainedHooks;
var
  lHook: TAccessibilityControlHook;
begin
  if gRetainedHooks = nil then
  begin
    Exit;
  end;

  while gRetainedHooks.Count > 0 do
  begin
    lHook := gRetainedHooks[Pred(gRetainedHooks.Count)];
    gRetainedHooks.Delete(Pred(gRetainedHooks.Count));
    lHook.fRetained := False;
    // VCL destroys live controls after this unit finalizes. Covered hooks
    // stay callable until the control is destroyed or the chain unwinds.
    lHook.ReleaseIfUnchained;
  end;
end;

procedure TAccessibilityControlHook.WindowProc(var aMessage: TMessage);
begin
  Inc(fDispatchDepth);
  try
    // The predecessor can destroy the control on any message, including native input.
    fOriginalWindowProc(aMessage);
    if (not fPassive) and (fObservedScan <> nil) and
      (((aMessage.Msg = CM_CONTROLCHANGE) and (aMessage.LParam <> 0)) or
      ((aMessage.Msg = CM_CONTROLLISTCHANGE) and (aMessage.LParam = 0))) then
    begin
      fObservedScan.ControlChanged;
    end;
  finally
    Dec(fDispatchDepth);
    if fPassive then
    begin
      ReleaseIfUnchained;
    end;
  end;
end;

constructor TAccessibilityObservedFormScan.Create(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry;
  aNativeLabelNames: Boolean);
begin
  inherited Create;
  if aForm = nil then
  begin
    raise EArgumentException.Create('Form must not be nil.');
  end;

  fForm := aForm;
  fNativeLabelNames := aNativeLabelNames;
  fRegistry := aRegistry;
  fHooks := TDictionary<Pointer, TAccessibilityControlHook>.Create;
  Refresh;
end;

destructor TAccessibilityObservedFormScan.Destroy;
var
  lControlAddress: Pointer;
  lHook: TAccessibilityControlHook;
begin
  if fHooks <> nil then
  begin
    // Releasing one hook can destroy another tracked control. Compare snapshot addresses without dereferencing them.
    for lControlAddress in fHooks.Keys.ToArray do
    begin
      if not fHooks.TryGetValue(lControlAddress, lHook) then
      begin
        Continue;
      end;

      fHooks.Remove(lControlAddress);
      if not lHook.Passivate then
      begin
        lHook.Free;
      end;
    end;
    fHooks.Free;
  end;

  inherited Destroy;
end;

function TAccessibilityObservedFormScan.CollectionGeometryChanged: Boolean;
var
  lBounds: TRect;
  lControl: TControl;
begin
  for var i := 0 to High(fCollectionGeometry) do
  begin
    lControl := fCollectionGeometry[i].Control;
    lBounds := lControl.BoundsRect;
    if System.Types.EqualRect(fCollectionGeometry[i].Bounds, lBounds) then
    begin
      Continue;
    end;
    if fCollectionGeometry[i].HasAdjacentLabel or HasAdjacentCollectionLabel(lControl, fCollectionGeometry[i].Labels) then
    begin
      Exit(True);
    end;
    // The control moved between two positions outside label range. Remember its new bounds without rescanning.
    fCollectionGeometry[i].Bounds := lBounds;
  end;
  Result := False;
end;

procedure TAccessibilityObservedFormScan.ControlChanged;
begin
  fRefreshPending := True;
end;

procedure TAccessibilityObservedFormScan.EnsureFresh;
begin
  if not fRefreshPending then
  begin
    fRefreshPending := not CurrentLabelRelationshipStateMatches(fLabelRelationshipState) or
      CollectionGeometryChanged;
  end;
  if fRefreshPending then
  begin
    Refresh;
  end;
end;

procedure TAccessibilityObservedFormScan.HookWinControls(aControl: TWinControl);
var
  i: Integer;
  lChildren: TArray<TControl>;
begin
  if csDestroying in aControl.ComponentState then
  begin
    Exit;
  end;

  if not fHooks.ContainsKey(Pointer(aControl)) then
  begin
    fHooks.Add(Pointer(aControl), TAccessibilityControlHook.Create(Self, aControl));
  end;

  lChildren := SortedChildren(aControl);
  for i := 0 to High(lChildren) do
  begin
    if lChildren[i] is TWinControl then
    begin
      HookWinControls(TWinControl(lChildren[i]));
    end;
  end;
end;

function ScanFormTree(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry;
  aNativeLinkedInputs: THashSet<TControl>; aCollectionGeometry: TList<TScannerCollectionGeometry>;
  aRevision: Integer): IAccessibilityScanTree; forward;

procedure TAccessibilityObservedFormScan.Rebuild;
var
  i: Integer;
  lCollectionGeometry: TList<TScannerCollectionGeometry>;
  lNativeLinkedInputs: THashSet<TControl>;
begin
  Inc(fRevision);
  fLabelRelationshipState := CaptureLabelRelationshipState(fForm);
  if not fNativeLabelNames then
  begin
    fTree := ScanFormTree(fForm, fRegistry, nil, nil, fRevision);
    Exit;
  end;

  lCollectionGeometry := nil;
  lNativeLinkedInputs := THashSet<TControl>.Create(TEqualityComparer<TControl>.Default);
  try
    lCollectionGeometry := TList<TScannerCollectionGeometry>.Create;
    for i := 0 to High(fLabelRelationshipState) do
    begin
      if (fLabelRelationshipState[i].FocusControl <> nil) and
        (fLabelRelationshipState[i].Control is TCustomLabel) then
      begin
        lNativeLinkedInputs.Add(fLabelRelationshipState[i].FocusControl); //PALOFF WARN44 duplicate links are valid
      end;
    end;
    fTree := ScanFormTree(fForm, fRegistry, lNativeLinkedInputs, lCollectionGeometry, fRevision);
    fCollectionGeometry := lCollectionGeometry.ToArray;
  finally
    lCollectionGeometry.Free;
    lNativeLinkedInputs.Free;
  end;
end;

procedure TAccessibilityObservedFormScan.Refresh;
begin
  fRefreshPending := False;
  HookWinControls(fForm);
  Rebuild;
end;

procedure TAccessibilityObservedFormScan.RemoveControlHook(aControl: TWinControl;
  aHook: TAccessibilityControlHook);
var
  lHook: TAccessibilityControlHook;
begin
  if fHooks.TryGetValue(Pointer(aControl), lHook) and (lHook = aHook) then
  begin
    fHooks.Remove(Pointer(aControl));
    ControlChanged;
  end;
end;

function TAccessibilityObservedFormScan.Revision: Integer;
begin
  EnsureFresh;
  Result := fRevision;
end;

function TAccessibilityObservedFormScan.Tree: IAccessibilityScanTree;
begin
  EnsureFresh;
  Result := fTree;
end;

function CreateControlInfo(aControl: TControl; const aRegistry: IAccessibilityAdapterRegistry;
  const aLabels: TArray<TScannerLabelCandidate>;
  aFocusLabels: TDictionary<TControl, TScannerLabelCandidate>; aCache: TRttiPropertyCache;
  aMasked, aTextInput: Boolean; out aAssociatedLabelControl: TControl; out aEditTextName: Boolean): TAccessibilityControlInfo;
var
  lAdapter: IAccessibilityControlAdapter;
  lAssociatedLabel: TScannerLabelCandidate;
  lText: TAccessibilityTextInfo;
begin
  aAssociatedLabelControl := nil;
  lText := ExtractText(aControl, aCache, aMasked, aEditTextName);
  if aTextInput and (FindAssociatedLabel(aControl, aLabels, aFocusLabels, lAssociatedLabel) = slrResolved) then
  begin
    lText.Name := lAssociatedLabel.Text;
    aAssociatedLabelControl := lAssociatedLabel.Control;
    aEditTextName := False;
  end;

  lAdapter := nil;
  if aRegistry <> nil then
  begin
    lAdapter := aRegistry.ResolveAdapter(aControl);
  end;

  if lAdapter <> nil then
  begin
    Result := lAdapter.CreateInfo(aControl, lText);
    aEditTextName := aEditTextName and (Result.Name = lText.Name);
    if not Result.IncludeInTree then
    begin
      aAssociatedLabelControl := nil;
    end;
    Exit;
  end;

  if TAccessibilityGridDescriptionDeclaration.IsForDrawGrid(aControl) then
  begin
    Exit(TAccessibilityControlInfo.Include(aControl, lText.Name, lText.HelpText));
  end;

  if (aControl is TWinControl) and TWinControl(aControl).TabStop and not aTextInput then
  begin
    Exit(TAccessibilityControlInfo.Omit);
  end;

  if lText.IsEmpty and not aMasked then
  begin
    Result := TAccessibilityControlInfo.Omit;
    aAssociatedLabelControl := nil;
  end else begin
    Result := TAccessibilityControlInfo.Include(aControl, lText.Name, lText.HelpText);
  end;
end;

procedure CollectNativeLabel(aControl: TWinControl; aAssociatedLabel: TControl; const aLabels: TArray<TScannerLabelCandidate>;
  aFocusLabels: TDictionary<TControl, TScannerLabelCandidate>; aNativeLinkedInputs: THashSet<TControl>;
  aNativeLabels: TList<TAccessibilityNativeLabelAssociation>; aIsCollection: Boolean);
var
  lAssociation: TAccessibilityNativeLabelAssociation;
  lCandidate: TScannerLabelCandidate;
  lLabel: TControl;
begin
  if aIsCollection or (aControl is TCustomEdit) then
  begin
    if FindAssociatedLabel(aControl, aLabels, aFocusLabels, lCandidate, aNativeLinkedInputs) <> slrResolved then
    begin
      Exit;
    end;
    lLabel := lCandidate.Control;
  end else if aControl is TCustomComboBox then
  begin
    lLabel := aAssociatedLabel;
  end else begin
    Exit;
  end;

  if not (lLabel is TCustomLabel) or
    ((aControl is TCustomComboBox) and (TScannerLabelAccess(lLabel).FocusControl <> aControl)) then
  begin
    Exit;
  end;
  lAssociation.Control := aControl;
  lAssociation.IsCollection := aIsCollection;
  lAssociation.LabelControl := lLabel;
  aNativeLabels.Add(lAssociation); //PALOFF WARN44 index is unused
end;

function AdjacentCollectionLabels(const aLabels: TArray<TScannerLabelCandidate>): TArray<TScannerLabelCandidate>;
var
  lCount: Integer;
begin
  SetLength(Result, Length(aLabels));
  lCount := 0;
  for var lLabel in aLabels do
  begin
    if (lLabel.FocusControl = nil) and (lLabel.Control is TCustomLabel) then
    begin
      Result[lCount] := lLabel;
      Inc(lCount);
    end;
  end;
  SetLength(Result, lCount);
end;

procedure ScanControlChildren(aParent: TWinControl; const aParentNode: TAccessibilityScanNode;
  const aRegistry: IAccessibilityAdapterRegistry; aCache: TRttiPropertyCache;
  aNativeLinkedInputs: THashSet<TControl>; aNativeLabels: TList<TAccessibilityNativeLabelAssociation>;
  aCollectionGeometry: TList<TScannerCollectionGeometry>; aOwnerOrder: TDictionary<TComponent, Integer>;
  var aEditNames: IScanEditNames);
var
  i: Integer;
  lAdjacentLabels: TArray<TScannerLabelCandidate>;
  lAssociatedLabelControl: TControl;
  lChild: TControl;
  lChildren: TArray<TControl>;
  lEditNames: IScanEditNames;
  lEditTextName: Boolean;
  lFocusLabels: TDictionary<TControl, TScannerLabelCandidate>;
  lGeometry: TScannerCollectionGeometry;
  lInfo: TAccessibilityControlInfo;
  lIsCollection: Boolean;
  lLabels: TArray<TScannerLabelCandidate>;
  lLabelsPrepared: Boolean;
  lMasked: Boolean;
  lNextParent: TAccessibilityScanNode;
  lTextInput: Boolean;
  lWinControl: TWinControl;
begin
  // Uncreated grids can own dormant in-place editors whose getters request the grid window.
  if (aParent is TCustomGrid) and not aParent.HandleAllocated then
  begin
    Exit;
  end;
  lChildren := SortedChildren(aParent, aOwnerOrder);
  lFocusLabels := nil;
  lLabelsPrepared := False;
  try
    for i := 0 to High(lChildren) do
    begin
      lChild := lChildren[i];
      lMasked := TAccessibilityEditProtection.IsMasked(lChild);
      lTextInput := IsTextInputControl(lChild) or lMasked;
      if not lLabelsPrepared and (lTextInput or ((aNativeLabels <> nil) and IsNativeCollectionLabelTarget(lChild))) then
      begin
        lLabels := BuildLabelCandidates(lChildren, lFocusLabels, aCache);
        if aCollectionGeometry <> nil then
        begin
          lAdjacentLabels := AdjacentCollectionLabels(lLabels);
        end;
        lLabelsPrepared := True;
      end;
      lInfo := CreateControlInfo(lChild, aRegistry, lLabels, lFocusLabels, aCache, lMasked, lTextInput,
        lAssociatedLabelControl, lEditTextName);
      lNextParent := aParentNode;
      if lInfo.IncludeInTree then
      begin
        lEditNames := nil;
        if lEditTextName or ((lInfo.HelpText <> '') and TAccessibilityEditProtection.MustCheckStoredName(lInfo.Control)) then
        begin
          if (aEditNames = nil) or not aEditNames.HasCapacity then
          begin
            aEditNames := TScanEditNames.Create;
          end;
          lEditNames := aEditNames;
        end;
        lNextParent := TAccessibilityScanNode.Create(lInfo.Control, lInfo.Name, lInfo.HelpText,
          lAssociatedLabelControl, lEditNames, lEditTextName);
        aParentNode.AddChild(lNextParent); //PALOFF WARN53 graph owns concrete nodes behind interfaces
      end;

      if lChild is TWinControl then
      begin
        lWinControl := lChild as TWinControl;
        if aNativeLabels <> nil then
        begin
          // An unnamed input can be absent from the framework tree and still have a native HWND.
          lIsCollection := IsNativeCollectionLabelTarget(lWinControl);
          CollectNativeLabel(lWinControl, lAssociatedLabelControl, lLabels, lFocusLabels, aNativeLinkedInputs,
            aNativeLabels, lIsCollection);
          if lIsCollection and (Length(lAdjacentLabels) > 0) and not aNativeLinkedInputs.Contains(lWinControl) then
          begin
            lGeometry.Bounds := lWinControl.BoundsRect;
            lGeometry.Control := lWinControl;
            lGeometry.Labels := lAdjacentLabels;
            lGeometry.HasAdjacentLabel := HasAdjacentCollectionLabel(lWinControl, lAdjacentLabels);
            aCollectionGeometry.Add(lGeometry); //PALOFF WARN44 index is unused
          end;
        end;
        ScanControlChildren(lWinControl, lNextParent, aRegistry, aCache, aNativeLinkedInputs, aNativeLabels,
          aCollectionGeometry, aOwnerOrder, aEditNames);
      end;
    end;
  finally
    lFocusLabels.Free;
  end;
end;

function IsAuditNameSource(const aText: string): Boolean;
begin
  Result := (aText <> '') and not TAccessibilityText.IsIconFontOnly(aText);
end;

function HasDeclaredAuditName(aControl: TControl; aTextInput: Boolean; aCache: TRttiPropertyCache): Boolean;
var
  lAction: TContainedAction;
  lActionObject: TObject;
  lHelp: string;
  lName: string;
begin
  if IsAuditNameSource(ReadStringProperty(aControl, 'AccessibleName', aCache)) or
    IsAuditNameSource(ReadNestedStringProperty(aControl, 'EditLabel', 'Caption', aCache)) then
  begin
    Exit(True);
  end;
  if not aTextInput and IsAuditNameSource(ReadStringProperty(aControl, 'Caption', aCache)) then
  begin
    Exit(True);
  end;

  lActionObject := ReadObjectProperty(aControl, 'Action', aCache);
  if lActionObject is TContainedAction then
  begin
    lAction := lActionObject as TContainedAction;
    if IsAuditNameSource(TAccessibilityText.Clean(lAction.Caption)) then
    begin
      Exit(True);
    end;
    TAccessibilityText.SplitHint(lAction.Hint, lName, lHelp);
    if IsAuditNameSource(lName) then
    begin
      Exit(True);
    end;
  end;
  TAccessibilityText.SplitHint(ReadStringProperty(aControl, 'Hint', aCache), lName, lHelp);
  Result := IsAuditNameSource(lName);
end;

function AuditLabelResolution(aControl: TControl; const aLabels: TArray<TScannerLabelCandidate>;
  aFocusLabels: TDictionary<TControl, TScannerLabelCandidate>): TScannerLabelResolution;
var
  lCandidate: TScannerLabelCandidate;
  lLabel: TScannerLabelCandidate;
begin
  Result := FindAssociatedLabel(aControl, aLabels, aFocusLabels, lLabel);
  if (Result = slrResolved) and (lLabel.FocusControl = aControl) then
  begin
    for lCandidate in aLabels do
    begin
      if (lCandidate.FocusControl = aControl) and (lCandidate.Control <> lLabel.Control) then
      begin
        Exit(slrAmbiguous);
      end;
    end;
  end;
end;

function TryAuditNameIssue(aControl: TControl; const aLabels: TArray<TScannerLabelCandidate>;
  aFocusLabels: TDictionary<TControl, TScannerLabelCandidate>; aCache: TRttiPropertyCache;
  out aKind: TAccessibilityNameAuditKind): Boolean;
var
  lTextInput: Boolean;
begin
  lTextInput := IsTextInputControl(aControl);
  if (aControl is TInplaceEdit) or not (lTextInput or ((aControl is TWinControl) and TWinControl(aControl).TabStop) or
    (aControl is TSpeedButton)) then
  begin
    Exit(False);
  end;
  if TAccessibilityEditProtection.IsMasked(aControl) then
  begin
    aKind := nakProtected;
    Exit(True);
  end;
  if HasDeclaredAuditName(aControl, lTextInput, aCache) then
  begin
    Exit(False);
  end;
  if lTextInput then
  begin
    case AuditLabelResolution(aControl, aLabels, aFocusLabels) of
      slrResolved: Exit(False);
      slrAmbiguous:
        begin
          aKind := nakAmbiguousLabel;
          Exit(True);
        end;
    end;
  end;
  if aControl.Name = '' then
  begin
    aKind := nakMissingName;
  end else begin
    aKind := nakFallbackName;
  end;
  Result := True;
end;

type
  TNameAuditGrid = record
    Grid: TCustomGrid;
    Editor: TInplaceEdit;
    ScrollBar: TObject;
    PaintScrollBar: TObject;
  end;

function ReadGridObjectField(aGrid: TCustomGrid; aType: TRttiType; const aName: string): TObject;
var
  lField: TRttiField;
begin
  lField := aType.GetField(aName);
  if (lField = nil) or (lField.FieldType = nil) or (lField.FieldType.TypeKind <> tkClass) then
  begin
    Exit(nil);
  end;
  Result := lField.GetValue(aGrid).AsObject;
end;

function NameAuditGrid(aGrid: TCustomGrid): TNameAuditGrid;
var
  lClass: TClass;
  lType: TRttiType;
begin
  Result := Default(TNameAuditGrid);
  Result.Grid := aGrid;
  Result.Editor := TScannerGridAccess(aGrid).InplaceEditor; //PALOFF STWA6 access class exposes the existing editor
  lClass := aGrid.ClassType;
  while lClass <> TCustomGrid do
  begin
    if lClass.ClassNameIs('TAdvStringGrid') and SameText(lClass.UnitName, 'AdvGrid') then
    begin
      // TMS creates these as stock TScrollBars. Use the actual instances
      // when the vendor unit has field RTTI.
      lType := gMaskRtti.GetType(lClass);
      if lType <> nil then
      begin
        Result.ScrollBar := ReadGridObjectField(aGrid, lType, 'FScrollBar');
        Result.PaintScrollBar := ReadGridObjectField(aGrid, lType, 'FPaintScrollBar');
      end;
      Exit;
    end;
    lClass := lClass.ClassParent;
  end;
end;

function IsGridInternalControl(aControl: TControl; const aGrid: TNameAuditGrid): Boolean;
var
  lComponent: TComponent;
  lVendorOwned: Boolean;
begin
  if (aControl = aGrid.Editor) or (aControl = aGrid.ScrollBar) or (aControl = aGrid.PaintScrollBar) then
  begin
    Exit(True);
  end;

  // TMS owns these unnamed editor and navigation controls. Applications
  // can also give the grid ownership of their own VCL controls.
  lVendorOwned := False;
  lComponent := aControl;
  while (lComponent <> nil) and (lComponent <> aGrid.Grid) and (lComponent.Name = '') do
  begin
    lVendorOwned := lVendorOwned or SameText(lComponent.UnitName, 'AdvGrid') or
      MatchText(lComponent.QualifiedClassName, ['AdvObj.TArrowWindow', 'AsgSpin.TAdvTimerSpeedButton']);
    lComponent := lComponent.Owner;
  end;
  Result := lVendorOwned and (lComponent = aGrid.Grid);
end;

procedure AuditChildNames(aParent: TWinControl; const aGrid: TNameAuditGrid; aMaxControls: Integer;
  aCache: TRttiPropertyCache; aIssues: TList<TAccessibilityNameAuditIssue>; var aReport: TAccessibilityNameAuditReport);
var
  i: Integer;
  lChild: TControl;
  lChildren: TArray<TControl>;
  lCount: Integer;
  lFocusLabels: TDictionary<TControl, TScannerLabelCandidate>;
  lGrid: TNameAuditGrid;
  lIssue: TAccessibilityNameAuditIssue;
  lLabels: TArray<TScannerLabelCandidate>;
  lLimit: Integer;
begin
  lGrid := aGrid;
  if aParent is TCustomGrid then
  begin
    lGrid := NameAuditGrid(aParent as TCustomGrid);
  end;
  lLimit := aMaxControls - aReport.ControlsExamined;
  if aParent.ControlCount < lLimit then
  begin
    lLimit := aParent.ControlCount;
  end;
  SetLength(lChildren, lLimit);
  lCount := 0;
  for i := 0 to Pred(aParent.ControlCount) do
  begin
    lChild := aParent.Controls[i];
    if (lGrid.Grid <> nil) and IsGridInternalControl(lChild, lGrid) then
    begin
      Continue;
    end;
    if lCount = lLimit then
    begin
      aReport.Truncated := True;
      Break;
    end;
    lChildren[lCount] := lChild;
    Inc(lCount);
  end;
  if lCount = 0 then
  begin
    Exit;
  end;
  SetLength(lChildren, lCount);
  Inc(aReport.ControlsExamined, lCount);
  lFocusLabels := nil;
  try
    lLabels := BuildLabelCandidates(lChildren, lFocusLabels, aCache, True);
    for lChild in lChildren do
    begin
      if TryAuditNameIssue(lChild, lLabels, lFocusLabels, aCache, lIssue.Kind) then
      begin
        lIssue.ControlName := lChild.Name;
        lIssue.ControlClass := lChild.ClassName;
        aIssues.Add(lIssue);
      end;
    end;
  finally
    lFocusLabels.Free;
  end;

  for lChild in lChildren do
  begin
    if lChild is TWinControl then
    begin
      AuditChildNames(lChild as TWinControl, lGrid, aMaxControls, aCache, aIssues, aReport);
    end;
  end;
end;

class function TAccessibilityScanner.AuditFormNames(aForm: TCustomForm; aMaxControls: Integer):
  TAccessibilityNameAuditReport;
var
  lCache: TRttiPropertyCache;
  lIssues: TList<TAccessibilityNameAuditIssue>;
begin
  if GetCurrentThreadId <> MainThreadID then
  begin
    raise EInvalidOperation.Create('The accessible-name audit must run on the VCL thread.');
  end;
  if aForm = nil then
  begin
    raise EArgumentNilException.Create('Form must not be nil.');
  end;
  if (aMaxControls < 1) or (aMaxControls > 512) then
  begin
    raise EArgumentOutOfRangeException.Create('The accessible-name audit limit must be between 1 and 512 controls.');
  end;

  Result := Default(TAccessibilityNameAuditReport);
  lCache := TRttiPropertyCache.Create;
  try
    lIssues := TList<TAccessibilityNameAuditIssue>.Create;
    try
      AuditChildNames(aForm, Default(TNameAuditGrid), aMaxControls, lCache, lIssues, Result);
      Result.Issues := lIssues.ToArray;
    finally
      lIssues.Free;
    end;
  finally
    lCache.Free;
  end;
end;

class function TAccessibilityScanner.ObserveForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry):
  IAccessibilityObservedFormScan;
begin
  Result := ObserveForm(aForm, aRegistry, True);
end;

class function TAccessibilityScanner.ObserveForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry;
  aNativeLabelNames: Boolean): IAccessibilityObservedFormScan;
begin
  Result := TAccessibilityObservedFormScan.Create(aForm, aRegistry, aNativeLabelNames);
end;

function ScanFormTree(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry;
  aNativeLinkedInputs: THashSet<TControl>; aCollectionGeometry: TList<TScannerCollectionGeometry>;
  aRevision: Integer): IAccessibilityScanTree;
const
  cMinimumIndexedComponents = 64;
var
  i: Integer;
  lCache: TRttiPropertyCache;
  lEditNames: IScanEditNames;
  lNativeLabels: TList<TAccessibilityNativeLabelAssociation>;
  lNativeLabelSnapshot: TArray<TAccessibilityNativeLabelAssociation>;
  lOwnerOrder: TDictionary<TComponent, Integer>;
  lRoot: TAccessibilityScanNode;
  lRootNode: IAccessibilityScanNode;
begin
  if aForm = nil then
  begin
    raise EArgumentException.Create('Form must not be nil.');
  end;

  lRoot := TAccessibilityScanNode.Create(aForm, TAccessibilityText.Clean(aForm.Caption),
    TAccessibilityText.Clean(aForm.Hint), nil);
  // Reference-count the root at once: if an adapter raises during the walk, this releases the partial tree.
  lRootNode := lRoot;
  lCache := TRttiPropertyCache.Create;
  lNativeLabels := nil;
  lOwnerOrder := nil;
  try
    // ComponentIndex searches the owner's whole component list. Snapshot that order once for large forms.
    if aForm.ComponentCount >= cMinimumIndexedComponents then
    begin
      lOwnerOrder := TDictionary<TComponent, Integer>.Create(aForm.ComponentCount);
      for i := 0 to Pred(aForm.ComponentCount) do
      begin
        lOwnerOrder.Add(aForm.Components[i], i);
      end;
    end;
    if aNativeLinkedInputs <> nil then
    begin
      lNativeLabels := TList<TAccessibilityNativeLabelAssociation>.Create;
    end;
    ScanControlChildren(aForm, lRoot, aRegistry, lCache, aNativeLinkedInputs, lNativeLabels, aCollectionGeometry,
      lOwnerOrder, lEditNames);
    if lNativeLabels <> nil then
    begin
      lNativeLabelSnapshot := lNativeLabels.ToArray;
    end;
    Result := TAccessibilityScanTree.Create(lRootNode, aRevision, lNativeLabelSnapshot);
  finally
    lNativeLabels.Free;
    lOwnerOrder.Free;
    lCache.Free;
  end;
end;

class function TAccessibilityScanner.ScanForm(aForm: TCustomForm; const aRegistry: IAccessibilityAdapterRegistry):
  IAccessibilityScanTree;
begin
  Result := ScanFormTree(aForm, aRegistry, nil, nil, 1);
end;

class procedure TAccessibilityScanner.ReleaseRetainedControlHooks;
begin
  TAccessibilityControlHook.ReleaseRetainedHooks;
end;

class procedure TAccessibilityScannerInternals.ResetProcessCaches;
begin
  // Test hook: forget the per-class mask property lookups and drop the empty retained hook list, so a test leaves the
  // scanner as it found it. Both are rebuilt on demand; production code never calls this.
  gMaskProperties.Clear;
  if (gRetainedHooks <> nil) and (gRetainedHooks.Count = 0) then
  begin
    FreeAndNil(gRetainedHooks);
  end;
end;

initialization
  gExposeMaskedText := ReadMaskedTextOption;
  gUser32Module := GetModuleHandle('user32.dll');
  gMaskRtti := TRttiContext.Create;
  gMaskProperties := TDictionary<TClass, TMaskProperties>.Create;

finalization
  TAccessibilityScanner.ReleaseRetainedControlHooks;
  FreeAndNil(gRetainedHooks);
  gMaskProperties.Free;
  gMaskRtti.Free;

end.
