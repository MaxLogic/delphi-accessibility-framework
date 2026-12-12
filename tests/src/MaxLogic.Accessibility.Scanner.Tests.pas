unit MaxLogic.Accessibility.Scanner.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Scanner')]
  TAccessibilityScannerTests = class
  public
    // Drops the framework process caches a test filled, so the per-test leak monitor sees them released.
    [TearDown]
    procedure TearDown;
    [Test]
    procedure AdapterRegistryResolvesNearestRegisteredClass;
    // The per-test leak monitor fails if a raising adapter leaves the partially built scan tree alive.
    [Test]
    procedure ScanFormReleasesPartialTreeWhenAdapterRaises;
    [Test]
    [Category('Scanner,AdapterRegistrars')]
    procedure AdapterRegistrarsComposeExplicitRegistryInOrderWithoutDefaults;
    [Test]
    [Category('Scanner,AdapterRegistrars')]
    procedure AdapterRegistrarsRejectNilRegistrar;
    [Test]
    procedure RuntimeControlChangesRefreshObservedTree;
    [Test]
    procedure RuntimeControlChangesCoalesceUntilObservedTreeIsRead;
    [Test]
    procedure DestroyedWinControlIsUnhookedBeforeObserverRelease;
    [Test]
    procedure FreedControlLookupsUsePointerIdentityWithoutDereferencing;
    [TestCase('Idle', '0')]
    [TestCase('Covered ordinary dispatch', '1')]
    [TestCase('Covered structure dispatch', '2')]
    [Category('ScannerHookRetirement')]
    procedure ScannerReleasesHookBeforeReusingControlAddress(aDispatchKind: Integer);
    [Test]
    procedure LaterWindowProcHookCanCallPriorAfterObserverRelease;
    [Test]
    procedure ScanTreeFindNodeUsesIndexedLookupForRepeatedQueries;
    [Test]
    procedure FlattenedNodesScalesWithNodeCount;
    [Test]
    procedure TextExtractionCachesRepeatedRttiPropertyLookups;
    [Test]
    procedure TextExtractionAvoidsCompositeRttiCacheKeysOnHits;
    [Test]
    procedure ScanFormSkipsSortForAlreadyOrderedControlTrees;
    [Test]
    [Category('Scanner,LabeledBy')]
    procedure ScanFormAssociatesExplicitLabelsWithoutQuadraticSiblingScans;
    [Test]
    procedure ScanFormSortsLargeReorderedControlTreesWithoutQuadraticCost;
    [Test]
    procedure ScannerWalksVclTreeInStableOrder;
    [Test]
    procedure TextExtractionUsesFallbackPriorityAndSuppressesIconGlyphs;
    [Test]
    [Category('Scanner,LabeledBy')]
    procedure TextExtractionUsesLabeledEditCaptionBeforeEditText;
    [Test]
    [Category('Scanner,A11y190')]
    procedure MaskedEditTextIsSuppressedInExtractionAndRetainedScan;
    [Test]
    [Category('Scanner,A11y190')]
    procedure NativeEditStyleMasksARetainedWrapperName;
    [Test]
    [Category('Scanner,FinalFollowups')]
    procedure ContainerWindowIsNotQueriedForPasswordChar;
    [Test]
    [Category('Scanner,A11Y209')]
    procedure NameAuditReportsMissingAmbiguousFallbackAndProtectedControls;
    [Test]
    [Category('Scanner,A11Y209')]
    procedure NameAuditRespectsItsControlLimit;
    [Test]
    [Category('Scanner,A11Y209')]
    procedure NameAuditExaminesHiddenSubtreesWithoutAllocatingHandles;
    [Test]
    procedure ScanFormRemainsSafeWhenClassInfoTableGrowsDuringScan;
  end;

implementation

uses
  System.Actions, System.Classes, System.Diagnostics, System.SysUtils,
  Winapi.Messages, Winapi.Windows,
  Vcl.ActnList, Vcl.Controls, Vcl.ExtCtrls, Vcl.Forms, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.TestProcessState;

type
  TAccessibleLabel = class(TLabel)
  private
    fAccessibleName: string;
  published
    property AccessibleName: string read fAccessibleName write fAccessibleName;
  end;

  EScanAdapterFailure = class(Exception);

  // Fails the scan from inside the control walk, after the root and earlier nodes exist.
  TRaisingAdapter = class(TInterfacedObject, IAccessibilityControlAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
  end;

  TNamedAdapter = class(TInterfacedObject, IAccessibilityControlAdapter)
  private
    fName: string;
  public
    constructor Create(const aName: string);
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
  end;

  TNameAuditEdit = class(TEdit)
  private
    fAccessibleName: string;
    fNameReads: Integer;
    function ReadAccessibleName: string;
  public
    property NameReads: Integer read fNameReads;
  published
    property AccessibleName: string read ReadAccessibleName write fAccessibleName;
  end;

  TDerivedButton = class(TButton);

  TScanClassProbe<T> = class(TLabel);

  TPanelAnsweringEditMessage = class(TPanel)
  private
    fPasswordQueries: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  end;

  TReusedPanel = class(TPanel)
  private
    class var fStorage: Pointer;
  public
    class function NewInstance: TObject; override;
    procedure FreeInstance; override;
  end;

  TScannerHookLifetimeProbe = class(TComponent)
  private
    fHook: TComponent;
    fReleaseCount: Integer;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    procedure Watch(aControl: TWinControl);
    property ReleaseCount: Integer read fReleaseCount;
  end;

  TDestroyingPanelWindowProc = class
  private
    fControl: TPanel;
    fLifetime: TScannerHookLifetimeProbe;
    fPrior: TWndMethod;
    fTrigger: Cardinal;
    fReleaseCountDuringDispatch: Integer;
  public
    constructor Create(aControl: TPanel; aLifetime: TScannerHookLifetimeProbe; aTrigger: Cardinal);
    procedure WindowProc(var aMessage: TMessage);
    property ReleaseCountDuringDispatch: Integer read fReleaseCountDuringDispatch;
  end;

  TNativeEditWrapper = class(TCustomControl)
  protected
    procedure CreateParams(var aParams: TCreateParams); override;
  published
    property Text;
  end;

  THashProbeEdit = class(TEdit)
  public
    class var fEqualsCalls: Integer;
    class var fHashCodeCalls: Integer;
    function Equals(aObj: TObject): Boolean; override;
    function GetHashCode: Integer; override;
  end;

  TWindowProcChainProbe = class
  private
    fCalls: Integer;
    fControl: TWinControl;
    fPrior: TWndMethod;
  public
    constructor Create(aControl: TWinControl);
    destructor Destroy; override;
    procedure WindowProc(var aMessage: TMessage);
    property Calls: Integer read fCalls;
  end;

procedure TNativeEditWrapper.CreateParams(var aParams: TCreateParams);
begin
  inherited CreateParams(aParams);
  CreateSubClass(aParams, 'EDIT');
end;

function THashProbeEdit.Equals(aObj: TObject): Boolean;
begin
  Inc(fEqualsCalls);
  Result := inherited Equals(aObj);
end;

function THashProbeEdit.GetHashCode: Integer;
begin
  Inc(fHashCodeCalls);
  Result := inherited GetHashCode;
end;

function TRaisingAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  raise EScanAdapterFailure.Create('Synthetic adapter failure.');
end;

constructor TNamedAdapter.Create(const aName: string);
begin
  inherited Create;
  fName := aName;
end;

function TNamedAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  Result := TAccessibilityControlInfo.Include(aControl, fName, aFallback.HelpText);
end;

procedure RegisterButtonAdapter(const aRegistry: IAccessibilityAdapterRegistry);
begin
  aRegistry.RegisterAdapter(TButton, TNamedAdapter.Create('first adapter'));
end;

procedure RegisterReplacementButtonAdapter(const aRegistry: IAccessibilityAdapterRegistry);
begin
  aRegistry.RegisterAdapter(TButton, TNamedAdapter.Create('replacement adapter'));
end;

class function TReusedPanel.NewInstance: TObject;
begin
  Result := InitInstance(fStorage);
end;

procedure TReusedPanel.FreeInstance;
begin
  CleanupInstance;
end;

procedure TScannerHookLifetimeProbe.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fHook) then
  begin
    fHook := nil;
    Inc(fReleaseCount);
  end;
end;

procedure TScannerHookLifetimeProbe.Watch(aControl: TWinControl);
begin
  fHook := TObject(TMethod(aControl.WindowProc).Data) as TComponent;
  Assert.AreEqual('TAccessibilityControlHook', fHook.ClassName);
  fHook.FreeNotification(Self);
end;

constructor TDestroyingPanelWindowProc.Create(aControl: TPanel; aLifetime: TScannerHookLifetimeProbe;
  aTrigger: Cardinal);
begin
  inherited Create;
  fControl := aControl;
  fLifetime := aLifetime;
  fPrior := aControl.WindowProc;
  fTrigger := aTrigger;
  aControl.WindowProc := WindowProc;
end;

procedure TDestroyingPanelWindowProc.WindowProc(var aMessage: TMessage);
begin
  if (aMessage.Msg = fTrigger) and (fControl <> nil) then
  begin
    FreeAndNil(fControl);
    fReleaseCountDuringDispatch := fLifetime.ReleaseCount;
    aMessage.Result := 2468;
    Exit;
  end;

  fPrior(aMessage);
end;

constructor TWindowProcChainProbe.Create(aControl: TWinControl);
begin
  inherited Create;
  fControl := aControl;
  fPrior := aControl.WindowProc;
  aControl.WindowProc := WindowProc;
end;

destructor TWindowProcChainProbe.Destroy;
begin
  if fControl <> nil then
  begin
    fControl.WindowProc := fPrior;
  end;

  inherited Destroy;
end;

procedure TWindowProcChainProbe.WindowProc(var aMessage: TMessage);
begin
  Inc(fCalls);
  fPrior(aMessage);
end;

function FlattenedNames(const aTree: IAccessibilityScanTree): TArray<string>;
var
  i: Integer;
  lNodes: TArray<IAccessibilityScanNode>;
begin
  lNodes := aTree.FlattenedNodes;
  SetLength(Result, Length(lNodes));
  for i := 0 to High(lNodes) do
  begin
    Result[i] := lNodes[i].Name;
  end;
end;

function MeasureFindNodeTicks(const aTree: IAccessibilityScanTree; aControl: TControl; aIterations: Integer): Int64;
var
  i: Integer;
  lNode: IAccessibilityScanNode;
  lStopwatch: TStopwatch;
begin
  lStopwatch := TStopwatch.StartNew;
  for i := 1 to aIterations do
  begin
    lNode := aTree.FindNode(aControl);
    if lNode = nil then
    begin
      raise EAssertionFailed.Create('FindNode returned nil during measurement.');
    end;
  end;
  lStopwatch.Stop;
  Result := lStopwatch.ElapsedTicks;
end;

function BuildOrderedLabelForm(aControlCount: Integer): TForm;
var
  i: Integer;
  lLabel: TLabel;
begin
  Result := TForm.Create(nil);
  for i := 1 to aControlCount do
  begin
    lLabel := TLabel.Create(Result);
    lLabel.Caption := Format('Sorted node %d', [i]);
    lLabel.Parent := Result;
  end;
end;

function BuildReorderedLabelForm(aControlCount: Integer): TForm;
var
  i: Integer;
  lLabel: TLabel;
begin
  Result := TForm.Create(nil);
  for i := 1 to aControlCount do
  begin
    lLabel := TLabel.Create(Result);
    lLabel.Caption := Format('Sorted node %d', [i]);
    lLabel.Parent := Result;
    lLabel.SendToBack;
  end;
end;

function BuildExplicitLabeledEditForm(aPairCount: Integer): TForm;
var
  i: Integer;
  lEdit: TEdit;
  lLabel: TLabel;
begin
  Result := TForm.Create(nil);
  for i := 1 to aPairCount do
  begin
    lEdit := TEdit.Create(Result);
    lEdit.Name := 'Edit' + IntToStr(i);
    lEdit.Text := 'Value ' + IntToStr(i);
    lEdit.Parent := Result;

    lLabel := TLabel.Create(Result);
    lLabel.Caption := 'Label ' + IntToStr(i);
    lLabel.FocusControl := lEdit;
    lLabel.Parent := Result;
  end;
end;

function BuildAccessibleNameFallbackForm(aControlCount: Integer): TForm;
var
  i: Integer;
  lLabel: TAccessibleLabel;
begin
  Result := TForm.Create(nil);
  for i := 1 to aControlCount do
  begin
    lLabel := TAccessibleLabel.Create(Result);
    lLabel.AccessibleName := 'Accessible ' + IntToStr(i);
    lLabel.Parent := Result;
  end;
end;

function MeasureScanFormTicks(aControlCount: Integer): Int64;
var
  lForm: TForm;
  lStopwatch: TStopwatch;
  lTree: IAccessibilityScanTree;
begin
  lForm := BuildReorderedLabelForm(aControlCount);
  try
    lStopwatch := TStopwatch.StartNew;
    lTree := TAccessibilityScanner.ScanForm(lForm);
    lStopwatch.Stop;

    if Length(lTree.FlattenedNodes) <> aControlCount then
    begin
      raise EAssertionFailed.Create('ScanForm returned an unexpected node count during measurement.');
    end;

    Result := lStopwatch.ElapsedTicks;
  finally
    lForm.Free;
  end;
end;

function MeasureExplicitLabeledEditScanTicks(aPairCount: Integer): Int64;
var
  lEdit: TComponent;
  lForm: TForm;
  lNode: IAccessibilityScanNode;
  lStopwatch: TStopwatch;
  lTree: IAccessibilityScanTree;
begin
  lForm := BuildExplicitLabeledEditForm(aPairCount);
  try
    lStopwatch := TStopwatch.StartNew;
    lTree := TAccessibilityScanner.ScanForm(lForm);
    lStopwatch.Stop;

    lEdit := lForm.FindComponent('Edit' + IntToStr(aPairCount));
    Assert.IsTrue(lEdit is TControl, 'Expected the final edit control to exist.');
    lNode := lTree.FindNode(TControl(lEdit)); //PALOFF STWA6 guarded by type assertion
    Assert.IsNotNull(lNode, 'The final edit should be included in the scan tree.');
    Assert.AreEqual('Label ' + IntToStr(aPairCount), lNode.Name);

    Result := lStopwatch.ElapsedTicks;
    if Result < 1 then
    begin
      Result := 1;
    end;
  finally
    lForm.Free;
  end;
end;

function MeasureBestExplicitLabeledEditScanTicks(aPairCount: Integer; aSamples: Integer): Int64;
var
  i: Integer;
  lTicks: Int64;
begin
  Result := High(Int64);
  for i := 1 to aSamples do
  begin
    lTicks := MeasureExplicitLabeledEditScanTicks(aPairCount);
    if lTicks < Result then
    begin
      Result := lTicks;
    end;
  end;
end;

procedure TAccessibilityScannerTests.TearDown;
begin
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TAccessibilityScannerTests.ScanFormReleasesPartialTreeWhenAdapterRaises;
var
  lButton: TButton;
  lForm: TForm;
  lPanel: TPanel;
  lRegistry: IAccessibilityAdapterRegistry;
begin
  lForm := TForm.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lButton := TButton.Create(lForm);
    lButton.Parent := lPanel;
    lRegistry := TAccessibilityAdapterRegistry.Create;
    lRegistry.RegisterAdapter(TControl, TNamedAdapter.Create('control adapter'));
    lRegistry.RegisterAdapter(TButton, TRaisingAdapter.Create);

    Assert.WillRaise(
      procedure
      begin
        TAccessibilityScanner.ScanForm(lForm, lRegistry);
      end, EScanAdapterFailure);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.AdapterRegistryResolvesNearestRegisteredClass;
var
  lButton: TButton;
  lDerivedButton: TDerivedButton;
  lForm: TForm;
  lRegistry: IAccessibilityAdapterRegistry;
  lTree: IAccessibilityScanTree;
begin
  lForm := TForm.Create(nil);
  try
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lDerivedButton := TDerivedButton.Create(lForm);
    lDerivedButton.Parent := lForm;

    lRegistry := TAccessibilityAdapterRegistry.Create;
    lRegistry.RegisterAdapter(TControl, TNamedAdapter.Create('control adapter'));
    lRegistry.RegisterAdapter(TButton, TNamedAdapter.Create('button adapter'));

    lTree := TAccessibilityScanner.ScanForm(lForm, lRegistry);

    Assert.AreEqual('button adapter', lTree.FindNode(lButton).Name);
    Assert.AreEqual('button adapter', lTree.FindNode(lDerivedButton).Name);

    lRegistry.RegisterAdapter(TDerivedButton, TNamedAdapter.Create('derived adapter'));
    lTree := TAccessibilityScanner.ScanForm(lForm, lRegistry);

    Assert.AreEqual('derived adapter', lTree.FindNode(lDerivedButton).Name);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.AdapterRegistrarsComposeExplicitRegistryInOrderWithoutDefaults;
var
  lButton: TButton;
  lButtonNode: IAccessibilityScanNode;
  lForm: TForm;
  lLabel: TLabel;
  lRegistry: IAccessibilityAdapterRegistry;
  lTree: IAccessibilityScanTree;
begin
  lForm := TForm.Create(nil);
  try
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Default label';
    lLabel.Parent := lForm;

    lRegistry := TAccessibilityAdapterRegistry.Compose([
      RegisterButtonAdapter,
      RegisterReplacementButtonAdapter
    ]);
    lTree := TAccessibilityScanner.ScanForm(lForm, lRegistry);

    lButtonNode := lTree.FindNode(lButton);
    Assert.IsNotNull(lButtonNode, 'Composed button adapter was not registered.');
    Assert.AreEqual('replacement adapter', lButtonNode.Name);
    Assert.IsNull(lRegistry.ResolveAdapter(lLabel));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.AdapterRegistrarsRejectNilRegistrar;
var
  lRaised: Boolean;
  lRegistrar: TAccessibilityAdapterRegistrar;
begin
  lRegistrar := nil;
  lRaised := False;
  try
    TAccessibilityAdapterRegistry.Compose([lRegistrar]);
  except
    on EArgumentException do
    begin
      lRaised := True;
    end;
  end;
  Assert.IsTrue(lRaised, 'A nil adapter registrar must fail before returning a partial registry.');
end;

procedure TAccessibilityScannerTests.RuntimeControlChangesRefreshObservedTree;
var
  lEdit: TEdit;
  lForm: TForm;
  lLabel: TLabel;
  lScan: IAccessibilityObservedFormScan;
begin
  lForm := TForm.Create(nil);
  try
    lScan := TAccessibilityScanner.ObserveForm(lForm);
    Assert.AreEqual(1, lScan.Revision);

    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Added';
    lLabel.Parent := lForm;

    Assert.AreEqual(2, lScan.Revision);
    Assert.IsNotNull(lScan.Tree.FindNode(lLabel));
    Assert.AreEqual('Added', lScan.Tree.FindNode(lLabel).Name);

    lLabel.Parent := nil;

    Assert.AreEqual(3, lScan.Revision);
    Assert.IsNull(lScan.Tree.FindNode(lLabel));

    lLabel.Parent := lForm;

    Assert.AreEqual(4, lScan.Revision);
    Assert.IsNotNull(lScan.Tree.FindNode(lLabel));

    lEdit := TEdit.Create(lForm);
    lEdit.Text := 'Windowed';
    lEdit.Parent := lForm;
    lEdit.HandleNeeded;
    Assert.AreEqual(5, lScan.Revision);
    Assert.IsNotNull(lScan.Tree.FindNode(lEdit));

    lEdit.Parent := nil;
    Assert.AreEqual(6, lScan.Revision);
    Assert.IsNull(lScan.Tree.FindNode(lEdit));

    lEdit.Parent := lForm;
    lEdit.HandleNeeded;
    Assert.AreEqual(7, lScan.Revision);
    Assert.IsNotNull(lScan.Tree.FindNode(lEdit));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.RuntimeControlChangesCoalesceUntilObservedTreeIsRead;
const
  cControlCount = 25;
var
  i: Integer;
  lForm: TForm;
  lLabel: TLabel;
  lLastLabel: TLabel;
  lScan: IAccessibilityObservedFormScan;
begin
  lForm := TForm.Create(nil);
  try
    lScan := TAccessibilityScanner.ObserveForm(lForm);
    Assert.AreEqual(1, lScan.Revision);

    for i := 1 to cControlCount do
    begin
      lLabel := TLabel.Create(lForm);
      lLabel.Caption := Format('Added %d', [i]);
      lLabel.Parent := lForm;
      lLastLabel := lLabel;
    end;

    Assert.AreEqual(2, lScan.Revision);
    Assert.AreEqual(Format('Added %d', [cControlCount]), lScan.Tree.FindNode(lLastLabel).Name);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.DestroyedWinControlIsUnhookedBeforeObserverRelease;
var
  lForm: TForm;
  lPanel: TPanel;
  lScan: IAccessibilityObservedFormScan;
begin
  lForm := TForm.Create(nil);
  try
    lScan := TAccessibilityScanner.ObserveForm(lForm);
    lPanel := TPanel.Create(lForm);
    lPanel.Caption := 'Panel';
    lPanel.Parent := lForm;

    Assert.IsNotNull(lScan.Tree.FindNode(lPanel));

    lPanel.Free;

    Assert.IsNull(lScan.Tree.FindNode(lPanel));
    lScan := nil;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.FreedControlLookupsUsePointerIdentityWithoutDereferencing;
const
  cHint = 'SyntheticLookupHint';
  cMarker = 'SyntheticLookupMarker';
var
  lEdit: THashProbeEdit;
  lFindNodeHashCalls: Integer;
  lForm: TForm;
  lHelpTextHashCalls: Integer;
  lInitialTree: IAccessibilityScanTree;
  lIsLiveHashCalls: Integer;
  lNode: IAccessibilityScanNode;
  lScan: IAccessibilityObservedFormScan;
begin
  THashProbeEdit.fEqualsCalls := 0;
  THashProbeEdit.fHashCodeCalls := 0;
  lForm := TForm.CreateNew(nil);
  try
    lScan := TAccessibilityScanner.ObserveForm(lForm);
    lEdit := THashProbeEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := cMarker;
    lEdit.Hint := cHint;

    lInitialTree := lScan.Tree;
    THashProbeEdit.fEqualsCalls := 0;
    THashProbeEdit.fHashCodeCalls := 0;

    lNode := lInitialTree.FindNode(lEdit);
    lFindNodeHashCalls := THashProbeEdit.fHashCodeCalls;
    Assert.IsNotNull(lNode);

    THashProbeEdit.fHashCodeCalls := 0;
    Assert.AreEqual(cMarker, lNode.Name);
    lIsLiveHashCalls := THashProbeEdit.fHashCodeCalls;

    THashProbeEdit.fHashCodeCalls := 0;
    Assert.AreEqual(cHint, lNode.HelpText);
    lHelpTextHashCalls := THashProbeEdit.fHashCodeCalls;

    Assert.AreEqual(0, lFindNodeHashCalls + lIsLiveHashCalls + lHelpTextHashCalls,
      Format('Scanner lookups must hash controls by pointer identity without calling GetHashCode ' +
        '(FindNode=%d, IsLive=%d, SafeHelpText=%d).',
        [lFindNodeHashCalls, lIsLiveHashCalls, lHelpTextHashCalls]));
    Assert.AreEqual(0, THashProbeEdit.fEqualsCalls,
      'Scanner lookups must compare controls by pointer identity without calling Equals.');

    // Free the tracked control and exercise both lookups with the dangling pointer.
    lEdit.Free;
    Assert.AreEqual('', lNode.Name, 'Retained scan node Name must be suppressed after the control is freed.');
    Assert.AreEqual('', lNode.HelpText, 'Retained scan node HelpText must be suppressed after the control is freed.');
    Assert.IsNull(lScan.Tree.FindNode(lEdit), 'Refreshed observed scan tree must not find a freed control.');
    Assert.AreEqual<Pointer>(Pointer(lNode), Pointer(lInitialTree.FindNode(lEdit)),
      'Retained scan tree FindNode must match by pointer identity without dereferencing.');
    Assert.AreEqual(0, THashProbeEdit.fHashCodeCalls, 'Post-free lookups must not call GetHashCode.');
    Assert.AreEqual(0, THashProbeEdit.fEqualsCalls, 'Post-free lookups must not call Equals.');

    lNode := nil;
    lInitialTree := nil;
    lScan := nil;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.ScannerReleasesHookBeforeReusingControlAddress(aDispatchKind: Integer);
var
  lCover: TWindowProcChainProbe;
  lDestroyer: TDestroyingPanelWindowProc;
  lFirst: TReusedPanel;
  lFirstAddress: Pointer;
  lFirstLifetime: TScannerHookLifetimeProbe;
  lForm: TForm;
  lMessage: TMessage;
  lReleasedAfterDispatch: Integer;
  lReleasedAfterReplacement: Integer;
  lReplacement: TReusedPanel;
  lReplacementLifetime: TScannerHookLifetimeProbe;
  lScan: IAccessibilityObservedFormScan;
begin
  lCover := nil;
  lDestroyer := nil;
  lFirstLifetime := nil;
  lReplacementLifetime := nil;
  lForm := TForm.Create(nil);
  try
    GetMem(TReusedPanel.fStorage, TReusedPanel.InstanceSize);
    lFirstLifetime := TScannerHookLifetimeProbe.Create(nil);
    lReplacementLifetime := TScannerHookLifetimeProbe.Create(nil);
    lFirst := TReusedPanel.Create(lForm);
    lFirstAddress := Pointer(lFirst);
    lFirst.Parent := lForm;
    lMessage := Default(TMessage);
    case aDispatchKind of
      1: lMessage.Msg := WM_APP + 41;
      2: lMessage.Msg := CM_CONTROLLISTCHANGE;
    end;
    if aDispatchKind <> 0 then
    begin
      lDestroyer := TDestroyingPanelWindowProc.Create(lFirst, lFirstLifetime, lMessage.Msg);
    end;

    lScan := TAccessibilityScanner.ObserveForm(lForm);
    lFirstLifetime.Watch(lFirst);
    if lDestroyer <> nil then
    begin
      lCover := TWindowProcChainProbe.Create(lFirst);
      // The predecessor destroys this control. Keep the cover alive for the in-flight call.
      lCover.fControl := nil;
      lFirst.WindowProc(lMessage);
      Assert.AreEqual<NativeInt>(2468, lMessage.Result);
      Assert.AreEqual(0, lDestroyer.ReleaseCountDuringDispatch, 'The scanner hook must survive its predecessor call.');
    end else begin
      lFirst.Free;
    end;
    lReleasedAfterDispatch := lFirstLifetime.ReleaseCount;

    lReplacement := TReusedPanel.Create(lForm);
    Assert.IsTrue(Pointer(lReplacement) = lFirstAddress);
    lReplacement.Caption := 'Replacement';
    lReplacement.Parent := lForm;
    lScan.Refresh;
    Assert.AreEqual('Replacement', lScan.Tree.FindNode(lReplacement).Name);
    lReplacementLifetime.Watch(lReplacement);
    lReplacement.Free;
    lReleasedAfterReplacement := lReplacementLifetime.ReleaseCount;

    lScan := nil;
    Assert.AreEqual(1, lReleasedAfterDispatch, 'Destruction must release the old hook at the dispatch boundary.');
    Assert.AreEqual(1, lReleasedAfterReplacement, 'Replacement destruction must release its own hook.');
    Assert.AreEqual(1, lFirstLifetime.ReleaseCount);
    Assert.AreEqual(1, lReplacementLifetime.ReleaseCount);
  finally
    lScan := nil;
    lForm.Free;
    lCover.Free;
    lDestroyer.Free;
    lReplacementLifetime.Free;
    lFirstLifetime.Free;
    FreeMem(TReusedPanel.fStorage);
    TReusedPanel.fStorage := nil;
  end;
end;

procedure TAccessibilityScannerTests.LaterWindowProcHookCanCallPriorAfterObserverRelease;
var
  lForm: TForm;
  lMessage: TMessage;
  lProbe: TWindowProcChainProbe;
  lScan: IAccessibilityObservedFormScan; //PALOFF WARN5 retains the observed scan for the test lifetime
begin
  lForm := TForm.Create(nil);
  try
    lScan := TAccessibilityScanner.ObserveForm(lForm);
    lProbe := TWindowProcChainProbe.Create(lForm);
    try
      lScan := nil;
      lMessage := Default(TMessage);
      lMessage.Msg := CM_CONTROLCHANGE;
      lMessage.LParam := 1;

      lForm.WindowProc(lMessage);

      Assert.AreEqual(1, lProbe.Calls);
    finally
      lProbe.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.ScanTreeFindNodeUsesIndexedLookupForRepeatedQueries;
const
  cControlCount = 800;
  cIterations = 2000;
  cMaxTickRatio = 8;
var
  i: Integer;
  lFirstLabel: TLabel;
  lFirstTicks: Int64;
  lForm: TForm;
  lLabel: TLabel;
  lLastLabel: TLabel;
  lLastTicks: Int64;
  lTree: IAccessibilityScanTree;
begin
  lForm := TForm.Create(nil);
  try
    lFirstLabel := nil;

    for i := 1 to cControlCount do
    begin
      lLabel := TLabel.Create(lForm);
      lLabel.Caption := Format('Node %d', [i]);
      lLabel.Parent := lForm;

      if lFirstLabel = nil then
      begin
        lFirstLabel := lLabel;
      end;
      lLastLabel := lLabel;
    end;

    lTree := TAccessibilityScanner.ScanForm(lForm);

    Assert.AreEqual('Node 1', lTree.FindNode(lFirstLabel).Name);
    Assert.AreEqual(Format('Node %d', [cControlCount]), lTree.FindNode(lLastLabel).Name);

    lFirstTicks := MeasureFindNodeTicks(lTree, lFirstLabel, cIterations);
    lLastTicks := MeasureFindNodeTicks(lTree, lLastLabel, cIterations);

    Assert.IsTrue(lLastTicks <= lFirstTicks * cMaxTickRatio,
      Format('FindNode should use an indexed lookup; first=%d ticks last=%d ticks.', [lFirstTicks, lLastTicks]));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.FlattenedNodesScalesWithNodeCount;
const
  cControlCount = 1500;
  cIterations = 200;
var
  i: Integer;
  lForm: TForm;
  lMetrics: TAccessibilityScannerMetrics;
  lNodes: TArray<IAccessibilityScanNode>;
  lTree: IAccessibilityScanTree;
begin
  lForm := BuildReorderedLabelForm(cControlCount);
  try
    TAccessibilityDiagnostics.EnableScannerMetrics;
    TAccessibilityDiagnostics.ResetScannerMetrics;
    try
      lTree := TAccessibilityScanner.ScanForm(lForm);
      for i := 1 to cIterations do
      begin
        lNodes := lTree.FlattenedNodes;
      end;

      Assert.AreEqual<NativeInt>(cControlCount, Length(lNodes));
      lMetrics := TAccessibilityDiagnostics.ScannerMetrics;
      Assert.AreEqual(1, lMetrics.FlattenedNodesBuildCount);
      Assert.AreEqual(cControlCount, lMetrics.FlattenedNodesBuildItemCount);
      Assert.AreEqual(cIterations, lMetrics.FlattenedNodesSnapshotCount);
      Assert.AreEqual(cControlCount * cIterations, lMetrics.FlattenedNodesSnapshotItemCount);
    finally
      TAccessibilityDiagnostics.DisableScannerMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.TextExtractionCachesRepeatedRttiPropertyLookups;
const
  cControlCount = 150;
  cMaxRttiLookups = 4;
var
  lForm: TForm;
  lMetrics: TAccessibilityScannerMetrics;
  lNodes: TArray<IAccessibilityScanNode>;
  lTree: IAccessibilityScanTree;
begin
  lForm := BuildAccessibleNameFallbackForm(cControlCount);
  try
    TAccessibilityDiagnostics.EnableScannerMetrics;
    TAccessibilityDiagnostics.ResetScannerMetrics;
    try
      lTree := TAccessibilityScanner.ScanForm(lForm);
      lNodes := lTree.FlattenedNodes;

      Assert.AreEqual<NativeInt>(cControlCount, Length(lNodes));
      lMetrics := TAccessibilityDiagnostics.ScannerMetrics;
      Assert.IsTrue(lMetrics.RttiPropertyLookupCount <= cMaxRttiLookups,
        Format('Scanner should cache RTTI property lookups by class/property; got %d lookups for %d controls.',
        [lMetrics.RttiPropertyLookupCount, cControlCount]));
    finally
      TAccessibilityDiagnostics.DisableScannerMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.TextExtractionAvoidsCompositeRttiCacheKeysOnHits;
const
  cControlCount = 150;
  cMaxCompositeKeyBuilds = 4;
var
  lForm: TForm;
  lMetrics: TAccessibilityScannerMetrics;
  lNodes: TArray<IAccessibilityScanNode>;
  lTree: IAccessibilityScanTree;
begin
  lForm := BuildAccessibleNameFallbackForm(cControlCount);
  try
    TAccessibilityDiagnostics.EnableScannerMetrics;
    TAccessibilityDiagnostics.ResetScannerMetrics;
    try
      lTree := TAccessibilityScanner.ScanForm(lForm);
      lNodes := lTree.FlattenedNodes;

      Assert.AreEqual<NativeInt>(cControlCount, Length(lNodes));
      lMetrics := TAccessibilityDiagnostics.ScannerMetrics;
      Assert.IsTrue(lMetrics.RttiPropertyCacheKeyBuildCount <= cMaxCompositeKeyBuilds,
        Format('Scanner RTTI cache hits should not build composite string keys per control; got %d builds for %d controls.',
        [lMetrics.RttiPropertyCacheKeyBuildCount, cControlCount]));
    finally
      TAccessibilityDiagnostics.DisableScannerMetrics;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.ScanFormSkipsSortForAlreadyOrderedControlTrees;
const
  cControlCount = 2500;
var
  lForm: TForm;
  lMetrics: TAccessibilityScannerMetrics;
  lNodes: TArray<IAccessibilityScanNode>;
  lTree: IAccessibilityScanTree;
begin
  TAccessibilityDiagnostics.EnableScannerMetrics;
  try
    lForm := BuildOrderedLabelForm(cControlCount);
    try
      TAccessibilityDiagnostics.ResetScannerMetrics;
      lTree := TAccessibilityScanner.ScanForm(lForm);
      lNodes := lTree.FlattenedNodes;
      Assert.AreEqual<NativeInt>(cControlCount, Length(lNodes));

      lMetrics := TAccessibilityDiagnostics.ScannerMetrics;
      Assert.AreEqual(1, lMetrics.SortedChildrenCallCount);
      Assert.AreEqual(cControlCount, lMetrics.SortedChildrenItemCount);
      Assert.AreEqual(1, lMetrics.SortedChildrenAlreadyOrderedCount);
      Assert.AreEqual(0, lMetrics.SortedChildrenSortCount);
    finally
      lForm.Free;
    end;

    lForm := BuildReorderedLabelForm(cControlCount);
    try
      TAccessibilityDiagnostics.ResetScannerMetrics;
      lTree := TAccessibilityScanner.ScanForm(lForm);
      lNodes := lTree.FlattenedNodes;
      Assert.AreEqual<NativeInt>(cControlCount, Length(lNodes));

      lMetrics := TAccessibilityDiagnostics.ScannerMetrics;
      Assert.AreEqual(1, lMetrics.SortedChildrenCallCount);
      Assert.AreEqual(cControlCount, lMetrics.SortedChildrenItemCount);
      Assert.AreEqual(0, lMetrics.SortedChildrenAlreadyOrderedCount);
      Assert.AreEqual(1, lMetrics.SortedChildrenSortCount);
    finally
      lForm.Free;
    end;
  finally
    TAccessibilityDiagnostics.DisableScannerMetrics;
  end;
end;

procedure TAccessibilityScannerTests.ScanFormAssociatesExplicitLabelsWithoutQuadraticSiblingScans;
const
  cSmallPairCount = 120;
  cLargePairCount = 600;
  cMaxTickGrowth = 12;
  cSampleCount = 2;
var
  lLargeTicks: Int64;
  lSmallTicks: Int64;
begin
  lSmallTicks := MeasureBestExplicitLabeledEditScanTicks(cSmallPairCount, cSampleCount);
  lLargeTicks := MeasureBestExplicitLabeledEditScanTicks(cLargePairCount, cSampleCount);

  Assert.IsTrue(lLargeTicks <= lSmallTicks * cMaxTickGrowth,
    Format('Explicit label association should avoid per-edit sibling rescans; %d pairs=%d ticks, %d pairs=%d ticks.',
    [cSmallPairCount, lSmallTicks, cLargePairCount, lLargeTicks]));
end;

procedure TAccessibilityScannerTests.ScanFormSortsLargeReorderedControlTreesWithoutQuadraticCost;
const
  cSmallControlCount = 200;
  cLargeControlCount = 800;
  cMaxTickGrowth = 10;
var
  lLargeTicks: Int64;
  lSmallTicks: Int64;
begin
  lSmallTicks := MeasureScanFormTicks(cSmallControlCount);
  lLargeTicks := MeasureScanFormTicks(cLargeControlCount);

  Assert.IsTrue(lLargeTicks <= lSmallTicks * cMaxTickGrowth,
    Format('Reordered ScanForm should avoid quadratic child sorting; %d controls=%d ticks, %d controls=%d ticks.',
    [cSmallControlCount, lSmallTicks, cLargeControlCount, lLargeTicks]));
end;

procedure TAccessibilityScannerTests.ScannerWalksVclTreeInStableOrder;
var
  lForm: TForm;
  lGroup: TPanel;
  lNested: TLabel;
  lNames: TArray<string>;
  lOuter: TLabel;
  lSecond: TLabel;
  lTree: IAccessibilityScanTree;
begin
  lForm := TForm.Create(nil);
  try
    lOuter := TLabel.Create(lForm);
    lOuter.Caption := 'Outer';
    lOuter.Parent := lForm;

    lGroup := TPanel.Create(lForm);
    lGroup.Caption := 'Group';
    lGroup.Parent := lForm;

    lNested := TLabel.Create(lForm);
    lNested.Caption := 'Nested';
    lNested.Parent := lGroup;

    lSecond := TLabel.Create(lForm);
    lSecond.Caption := 'Second';
    lSecond.Parent := lForm;

    lTree := TAccessibilityScanner.ScanForm(lForm);
    lNames := FlattenedNames(lTree);

    Assert.AreEqual<NativeInt>(4, Length(lNames));
    Assert.AreEqual('Outer', lNames[0]);
    Assert.AreEqual('Group', lNames[1]);
    Assert.AreEqual('Nested', lNames[2]);
    Assert.AreEqual('Second', lNames[3]);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.TextExtractionUsesFallbackPriorityAndSuppressesIconGlyphs;
var
  lAction: TAction;
  lActionButton: TButton;
  lCaptionLabel: TLabel;
  lEdit: TEdit;
  lExplicitLabel: TAccessibleLabel;
  lForm: TForm;
  lHintLabel: TLabel;
  lIconLabel: TLabel;
  lNameLabel: TLabel;
  lText: TAccessibilityTextInfo;
begin
  lForm := TForm.Create(nil);
  try
    lExplicitLabel := TAccessibleLabel.Create(lForm);
    lExplicitLabel.AccessibleName := 'Explicit name';
    lExplicitLabel.Caption := 'Caption name';
    lExplicitLabel.Hint := 'Explicit help';
    lText := TAccessibilityTextExtractor.Extract(lExplicitLabel);
    Assert.AreEqual('Explicit name', lText.Name);
    Assert.AreEqual('Explicit help', lText.HelpText);

    lAction := TAction.Create(lForm);
    lAction.Caption := 'Action name';
    lAction.Hint := 'Action help';
    lActionButton := TButton.Create(lForm);
    lActionButton.Action := lAction;
    lText := TAccessibilityTextExtractor.Extract(lActionButton);
    Assert.AreEqual('Action name', lText.Name);
    Assert.AreEqual('Action help', lText.HelpText);

    lCaptionLabel := TLabel.Create(lForm);
    lCaptionLabel.Caption := '&Caption name';
    lText := TAccessibilityTextExtractor.Extract(lCaptionLabel);
    Assert.AreEqual('Caption name', lText.Name);

    lEdit := TEdit.Create(lForm);
    lEdit.Text := 'Typed text';
    lText := TAccessibilityTextExtractor.Extract(lEdit);
    Assert.AreEqual('Typed text', lText.Name);

    lHintLabel := TLabel.Create(lForm);
    lHintLabel.Hint := 'Short hint|Long hint';
    lText := TAccessibilityTextExtractor.Extract(lHintLabel);
    Assert.AreEqual('Short hint', lText.Name);
    Assert.AreEqual('Long hint', lText.HelpText);

    lNameLabel := TLabel.Create(lForm);
    lNameLabel.Name := 'FallbackName';
    lText := TAccessibilityTextExtractor.Extract(lNameLabel);
    Assert.AreEqual('FallbackName', lText.Name);

    lIconLabel := TLabel.Create(lForm);
    lIconLabel.Name := 'IconFallbackShouldNotSpeak';
    lIconLabel.Caption := WideChar($E001);
    lText := TAccessibilityTextExtractor.Extract(lIconLabel);
    Assert.IsTrue(lText.IsEmpty);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.TextExtractionUsesLabeledEditCaptionBeforeEditText;
var
  lEdit: TLabeledEdit;
  lForm: TForm;
  lText: TAccessibilityTextInfo;
begin
  lForm := TForm.Create(nil);
  try
    lEdit := TLabeledEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.EditLabel.Caption := 'Reference number';
    lEdit.Text := 'REF-1042';
    lEdit.Hint := 'Reference short|Reference long help';

    lText := TAccessibilityTextExtractor.Extract(lEdit);

    Assert.AreEqual('Reference number', lText.Name);
    Assert.AreEqual('Reference long help', lText.HelpText);
  finally
    lForm.Free;
  end;
end;

procedure TPanelAnsweringEditMessage.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = EM_GETPASSWORDCHAR then
  begin
    Inc(fPasswordQueries);
    aMessage.Result := Ord('*');
    Exit;
  end;
  inherited;
end;

procedure TAccessibilityScannerTests.ContainerWindowIsNotQueriedForPasswordChar;
var
  lForm: TForm;
  lPanel: TPanelAnsweringEditMessage;
begin
  lForm := TForm.CreateNew(nil);
  try
    lPanel := TPanelAnsweringEditMessage.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := 'Panel caption';
    lPanel.HandleNeeded;
    Assert.IsTrue(csAcceptsControls in lPanel.ControlStyle);
    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lPanel));
    Assert.AreEqual('Panel caption', TAccessibilityTextExtractor.Extract(lPanel).Name);
    lPanel.ControlStyle := lPanel.ControlStyle - [csAcceptsControls];
    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lPanel));
    Assert.AreEqual('Panel caption', TAccessibilityTextExtractor.Extract(lPanel).Name);
    Assert.AreEqual(0, lPanel.fPasswordQueries);
  finally
    lForm.Free;
  end;
end;

function TNameAuditEdit.ReadAccessibleName: string;
begin
  Inc(fNameReads);
  Result := fAccessibleName;
end;

procedure TAccessibilityScannerTests.NameAuditReportsMissingAmbiguousFallbackAndProtectedControls;
const
  cProtectedText = 'Sensitive content for name audit';
var
  lAmbiguous: TEdit;
  lReport: TAccessibilityNameAuditReport;
  lExplicit: TNameAuditEdit;
  lForm: TForm;
  lLabel: TLabel;
  lLabeled: TEdit;
  lMasked: TNameAuditEdit;
  lMissing: TEdit;
  lNamedOnly: TEdit;
  lPanel: TPanel;
  lIssues: set of TAccessibilityNameAuditKind;

  function AddRow: TPanel;
  begin
    Result := TPanel.Create(lForm);
    Result.Parent := lForm;
  end;

  procedure AddLabel(aParent: TWinControl; const aCaption: string; aFocusControl: TWinControl);
  begin
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := aParent;
    lLabel.AutoSize := False;
    lLabel.SetBounds(20, 20, 70, 22);
    lLabel.Caption := aCaption;
    lLabel.FocusControl := aFocusControl;
  end;

begin
  lForm := TForm.Create(nil);
  try
    lMissing := TEdit.Create(lForm);
    lMissing.Parent := AddRow;
    lNamedOnly := TEdit.Create(lForm);
    lNamedOnly.Parent := AddRow;
    lNamedOnly.Name := 'InputWithoutLabel';
    lNamedOnly.Text := 'This value is not a label.';
    lAmbiguous := TEdit.Create(lForm);
    lPanel := AddRow;
    lAmbiguous.Parent := lPanel;
    lAmbiguous.Name := 'AmbiguousInput';
    lAmbiguous.SetBounds(100, 20, 100, 22);
    AddLabel(lPanel, 'First', nil);
    AddLabel(lPanel, 'Second', nil);

    lLabeled := TEdit.Create(lForm);
    lPanel := AddRow;
    lLabeled.Parent := lPanel;
    lLabeled.Name := 'LabeledInput';
    AddLabel(lPanel, 'Account', lLabeled);

    lExplicit := TNameAuditEdit.Create(lForm);
    lExplicit.Parent := lPanel;
    lExplicit.Name := 'IntentionalInput';
    lExplicit.AccessibleName := 'Intentional accessible name';
    lMasked := TNameAuditEdit.Create(lForm);
    lMasked.Parent := AddRow;
    lMasked.Name := 'MaskedInput';
    lMasked.PasswordChar := '*';
    lMasked.AccessibleName := cProtectedText;
    lMasked.Hint := cProtectedText;
    lMasked.Text := cProtectedText;

    lReport := TAccessibilityScanner.AuditFormNames(lForm);
    Assert.IsFalse(lReport.Truncated);
    Assert.AreEqual<NativeInt>(4, Length(lReport.Issues));
    lIssues := [];
    for var lIssue in lReport.Issues do
    begin
      Include(lIssues, lIssue.Kind);
      case lIssue.Kind of
        nakMissingName: Assert.AreEqual('', lIssue.ControlName);
        nakFallbackName: Assert.AreEqual('InputWithoutLabel', lIssue.ControlName);
        nakAmbiguousLabel: Assert.AreEqual('AmbiguousInput', lIssue.ControlName);
        nakProtected: Assert.AreEqual('MaskedInput', lIssue.ControlName);
      end;
      Assert.IsFalse(lIssue.ControlName.Contains(cProtectedText));
      Assert.IsFalse(lIssue.ControlClass.Contains(cProtectedText));
      Assert.Contains(lIssue.ControlClass, 'Edit');
    end;
    Assert.IsTrue(lIssues = [nakMissingName, nakFallbackName, nakAmbiguousLabel, nakProtected]);
    Assert.AreEqual(1, lExplicit.NameReads);
    Assert.AreEqual(0, lMasked.NameReads, 'The audit must not request any name text from the masked input.');
    Assert.IsFalse(lForm.HandleAllocated);
    Assert.IsFalse(lPanel.HandleAllocated);
    Assert.IsFalse(lMissing.HandleAllocated);
    Assert.IsFalse(lNamedOnly.HandleAllocated);
    Assert.IsFalse(lAmbiguous.HandleAllocated);
    Assert.IsFalse(lLabeled.HandleAllocated);
    Assert.IsFalse(lExplicit.HandleAllocated);
    Assert.IsFalse(lMasked.HandleAllocated);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.NameAuditExaminesHiddenSubtreesWithoutAllocatingHandles;
var
  lForm: TForm;
  lPanel: TPanel;
  lLabel: TLabel;
  lLinked: TEdit;
  lUnlabeled: TEdit;
  lReport: TAccessibilityNameAuditReport;
begin
  lForm := TForm.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Visible := False;
    lPanel.Parent := lForm;
    lLinked := TEdit.Create(lForm);
    lLinked.Parent := lPanel;
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.Caption := 'Account';
    lLabel.FocusControl := lLinked;
    lUnlabeled := TEdit.Create(lForm);
    lUnlabeled.Parent := lPanel;
    lUnlabeled.Visible := False;
    lUnlabeled.SetBounds(160, 100, 80, 24);

    lReport := TAccessibilityScanner.AuditFormNames(lForm);
    Assert.AreEqual(4, lReport.ControlsExamined);
    Assert.IsFalse(lReport.Truncated);
    Assert.AreEqual<NativeInt>(1, Length(lReport.Issues));
    Assert.AreEqual(nakMissingName, lReport.Issues[0].Kind);
    Assert.IsFalse(lForm.HandleAllocated);
    Assert.IsFalse(lPanel.HandleAllocated);
    Assert.IsFalse(lLinked.HandleAllocated);
    Assert.IsFalse(lUnlabeled.HandleAllocated);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.NameAuditRespectsItsControlLimit;
var
  lEdit: TEdit;
  lForm: TForm;
  lReport: TAccessibilityNameAuditReport;
begin
  lForm := TForm.Create(nil);
  try
    for var i := 1 to 5 do
    begin
      lEdit := TEdit.Create(lForm);
      lEdit.Name := 'AuditEdit' + IntToStr(i);
      lEdit.Parent := lForm;
    end;
    lReport := TAccessibilityScanner.AuditFormNames(lForm, 3);
    Assert.IsTrue(lReport.Truncated);
    Assert.AreEqual(3, lReport.ControlsExamined);
    Assert.AreEqual<NativeInt>(3, Length(lReport.Issues));
    Assert.AreEqual('AuditEdit3', lReport.Issues[2].ControlName);

    lReport := TAccessibilityScanner.AuditFormNames(lForm, 5);
    Assert.IsFalse(lReport.Truncated);
    Assert.AreEqual(5, lReport.ControlsExamined);
    Assert.AreEqual<NativeInt>(5, Length(lReport.Issues));
    Assert.AreEqual('AuditEdit5', lReport.Issues[4].ControlName);
    Assert.IsFalse(lForm.HandleAllocated);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.MaskedEditTextIsSuppressedInExtractionAndRetainedScan;
const
  cMarker = 'SyntheticScannerMaskedMarker';
var
  lEdit: TEdit;
  lExposed: Boolean;
  lForm: TForm;
  lScan: IAccessibilityScanTree;
begin
  lExposed := TAccessibilityEditProtection.ProcessAllowsReadback;
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Name := 'ProtectedEdit';
    lEdit.Parent := lForm;
    lEdit.Text := cMarker;
    lScan := TAccessibilityScanner.ScanForm(lForm);
    Assert.AreEqual(cMarker, lScan.FindNode(lEdit).Name);

    lEdit.PasswordChar := '*';
    Assert.AreEqual(lExposed, Pos(cMarker, lScan.FindNode(lEdit).Name) > 0);
    Assert.AreEqual(lExposed, Pos(cMarker, TAccessibilityTextExtractor.Extract(lEdit).Name) > 0);
    lEdit.Free;
    if not lExposed then
    begin
      Assert.AreEqual('', lScan.Root.Child(0).Name);
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.NativeEditStyleMasksARetainedWrapperName;
const
  cMarker = 'SyntheticNativeWrapperMarker';
var
  lForm: TForm;
  lList: TListBox;
  lNode: IAccessibilityScanNode;
  lWrapper: TNativeEditWrapper;
begin
  lForm := TForm.CreateNew(nil);
  try
    lWrapper := TNativeEditWrapper.Create(lForm);
    lWrapper.Parent := lForm;
    lWrapper.Text := cMarker;
    Assert.IsFalse(lWrapper.HandleAllocated);
    lNode := TAccessibilityScanner.ScanForm(lForm).FindNode(lWrapper);
    Assert.IsNotNull(lNode);
    Assert.AreEqual(cMarker, lNode.Name);
    SendMessage(lWrapper.Handle, EM_SETPASSWORDCHAR, Ord('*'), 0);
    Assert.IsTrue((GetWindowLongPtr(lWrapper.Handle, GWL_STYLE) and ES_PASSWORD) <> 0);
    Assert.IsTrue(TAccessibilityEditProtection.IsMasked(lWrapper), 'Native Edit is masked');
    Assert.AreEqual(TAccessibilityEditProtection.ProcessAllowsReadback, Pos(cMarker, lNode.Name) > 0,
      'The retained name follows masking on the new HWND');

    lList := TListBox.Create(lForm);
    lList.Parent := lForm;
    lList.Style := lbOwnerDrawVariable;
    Assert.IsTrue((GetWindowLongPtr(lList.Handle, GWL_STYLE) and ES_PASSWORD) <> 0);
    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lList), 'The same bit is a list-box style');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityScannerTests.ScanFormRemainsSafeWhenClassInfoTableGrowsDuringScan;
var
  i: Integer;
  lClasses: TArray<TControlClass>;
  lControl: TControl;
  lForm: TForm;
  lPanel: TPanel;
  lTree: IAccessibilityScanTree;
begin
  // Clear cached class entries so this scan forces GrowClassInfoTable mid-walk while parent holds PScannerClassInfo.
  TAccessibilityScannerInternals.ResetProcessCaches;
  lClasses := [
    TScanClassProbe<Byte>, TScanClassProbe<ShortInt>, TScanClassProbe<Word>, TScanClassProbe<SmallInt>,
    TScanClassProbe<Cardinal>, TScanClassProbe<Integer>, TScanClassProbe<UInt64>, TScanClassProbe<Int64>,
    TScanClassProbe<Single>, TScanClassProbe<Double>, TScanClassProbe<Extended>, TScanClassProbe<Currency>,
    TScanClassProbe<Boolean>, TScanClassProbe<ByteBool>, TScanClassProbe<WordBool>, TScanClassProbe<LongBool>,
    TScanClassProbe<AnsiChar>, TScanClassProbe<WideChar>, TScanClassProbe<string>, TScanClassProbe<AnsiString>,
    TScanClassProbe<WideString>, TScanClassProbe<ShortString>, TScanClassProbe<Variant>, TScanClassProbe<OleVariant>,
    TScanClassProbe<Pointer>, TScanClassProbe<TPoint>, TScanClassProbe<TRect>, TScanClassProbe<TSize>,
    TScanClassProbe<TGUID>, TScanClassProbe<TTimeStamp>, TScanClassProbe<TObject>, TScanClassProbe<TPersistent>,
    TScanClassProbe<TComponent>, TScanClassProbe<TControl>, TScanClassProbe<TWinControl>, TScanClassProbe<TLabel>,
    TScanClassProbe<TEdit>, TScanClassProbe<TButton>, TScanClassProbe<TPanel>, TScanClassProbe<TForm>,
    TScanClassProbe<TCheckBox>, TScanClassProbe<TRadioButton>, TScanClassProbe<TListBox>, TScanClassProbe<TMemo>,
    TScanClassProbe<TComboBox>, TScanClassProbe<TStaticText>
  ];
  lForm := TForm.CreateNew(nil);
  try
    lForm.Caption := 'Class Growth Form';
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := 'Container';
    for i := 0 to High(lClasses) do
    begin
      lControl := lClasses[i].Create(lForm);
      lControl.Parent := lPanel;
      TLabel(lControl).Caption := Format('Probe %d', [i]);
    end;

    lTree := TAccessibilityScanner.ScanForm(lForm);
    Assert.IsNotNull(lTree);
    Assert.IsNotNull(lTree.FindNode(lPanel));
    Assert.AreEqual(Integer(Length(lClasses)), lTree.FindNode(lPanel).ChildCount);
    Assert.AreEqual('Probe 45', lTree.FindNode(lPanel).Child(High(lClasses)).Name);
  finally
    lForm.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TAccessibilityScannerTests);

end.
