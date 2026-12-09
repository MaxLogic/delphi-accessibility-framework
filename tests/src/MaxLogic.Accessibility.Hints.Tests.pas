unit MaxLogic.Accessibility.Hints.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('HintAccessibility')]
  TAccessibilityHintTests = class
  public
    // Drops the framework process caches a test filled, so the per-test leak monitor sees them released.
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ControlHintIsExposedAsHelpText;
    [Test]
    procedure DestroyedFormIsRemovedAndLaterFormReceivesHints;
    [Test]
    procedure ApplicationHintNotificationsAreChainedGatedAndDeduplicated;
    [Test]
    procedure BalloonHintTitleAndDescriptionAreRaisedTogether;
    [Test]
    procedure BalloonHintObjectTitleAndDescriptionAreRaisedTogether;
    [Test]
    procedure ManagerApplicationInstallInstallsHintNotifications;
    [Test]
    [Category('HintNotificationDelivery,ProviderThreading')]
    procedure ManagerVisibleHintUsesWindowBackedSender;
    [Test]
    [Category('HintAccessibility,FinalFollowups')]
    procedure ZeroCodeOleExceptionFailsHintSubscription;
    [TestCase('Normal notification', 'False,False')]
    [TestCase('Urgent notification', 'True,False')]
    [TestCase('Polite fallback', 'False,True')]
    [TestCase('Assertive fallback', 'True,True')]
    [Category('A11Y208,HintNotificationDelivery')]
    procedure ProgrammaticAnnouncementPublishesThroughInstalledForm(aUrgent, aFallback: Boolean);
    [Test]
    [Category('A11Y208,HintNotificationDelivery')]
    procedure ProgrammaticAnnouncementRejectsUnavailableContextAndEmptyText;
    [TestCase('NUL only', 'True,2,False')]
    [TestCase('Length limit', 'False,4096,True')]
    [TestCase('One above limit', 'False,4097,False')]
    [TestCase('One million characters', 'False,1000000,False')]
    [Category('A11Y208,HintNotificationDelivery')]
    procedure ProgrammaticAnnouncementValidatesText(aNul: Boolean; aLength: Integer; aExpected: Boolean);
    [TestCase('Ordinary failure', 'False,False')]
    [TestCase('Fallback failure', 'True,False')]
    [TestCase('Uninstall during notification', 'True,True')]
    [Category('A11Y208,HintNotificationDelivery')]
    procedure ProgrammaticAnnouncementStaysInsideItsEventBoundary(aUnavailable, aUninstall: Boolean);
    [Test]
    [Category('A11Y208,HintNotificationDelivery')]
    procedure ProgrammaticAnnouncementLogsLengthWithoutPayload;
    [TestCase('Manager, all cells', 'True,False')]
    [TestCase('Manager, clipped cells', 'True,True')]
    [TestCase('Standalone, all cells', 'False,False')]
    [TestCase('Standalone, clipped cells', 'False,True')]
    [Category('A11y219Hints')]
    procedure AdvGridPasswordCellHintFollowsProcessDisclosure(aManager, aLargeText: Boolean);
    [Test]
    [Category('HintNotificationDelivery')]
    procedure ManagerDeduplicatesActiveHintUntilTextChangesOrItIsCancelled;
    [Test]
    [Category('HintNotificationDelivery')]
    procedure ManagerReannouncesLabelHintAfterHintWindowHides;
    [Test]
    [Category('HintNotificationDelivery')]
    procedure ManagerBalloonHintUsesWindowBackedSender;
    [Test]
    [Category('HintNotificationDelivery,ProviderBoundaryFailures')]
    procedure BalloonListenerFailureStillForwardsTheInstalledWindowsHook;
    [Test]
    [Category('HintNotificationDelivery')]
    procedure ManagerAnnouncesInheritedLongHint;
    [Test]
    [Category('HintNotificationDelivery')]
    procedure UiAutomationClientReceivesFormHintNotification;
    [TestCase('Normal before install', 'False,False,False')]
    [TestCase('Urgent before install', 'True,False,False')]
    [TestCase('Normal after install', 'False,True,False')]
    [TestCase('Urgent after install', 'True,True,False')]
    [TestCase('Polite missing export', 'False,False,True')]
    [TestCase('Assertive missing export', 'True,True,True')]
    [Category('A11Y208,HintNotificationDelivery')]
    procedure UiAutomationClientReceivesProgrammaticAnnouncement(aUrgent, aInstallFirst, aFallback: Boolean);
    [Test]
    [Category('HintNotificationDelivery')]
    procedure DemoBalloonInvokeShowsOneNotificationAndUpdatesStatus;
    [Test]
    procedure HintNotificationsWithoutUiaClientsSkipTextPreparationAndEventBatches;
    [Test]
    procedure ManagerApplicationInstallObservesControlBalloonHintsOnMouseEnter;
    [Test]
    procedure ManagerApplicationInstallUsesFinalControlHintAfterMouseEnterMutation;
    [Test]
    procedure BalloonDescriptionSuppressionIsOneShot;
    [Test]
    procedure FormInstallObservesControlBalloonHintsOnMouseEnter;
    [Test]
    procedure FormInstallUsesFinalControlHintAfterMouseEnterMutation;
    [Test]
    procedure FormInstallDoesNotHookApplicationHintEvents;
    [Test]
    procedure ManagerBalloonHintMouseEnterMatchesVclTitleOnlyParsing;
    [Test]
    procedure ManagerBalloonHintMouseEnterIgnoresEmptyControlHint;
    [Test]
    procedure ManagerBalloonHintIsNotAlsoAnnouncedAsATooltip;
    [Test]
    procedure PreviousApplicationHintHandlerCanUninstallManager;
    [Test]
    procedure PreviousApplicationShowHintHandlerCanUninstallManager;
    [Test]
    procedure RepeatedObserveDoesNotRefreshExistingFormTrees;
    [Test]
    procedure DynamicControlBurstHooksEveryControlWithoutFullTreeRefresh;
    [Test]
    procedure ObserverIndexUsesPointerIdentity;
    [Test]
    procedure UninstallDuringObservedMouseEnterDoesNotReadFreedHook;
    [Test]
    procedure VisibleHintShortPartAfterLongPartIsSuppressed;
  end;

implementation

uses
  System.Classes, System.Diagnostics, System.Generics.Collections, System.IOUtils, System.JSON, System.SysUtils,
  System.Types, System.Variants, System.Win.ComObj,
  Winapi.Messages, Winapi.oleacc, Winapi.Windows,
  Vcl.Controls, Vcl.ExtCtrls, Vcl.Forms, Vcl.StdCtrls,
  AdvGrid, AdvObj, DUnitX.Assert,
  AccessibilityDemoMainForm, MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.HintNotificationListener,
  MaxLogic.Accessibility.Hints, MaxLogic.Accessibility.Manager,
  MaxLogic.Accessibility.ProviderCore,
  MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.TestProcessState, MaxLogic.Accessibility.UIAutomationCore,
  MaxLogic.Accessibility.UiaClientHarness, MaxLogic.Accessibility.VclAdapters;

const
  cT117SampleCount = 1000;
  cT117WarmupCount = 20;

type
  // The fake records window identity, payload and event counts before UI Automation.
  IHintTestUiaApi = interface(IAccessibilityUiaApi)
    ['{1F838FC9-92DE-42A2-8929-CFE9F4F3EBDA}']
    function LastDisplayString: string;
    function LastNotificationProcessing: NotificationProcessing;
    function LastProviderOptions: ProviderOptions;
    function LastNotificationWindow: HWND;
    function LastNotificationWindowType: TVarType;
    function LastHostWindow: HWND;
    function NotificationCalls: Integer;
    procedure SetClientsAreListening(aValue: Boolean);
    procedure FailNextNotification;
    function AnnouncementActivityId: string;
    function AnnouncementRegion: IRawElementProviderSimple;
    function LiveRegionCalls: Integer;
    procedure SetAnnouncementResults(aNotification, aFallback: HResult; aUninstall: Boolean = False);
    procedure RaiseNextAnnouncementException;
  end;

  THintTestUiaApi = class(TInterfacedObject, IHintTestUiaApi)
  private
    fClientsAreListening: Boolean;
    fFailNextNotification: Boolean;
    fLastDisplayString: string;
    fLastNotificationProcessing: NotificationProcessing;
    fLastProviderOptions: ProviderOptions;
    fLastNotificationWindow: HWND;
    fLastNotificationWindowType: TVarType;
    fLastHostWindow: HWND;
    fNotificationCalls: Integer;
    fObservedActivityId: WideString;
    fAnnouncementActivityId: string;
    fAnnouncementRegion: IRawElementProviderSimple;
    fLiveRegionCalls: Integer;
    fNotificationResult: HResult;
    fFallbackResult: HResult;
    fUninstallDuringNotification: Boolean;
    fRaiseAnnouncementException: Boolean;
  public
    constructor Create(const aObservedActivityId: WideString = '');
    function ClientsAreListening: Boolean;
    function DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
    procedure FailNextNotification;
    function HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
    function LastDisplayString: string;
    function LastNotificationProcessing: NotificationProcessing;
    function LastProviderOptions: ProviderOptions;
    function LastNotificationWindow: HWND;
    function LastNotificationWindowType: TVarType;
    function LastHostWindow: HWND;
    function NotificationCalls: Integer;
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
    procedure SetClientsAreListening(aValue: Boolean);
    function AnnouncementActivityId: string;
    function AnnouncementRegion: IRawElementProviderSimple;
    function LiveRegionCalls: Integer;
    procedure SetAnnouncementResults(aNotification, aFallback: HResult; aUninstall: Boolean = False);
    procedure RaiseNextAnnouncementException;
  end;

  // Forwards to UI Automation and keeps every notification and live-region sender it raised, so the test can release
  // them before it ends.
  IEventSenderRecordingApi = interface(IAccessibilityUiaApi)
    ['{F1416DFA-096F-4776-99B5-4E3F7EC77644}']
    function ReleaseEventSenders: Integer;
  end;

  TEventSenderRecordingApi = class(TInterfacedObject, IAccessibilityUiaApi, IEventSenderRecordingApi)
  private
    fNotificationExportMissing: Boolean;
    // Each sender is kept twice: the interface keeps it alive, the object reference reads its count without adding one.
    fSenderObjects: TList<TObject>;
    fSenders: TList<IRawElementProviderSimple>;
    procedure RecordSender(const aSender: IRawElementProviderSimple);
    function UnreleasedSenderCount: Integer;
  public
    constructor Create(aNotificationExportMissing: Boolean);
    destructor Destroy; override;
    function ReleaseEventSenders: Integer;
    function ClientsAreListening: Boolean;
    function DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
    function HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
    function RaiseAutomationEvent(const aProvider: IRawElementProviderSimple; aEventId: EVENTID): HRESULT;
    function RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID;
      const aOldValue, aNewValue: OleVariant): HRESULT;
    function RaiseNotification(const aProvider: IRawElementProviderSimple; aNotificationKind: NotificationKind;
      aNotificationProcessing: NotificationProcessing; const aDisplayString, aActivityId: WideString): HRESULT;
    function RaiseStructureChanged(const aProvider: IRawElementProviderSimple; aStructureChangeType: StructureChangeType;
      const aRuntimeId: TArray<Integer>): HRESULT;
    function ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
      const aProvider: IRawElementProviderSimple): LRESULT;
  end;

  THintChainProbe = class
  private
    fCalls: Integer;
  public
    procedure HandleHint(aSender: TObject);
    property Calls: Integer read fCalls;
  end;

  THintMutationProbe = class
  private
    fNewHint: string;
  public
    constructor Create(const aNewHint: string);
    procedure HandleMouseEnter(aSender: TObject);
  end;

  THintUninstallProbe = class(TComponent)
  private
    fController: TComponent;
    fControllerFreed: Boolean;
    fControllerFreedDuringHandler: Boolean;
    fHintCalls: Integer;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    procedure HandleHint(aSender: TObject);
    procedure HandleMouseEnter(aSender: TObject);
    procedure HandleShowHint(var aHintStr: string; var aCanShow: Boolean;
      var aHintInfo: Vcl.Controls.THintInfo);
    procedure WatchController(aController: TComponent);
    property ControllerFreed: Boolean read fControllerFreed;
    property ControllerFreedDuringHandler: Boolean read fControllerFreedDuringHandler;
    property HintCalls: Integer read fHintCalls;
  end;

  TEqualHintTestForm = class(TForm)
  public
    function Equals(aObject: TObject): Boolean; override;
    function GetHashCode: Integer; override;
  end;

  THintTestWinControl = class(TWinControl);

threadvar
  gBalloonShowForwarded: Boolean;
  gWatchedBalloon: TBalloonHint;

function RecordBalloonShow(aCode: Integer; aWParam: WPARAM; aLParam: LPARAM): LRESULT; stdcall;
var
  lControl: TWinControl;
  lMessage: PCWPRetStruct;
begin
  if (aCode = HC_ACTION) and (gWatchedBalloon <> nil) then
  begin
    lMessage := PCWPRetStruct(aLParam);
    if (lMessage.message = WM_WINDOWPOSCHANGED) and
      ((PWindowPos(lMessage.lParam).flags and SWP_SHOWWINDOW) <> 0) then
    begin
      lControl := FindControl(lMessage.hwnd);
      if (lControl is TCustomHintWindow) and (TCustomHintWindow(lControl).HintParent = gWatchedBalloon) then
      begin
        gBalloonShowForwarded := True;
      end;
    end;
  end;
  Result := CallNextHookEx(0, aCode, aWParam, aLParam);
end;

function HintHookArtifactFileName: string;
var
  lRunsDir: string;
begin
  lRunsDir := TPath.Combine(TPath.Combine(GetCurrentDir, '.agents'), 'runs');
  ForceDirectories(lRunsDir);
  Result := TPath.Combine(lRunsDir, 't117-hint-hook-current.json');
end;

function HintHookMillisecondsFromTicks(aTicks: Int64): Double;
begin
  Result := (aTicks * 1000.0) / TStopwatch.Frequency;
end;

function HintHookNearestRankIndex(aSampleCount: Integer; aPercentile: Integer): Integer;
begin
  Result := (((aSampleCount * aPercentile) + 99) div 100) - 1;
end;

procedure WriteHintHookArtifact(const aSamples: TArray<Int64>; aHookCount: Integer; aRefreshCount: Integer);
{$IFDEF RELEASE}
const
  cBuildConfiguration = 'Release';
{$ELSE}
const
  cBuildConfiguration = 'Debug';
{$ENDIF}
var
  lJson: TJSONObject;
  lMaximumIndex: Integer;
  lMedianIndex: Integer;
  lP95Index: Integer;
  lP99Index: Integer;
begin
  lMaximumIndex := Pred(Length(aSamples));
  lMedianIndex := HintHookNearestRankIndex(Length(aSamples), 50);
  lP95Index := HintHookNearestRankIndex(Length(aSamples), 95);
  lP99Index := HintHookNearestRankIndex(Length(aSamples), 99);
  lJson := TJSONObject.Create;
  try
    lJson.AddPair('task', 'T-117');
    lJson.AddPair('scenario', 'dynamic-hint-hook-insertion');
    lJson.AddPair('buildConfiguration', cBuildConfiguration);
    lJson.AddPair('diagnosticsState', 'disabled');
    lJson.AddPair('warmupCount', TJSONNumber.Create(cT117WarmupCount));
    lJson.AddPair('sampleCount', TJSONNumber.Create(cT117SampleCount));
    lJson.AddPair('totalControlCount', TJSONNumber.Create(cT117WarmupCount + cT117SampleCount));
    lJson.AddPair('stopwatchFrequency', TJSONNumber.Create(TStopwatch.Frequency));
    lJson.AddPair('medianTicks', TJSONNumber.Create(aSamples[lMedianIndex]));
    lJson.AddPair('p95Ticks', TJSONNumber.Create(aSamples[lP95Index]));
    lJson.AddPair('p99Ticks', TJSONNumber.Create(aSamples[lP99Index]));
    lJson.AddPair('maximumTicks', TJSONNumber.Create(aSamples[lMaximumIndex]));
    lJson.AddPair('medianMs', TJSONNumber.Create(HintHookMillisecondsFromTicks(aSamples[lMedianIndex])));
    lJson.AddPair('p95Ms', TJSONNumber.Create(HintHookMillisecondsFromTicks(aSamples[lP95Index])));
    lJson.AddPair('p99Ms', TJSONNumber.Create(HintHookMillisecondsFromTicks(aSamples[lP99Index])));
    lJson.AddPair('maximumMs', TJSONNumber.Create(HintHookMillisecondsFromTicks(aSamples[lMaximumIndex])));
    lJson.AddPair('hookCount', TJSONNumber.Create(aHookCount));
    lJson.AddPair('fullTreeRefreshCount', TJSONNumber.Create(aRefreshCount));
    TFile.WriteAllText(HintHookArtifactFileName, lJson.ToJSON, TEncoding.UTF8);
  finally
    lJson.Free;
  end;
end;

procedure RunDynamicHintHookBurst(aController: TAccessibilityHintController; aForm: TForm;
  const aApi: IHintTestUiaApi; aBalloonHint: TBalloonHint);
var
  lControl: THintTestWinControl;
  lHookCount: Integer;
  lRefreshCount: Integer;
  lSamples: TArray<Int64>;
  lStopwatch: TStopwatch;
begin
  SetLength(lSamples, cT117SampleCount);
  aForm.DisableAlign;
  try
    for var i := 0 to Pred(cT117WarmupCount + cT117SampleCount) do
    begin
      lControl := THintTestWinControl.Create(aForm);
      if i < cT117WarmupCount then
      begin
        lControl.Parent := aForm;
      end else begin
        lStopwatch := TStopwatch.StartNew;
        lControl.Parent := aForm;
        lSamples[i - cT117WarmupCount] := lStopwatch.ElapsedTicks;
      end;
    end;
  finally
    aForm.EnableAlign;
  end;

  lControl := THintTestWinControl(aForm.Controls[Pred(aForm.ControlCount)]);
  lControl.Hint := 'Last control|Last description';
  lControl.CustomHint := aBalloonHint;
  lControl.ShowHint := True;
  lControl.Perform(CM_MOUSEENTER, 0, 0);

  lHookCount := TAccessibilityHintControllerInternals.ObserverHookCount(aController);
  lRefreshCount := TAccessibilityHintControllerInternals.ObserverRefreshCount(aController);
  TArray.Sort<Int64>(lSamples);
  WriteHintHookArtifact(lSamples, lHookCount, lRefreshCount);

  Assert.AreEqual(1, aApi.NotificationCalls, 'A dynamically inserted windowed control must have a working hint hook.');
  Assert.AreEqual(Succ(cT117WarmupCount + cT117SampleCount), lHookCount,
    'The form and every dynamically inserted windowed control must have exactly one hint hook.');
  Assert.AreEqual(1, lRefreshCount, 'Dynamic insertions must not rescan the complete growing form tree.');
  Assert.IsTrue(TFile.Exists(HintHookArtifactFileName), 'Hint-hook latency artifact was not written.');
end;

function TEqualHintTestForm.Equals(aObject: TObject): Boolean;
begin
  Result := aObject is TEqualHintTestForm;
end;

function TEqualHintTestForm.GetHashCode: Integer;
begin
  Result := 42;
end;

procedure CreateObservedHintForms(aController: TAccessibilityHintController; aForms: TObjectList<TForm>;
  aCount: Integer);
var
  i: Integer;
begin
  i := 0;
  while i < aCount do
  begin
    aForms.Add(TForm.Create(nil));
    aController.ObserveForm(aForms[Pred(aForms.Count)]);
    Inc(i);
  end;
end;

procedure RepeatObserveForm(aController: TAccessibilityHintController; aForm: TCustomForm; aCount: Integer);
var
  i: Integer;
begin
  i := 0;
  while i < aCount do
  begin
    aController.ObserveForm(aForm);
    Inc(i);
  end;
end;

constructor THintTestUiaApi.Create(const aObservedActivityId: WideString);
begin
  inherited Create;
  fObservedActivityId := aObservedActivityId;
end;

function THintTestUiaApi.ClientsAreListening: Boolean;
begin
  Result := fClientsAreListening;
end;

function THintTestUiaApi.DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
begin
  Result := S_OK;
end;

function THintTestUiaApi.HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
begin
  fLastHostWindow := aHwnd;
  aProvider := nil;
  Result := S_FALSE;
end;

procedure THintTestUiaApi.FailNextNotification;
begin
  fFailNextNotification := True;
end;

function THintTestUiaApi.LastDisplayString: string;
begin
  Result := fLastDisplayString;
end;

function THintTestUiaApi.LastNotificationProcessing: NotificationProcessing;
begin
  Result := fLastNotificationProcessing;
end;

function THintTestUiaApi.LastProviderOptions: ProviderOptions;
begin
  Result := fLastProviderOptions;
end;

function THintTestUiaApi.LastNotificationWindow: HWND;
begin
  Result := fLastNotificationWindow;
end;

function THintTestUiaApi.LastNotificationWindowType: TVarType;
begin
  Result := fLastNotificationWindowType;
end;

function THintTestUiaApi.LastHostWindow: HWND;
begin
  Result := fLastHostWindow;
end;

function THintTestUiaApi.NotificationCalls: Integer;
begin
  Result := fNotificationCalls;
end;

function THintTestUiaApi.RaiseAutomationEvent(const aProvider: IRawElementProviderSimple;
  aEventId: EVENTID): HRESULT;
begin
  if aEventId = UIA_LiveRegionChangedEventId then
  begin
    Inc(fLiveRegionCalls);
    fAnnouncementRegion := aProvider;
    Exit(fFallbackResult);
  end;
  Result := S_OK;
end;

function THintTestUiaApi.AnnouncementActivityId: string;
begin
  Result := fAnnouncementActivityId;
end;

function THintTestUiaApi.AnnouncementRegion: IRawElementProviderSimple;
begin
  Result := fAnnouncementRegion;
end;

function THintTestUiaApi.LiveRegionCalls: Integer;
begin
  Result := fLiveRegionCalls;
end;

procedure THintTestUiaApi.SetAnnouncementResults(aNotification, aFallback: HResult; aUninstall: Boolean);
begin
  fAnnouncementRegion := nil;
  fNotificationResult := aNotification;
  fFallbackResult := aFallback;
  fUninstallDuringNotification := aUninstall;
end;

procedure THintTestUiaApi.RaiseNextAnnouncementException;
begin
  fRaiseAnnouncementException := True;
end;

function THintTestUiaApi.RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple;
  aPropertyId: PROPERTYID; const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
begin
  Result := S_OK;
end;

function THintTestUiaApi.RaiseNotification(const aProvider: IRawElementProviderSimple;
  aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
  const aActivityId: WideString): HRESULT;
var
  lHostProvider: IRawElementProviderSimple;
  lNativeHandle: OleVariant;
begin
  if (fObservedActivityId <> '') and (aActivityId <> fObservedActivityId) then
  begin
    Exit(S_OK);
  end;

  Inc(fNotificationCalls);
  if fFailNextNotification then
  begin
    fFailNextNotification := False;
    raise EInvalidOperation.Create('Synthetic balloon listener failure.');
  end;
  if fRaiseAnnouncementException then
  begin
    fRaiseAnnouncementException := False;
    raise EInvalidOperation.Create(aDisplayString);
  end;
  fAnnouncementActivityId := aActivityId;
  fLastDisplayString := aDisplayString;
  fLastNotificationProcessing := aNotificationProcessing;
  aProvider.Get_ProviderOptions(fLastProviderOptions);
  fLastHostWindow := 0;
  fLastNotificationWindow := 0;
  fLastNotificationWindowType := varEmpty;
  if (aProvider.GetPropertyValue(UIA_NativeWindowHandlePropertyId, lNativeHandle) = S_OK) and
    not VarIsEmpty(lNativeHandle) then
  begin
    fLastNotificationWindow := HWND(NativeInt(lNativeHandle));
    fLastNotificationWindowType := VarType(lNativeHandle);
  end;
  aProvider.Get_HostRawElementProvider(lHostProvider);
  if fUninstallDuringNotification then
  begin
    TAccessibilityManager.Uninstall;
  end;
  Result := fNotificationResult;
end;

function THintTestUiaApi.RaiseStructureChanged(const aProvider: IRawElementProviderSimple;
  aStructureChangeType: StructureChangeType; const aRuntimeId: TArray<Integer>): HRESULT;
begin
  Result := S_OK;
end;

function THintTestUiaApi.ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple): LRESULT;
begin
  Result := 0;
end;

procedure THintTestUiaApi.SetClientsAreListening(aValue: Boolean);
begin
  fClientsAreListening := aValue;
end;

procedure THintChainProbe.HandleHint(aSender: TObject);
begin
  Inc(fCalls);
end;

constructor THintMutationProbe.Create(const aNewHint: string);
begin
  inherited Create;
  fNewHint := aNewHint;
end;

procedure THintMutationProbe.HandleMouseEnter(aSender: TObject);
begin
  if aSender is TControl then
  begin
    TControl(aSender).Hint := fNewHint;
  end;
end;

procedure THintUninstallProbe.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited;
  if (aOperation = opRemove) and (aComponent = fController) then
  begin
    fControllerFreed := True;
    fController := nil;
  end;
end;

procedure THintUninstallProbe.WatchController(aController: TComponent);
begin
  fController := aController;
  aController.FreeNotification(Self);
end;

procedure THintUninstallProbe.HandleHint(aSender: TObject);
begin
  Inc(fHintCalls);
  TAccessibilityManager.Uninstall;
  fControllerFreedDuringHandler := fControllerFreed;
end;

procedure THintUninstallProbe.HandleMouseEnter(aSender: TObject);
begin
  TAccessibilityManager.Uninstall;
end;

procedure THintUninstallProbe.HandleShowHint(var aHintStr: string; var aCanShow: Boolean;
  var aHintInfo: Vcl.Controls.THintInfo);
begin
  TAccessibilityManager.Uninstall;
  // The previous callback may invalidate the original target while uninstalling.
  // Make any post-uninstall use of that callback data fail deterministically.
  aHintInfo.HintControl := TControl(Pointer(1));
end;

function FirstChildProvider(const aProvider: IAccessibilityProviderNode): IRawElementProviderSimple;
var
  lFragment: IRawElementProviderFragment;
begin
  lFragment := nil;
  Result := nil;
  Assert.AreEqual(S_OK, aProvider.FragmentProvider.Navigate(NavigateDirection_FirstChild, lFragment));
  Assert.IsNotNull(lFragment);
  Assert.IsTrue(Supports(lFragment, IRawElementProviderSimple, Result));
end;

procedure TAccessibilityHintTests.TearDown;
begin
  TAccessibilityTestProcessState.ReleaseCaches;
end;

procedure TAccessibilityHintTests.ControlHintIsExposedAsHelpText;
var
  lChildProvider: IRawElementProviderSimple;
  lForm: TForm;
  lLabel: TLabel;
  lProvider: IAccessibilityProviderNode;
  lStatus: HRESULT;
  lValue: OleVariant;
begin
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := '&Name';
    lLabel.Hint := 'Short hint|Long help text';
    lLabel.Parent := lForm;

    lProvider := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    lChildProvider := FirstChildProvider(lProvider);

    lStatus := lChildProvider.GetPropertyValue(UIA_HelpTextPropertyId, lValue);
    Assert.AreEqual(S_OK, lStatus);
    Assert.AreEqual('Long help text', string(lValue));
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.DestroyedFormIsRemovedAndLaterFormReceivesHints;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lController: TAccessibilityHintController;
  lFirstForm: TForm;
  lLaterForm: TForm;
  lPanel: TPanel;
  lProvider: IAccessibilityProviderNode;
begin
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lProvider := TAccessibilityProviderFactory.CreateRoot([710], 0, lApi);
  lController := TAccessibilityHintController.Create(nil, lProvider, lApi);
  lBalloonHint := TBalloonHint.Create(nil);
  lFirstForm := TForm.Create(nil);
  lLaterForm := nil;
  try
    lController.ObserveForm(lFirstForm);
    Assert.AreEqual(1, TAccessibilityHintControllerInternals.ObserverCount(lController));
    lFirstForm.Free;
    lFirstForm := nil;
    Assert.AreEqual(0, TAccessibilityHintControllerInternals.ObserverCount(lController),
      'Destroying a form must remove its hint observer from the index.');

    lLaterForm := TForm.Create(nil);
    lPanel := TPanel.Create(lLaterForm);
    lPanel.Hint := 'Later title|Later description';
    lPanel.CustomHint := lBalloonHint;
    lPanel.ShowHint := True;
    lPanel.Parent := lLaterForm;
    lController.ObserveForm(lLaterForm);
    lPanel.Perform(CM_MOUSEENTER, 0, 0);

    Assert.AreEqual(1, TAccessibilityHintControllerInternals.ObserverCount(lController));
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Later title: Later description', lApi.LastDisplayString);
  finally
    lController.Free;
    lFirstForm.Free;
    lLaterForm.Free;
    lBalloonHint.Free;
  end;
end;

procedure TAccessibilityHintTests.ApplicationHintNotificationsAreChainedGatedAndDeduplicated;
var
  lApi: IHintTestUiaApi;
  lController: TAccessibilityHintController;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lProbe: THintChainProbe;
  lProvider: IAccessibilityProviderNode;
begin
  lOriginalHint := Application.OnHint;
  lOriginalHintText := Application.Hint;
  lProbe := THintChainProbe.Create;
  lApi := THintTestUiaApi.Create;
  lProvider := TAccessibilityProviderFactory.CreateRoot([700], 0, lApi);
  try
    Application.OnHint := lProbe.HandleHint;
    lController := TAccessibilityHintController.Create(Application, lProvider, lApi);
    try
      Application.Hint := 'Muted short|Muted long';
      Assert.AreEqual(1, lProbe.Calls);
      Assert.AreEqual(0, lApi.NotificationCalls);

      lApi.SetClientsAreListening(True);
      Application.Hint := 'Short hint|Long help text';
      lController.NotifyVisibleHint('Short hint|Long help text');

      Assert.AreEqual(2, lProbe.Calls);
      Assert.AreEqual(1, lApi.NotificationCalls);
      Assert.AreEqual('Long help text', lApi.LastDisplayString);
      Assert.AreEqual(NotificationProcessing_MostRecent, lApi.LastNotificationProcessing);
    finally
      lController.Free;
    end;
  finally
    Application.OnHint := lOriginalHint;
    Application.Hint := lOriginalHintText;
    lProbe.Free;
  end;
end;

procedure TAccessibilityHintTests.BalloonHintTitleAndDescriptionAreRaisedTogether;
var
  lApi: IHintTestUiaApi;
  lController: TAccessibilityHintController;
  lProvider: IAccessibilityProviderNode;
begin
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lProvider := TAccessibilityProviderFactory.CreateRoot([701], 0, lApi);
  lController := TAccessibilityHintController.Create(nil, lProvider, lApi);
  try
    lController.NotifyBalloonHint('Upload complete', '5 files were processed');

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Upload complete: 5 files were processed', lApi.LastDisplayString);
  finally
    lController.Free;
  end;
end;

procedure TAccessibilityHintTests.BalloonHintObjectTitleAndDescriptionAreRaisedTogether;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lController: TAccessibilityHintController;
  lProvider: IAccessibilityProviderNode;
begin
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lBalloonHint := TBalloonHint.Create(nil);
  lProvider := TAccessibilityProviderFactory.CreateRoot([702], 0, lApi);
  lController := TAccessibilityHintController.Create(nil, lProvider, lApi);
  try
    lBalloonHint.Title := 'Upload complete';
    lBalloonHint.Description := '5 files were processed';

    lController.NotifyBalloonHint(lBalloonHint);

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Upload complete: 5 files were processed', lApi.LastDisplayString);
  finally
    lController.Free;
    lBalloonHint.Free;
  end;
end;

procedure InvokeApplicationShowHint(aControl: TControl; const aText: string; aCanShow: Boolean);
var
  lCanShow: Boolean;
  lHintInfo: Vcl.Controls.THintInfo;
  lText: string;
  lShowHint: TShowHintEvent;
begin
  lCanShow := aCanShow;
  lText := aText;
  lHintInfo := Default(Vcl.Controls.THintInfo);
  lHintInfo.HintControl := aControl;
  lShowHint := Application.OnShowHint;
  lShowHint(lText, lCanShow, lHintInfo);
  Assert.AreEqual(aCanShow, lCanShow, 'The notification must preserve the VCL show decision.');
  Assert.AreEqual(aText, lText, 'The notification must preserve the visible VCL hint text.');
end;

procedure TAccessibilityHintTests.ManagerApplicationInstallInstallsHintNotifications;
var
  lApi: IHintTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Hint := 'Manager short|Manager long';
    lLabel.ShowHint := True;
    Application.OnHint := nil;
    Application.Hint := '';
    Application.OnHint := lOriginalHint;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);

    TAccessibilityManager.Install(Application);
    lForm.HandleNeeded;
    Application.Hint := 'Manager short|Manager long';
    Assert.AreEqual(0, lApi.NotificationCalls, 'VCL status text alone is not a shown hint.');

    InvokeApplicationShowHint(lLabel, 'Manager short', True);
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Manager long', lApi.LastDisplayString);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.AdvGridPasswordCellHintFollowsProcessDisclosure(aManager, aLargeText: Boolean);
const
  cCellText = 'Synthetic password cell text longer than the column';
var
  lApi: IHintTestUiaApi;
  lController: TAccessibilityHintController;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lProvider: IAccessibilityProviderNode;

  procedure ShowCellHint(aCol: Integer);
  var
    lCanShow: Boolean;
    lHintInfo: Vcl.Controls.THintInfo;
    lHintText: string;
    lRect: TRect;
  begin
    lRect := lGrid.CellRect(aCol, 1);
    lHintInfo := Default(Vcl.Controls.THintInfo);
    lHintInfo.HintControl := lGrid;
    lHintInfo.CursorPos := lRect.CenterPoint;
    lCanShow := lGrid.Perform(CM_HINTSHOW, 0, LPARAM(@lHintInfo)) = 0;
    Assert.IsTrue(lCanShow);
    Assert.AreEqual(cCellText, lHintInfo.HintStr, 'TMS must supply the actual cell hint.');
    lHintText := lHintInfo.HintStr;
    Application.OnShowHint(lHintText, lCanShow, lHintInfo);
  end;

begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lController := nil;
  lForm := TForm.Create(nil);
  try
    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.Align := alClient;
    lGrid.ShowHint := True;
    lGrid.HintShowCells := not aLargeText;
    lGrid.HintShowLargeText := aLargeText;
    lGrid.ColCount := 3;
    lGrid.ColWidths[1] := 24;
    lGrid.Cells[1, 1] := cCellText;
    lGrid.HandleNeeded;
    if aManager then
    begin
      TAccessibilityManagerInternals.SetUiaApi(lApi);
      TAccessibilityManager.Install(Application);
    end else begin
      lProvider := TAccessibilityProviderFactory.CreateRoot([219], 0, lApi);
      lController := TAccessibilityHintController.Create(Application, lProvider, lApi);
    end;

    lGrid.DefaultEditor := edPassword;
    ShowCellHint(1);
    if TAccessibilityEditProtection.ProcessAllowsReadback then
    begin
      Assert.AreEqual(1, lApi.NotificationCalls);
      Assert.AreEqual(cCellText, lApi.LastDisplayString);
    end else begin
      Assert.AreEqual(0, lApi.NotificationCalls, 'A password cell must not supply an announcement.');
      lGrid.DefaultEditor := edNormal;
      ShowCellHint(1);
      Assert.AreEqual(1, lApi.NotificationCalls, 'An ordinary cell must still announce.');
      Assert.AreEqual(cCellText, lApi.LastDisplayString);
    end;
  finally
    lController.Free;
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure AssertHintUsesOwningWindow(aForm: TForm; const aApi: IHintTestUiaApi);
begin
  Assert.AreEqual<Integer>(varInteger, aApi.LastNotificationWindowType, 'UIA NativeWindowHandle must be VT_I4.');
  Assert.AreEqual<HWND>(aForm.Handle, aApi.LastNotificationWindow,
    'The hint sender must expose the owning form HWND.');
  Assert.AreEqual<HWND>(aForm.Handle, aApi.LastHostWindow,
    'The hint sender must obtain its UIA host from the owning form HWND.');
end;

procedure TAccessibilityHintTests.ManagerVisibleHintUsesWindowBackedSender;
var
  lApi: IHintTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Hint := 'Short review|Long review';
    lLabel.ShowHint := True;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(Application);
    lForm.HandleNeeded;
    InvokeApplicationShowHint(lLabel, 'Short review', True);

    Assert.AreEqual(1, lApi.NotificationCalls);
    AssertHintUsesOwningWindow(lForm, lApi);
    Assert.AreEqual('Long review', lApi.LastDisplayString);
    Assert.AreEqual(Integer(ProviderOptions_ServerSideProvider or ProviderOptions_UseComThreading),
      Integer(lApi.LastProviderOptions));
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ProgrammaticAnnouncementPublishesThroughInstalledForm(aUrgent, aFallback: Boolean);
const
  cText = '  Review ready  ' + #9;
var
  lApi: IHintTestUiaApi;
  lExpectedActivity: string;
  lExpectedProcessing: NotificationProcessing;
  lExpectedSetting: Integer;
  lBeforeHint: HWND;
  lForm: TForm;
  lRegion: IRawElementProviderSimple;
  lProperty: OleVariant;
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  try
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lApi.SetClientsAreListening(True);
    lBeforeHint := FindWindow('THintWindow', nil);
    if aFallback then
    begin
      lApi.SetAnnouncementResults(E_NOTIMPL, S_OK);
    end;

    if aUrgent then
    begin
      lExpectedActivity := 'review';
      lExpectedProcessing := NotificationProcessing_ImportantMostRecent;
      lExpectedSetting := 2;
      Assert.IsTrue(TAccessibilityManager.TryAnnounce(lForm, cText, apUrgent, lExpectedActivity));
    end else begin
      lExpectedActivity := 'vcl-announcement';
      lExpectedProcessing := NotificationProcessing_MostRecent;
      lExpectedSetting := 1;
      Assert.IsTrue(TAccessibilityManager.TryAnnounce(lForm, cText));
    end;

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual(cText, lApi.LastDisplayString);
    Assert.AreEqual(lExpectedActivity, lApi.AnnouncementActivityId);
    Assert.AreEqual(lExpectedProcessing, lApi.LastNotificationProcessing);
    Assert.AreEqual(lForm.Handle, lApi.LastNotificationWindow);
    Assert.AreEqual(lForm.Handle, lApi.LastHostWindow);
    Assert.AreEqual(lBeforeHint, FindWindow('THintWindow', nil));
    Assert.AreEqual<Integer>(Ord(aFallback), lApi.LiveRegionCalls);
    if aFallback then
    begin
      lRegion := lApi.AnnouncementRegion;
      Assert.IsNotNull(lRegion);
      Assert.AreEqual<HResult>(S_OK, lRegion.GetPropertyValue(UIA_NamePropertyId, lProperty));
      Assert.AreEqual(cText, VarToStr(lProperty));
      Assert.AreEqual<HResult>(S_OK, lRegion.GetPropertyValue(UIA_LiveSettingPropertyId, lProperty));
      Assert.AreEqual(lExpectedSetting, Integer(lProperty));
      Assert.AreEqual<HResult>(S_OK, lRegion.GetPropertyValue(UIA_NativeWindowHandlePropertyId, lProperty));
      Assert.AreEqual<HWND>(lForm.Handle, HWND(Integer(lProperty)));
      Assert.IsFalse(Supports(lRegion, IRawElementProviderFragment));
    end;
  finally
    lApi.SetAnnouncementResults(S_OK, S_OK);
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ProgrammaticAnnouncementRejectsUnavailableContextAndEmptyText;
var
  lApi: IHintTestUiaApi;
  lForm: TForm;
  lWorker: TThread;
  lWorkerResult: Boolean;
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  try
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    Assert.IsFalse(TAccessibilityManager.TryAnnounce(nil, 'Waiting'));
    Assert.IsFalse(TAccessibilityManager.TryAnnounce(lForm, 'Waiting'));
    Assert.IsFalse(lForm.HandleAllocated);
    TAccessibilityManager.Install(lForm);
    Assert.IsFalse(lForm.HandleAllocated);
    lApi.SetClientsAreListening(True);
    Assert.IsFalse(TAccessibilityManager.TryAnnounce(lForm, 'Window not allocated'));
    Assert.IsFalse(lForm.HandleAllocated);
    lForm.HandleNeeded;
    lApi.SetClientsAreListening(False);
    Assert.IsFalse(TAccessibilityManager.TryAnnounce(lForm, 'No listener'));
    lApi.SetClientsAreListening(True);
    Assert.IsFalse(TAccessibilityManager.TryAnnounce(lForm, ''));
    Assert.IsFalse(TAccessibilityManager.TryAnnounce(lForm, #9#13#10' '#$00A0));
    lWorkerResult := True;
    lWorker := TThread.CreateAnonymousThread(
      procedure
      begin
        lWorkerResult := TAccessibilityManager.TryAnnounce(lForm, 'Worker');
      end);
    lWorker.FreeOnTerminate := False;
    try
      lWorker.Start;
      lWorker.WaitFor; //PALOFF WARN44 the worker returns through lWorkerResult
      Assert.IsNull(lWorker.FatalException);
      Assert.IsFalse(lWorkerResult);
    finally
      lWorker.Free;
    end;
    TAccessibilityManager.Uninstall;
    Assert.IsFalse(TAccessibilityManager.TryAnnounce(lForm, 'After uninstall'));
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(0, lApi.LiveRegionCalls);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ProgrammaticAnnouncementValidatesText(aNul: Boolean; aLength: Integer; aExpected: Boolean);
var
  lApi: IHintTestUiaApi;
  lChar: Char;
  lForm: TForm;
  lText: string;
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  try
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lApi.SetClientsAreListening(True);
    lChar := 'a';
    if aNul then
    begin
      lChar := #0;
    end;
    lText := StringOfChar(lChar, aLength);
    Assert.AreEqual(aExpected, TAccessibilityManager.TryAnnounce(lForm, lText));
    Assert.AreEqual<Integer>(Ord(aExpected), lApi.NotificationCalls);
    if aExpected then
    begin
      Assert.AreEqual(lText, lApi.LastDisplayString);
    end;
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ProgrammaticAnnouncementStaysInsideItsEventBoundary(aUnavailable,
  aUninstall: Boolean);
var
  lApi: IHintTestUiaApi;
  lForm: TForm;
  lNotificationResult: HResult;
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  try
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lApi.SetClientsAreListening(True);
    lNotificationResult := E_FAIL;
    if aUnavailable then
    begin
      lNotificationResult := HResult($8007007F);
    end;
    lApi.SetAnnouncementResults(lNotificationResult, E_FAIL, aUninstall);
    Assert.IsFalse(TAccessibilityManager.TryAnnounce(lForm, 'Cannot publish'));
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual<Integer>(Ord(aUnavailable and not aUninstall), lApi.LiveRegionCalls);
  finally
    lApi.SetAnnouncementResults(S_OK, S_OK);
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ProgrammaticAnnouncementLogsLengthWithoutPayload;
const
  cSecret = 'Synthetic announcement payload';
var
  lApi: IHintTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
  lLog: string;
  lPath: string;
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  lPath := TPath.GetTempFileName;
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.PasswordChar := '*';
    lEdit.Text := cSecret;
    lForm.ActiveControl := lEdit;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lApi.SetClientsAreListening(True);
    TAccessibilityDiagnostics.Configure(lPath);
    try
      lApi.RaiseNextAnnouncementException;
      Assert.IsFalse(TAccessibilityManager.TryAnnounce(lForm, cSecret));
    finally
      TAccessibilityDiagnostics.Disable;
    end;
    lLog := TFile.ReadAllText(lPath);
    Assert.Contains(lLog, 'length ' + Length(cSecret).ToString);
    Assert.IsFalse(lLog.Contains(cSecret));
    Assert.AreEqual(0, lApi.LiveRegionCalls);
    Assert.IsTrue(TAccessibilityManager.TryAnnounce(lForm, 'Recovery'));
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    TFile.Delete(lPath);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ManagerDeduplicatesActiveHintUntilTextChangesOrItIsCancelled;
var
  lApi: IHintTestUiaApi;
  lForm: TForm;
  lPanel: TPanel;
  lPause: Integer; //PALOFF WARN5 VCL reads the pause by pointer
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lForm := TForm.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Hint := 'Review ready';
    lPanel.ShowHint := True;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(Application);
    lPanel.HandleNeeded;
    InvokeApplicationShowHint(lPanel, lPanel.Hint, False);
    Assert.AreEqual(0, lApi.NotificationCalls, 'A rejected show must stay silent.');
    InvokeApplicationShowHint(lPanel, lPanel.Hint, True);
    Assert.AreEqual(1, lApi.NotificationCalls, 'The first accepted show must emit once.');
    // VCL can schedule another show after a synthetic mouse move over the same active hint.
    lPause := 0;
    lPanel.Perform(CM_HINTSHOWPAUSE, 1, LPARAM(@lPause));
    InvokeApplicationShowHint(lPanel, lPanel.Hint, True);
    Assert.AreEqual(1, lApi.NotificationCalls, 'A refresh of the active hint must stay silent.');
    InvokeApplicationShowHint(lPanel, 'Updated review', True);
    Assert.AreEqual(2, lApi.NotificationCalls, 'Changed hint text must be announced.');
    Assert.AreEqual('Updated review', lApi.LastDisplayString);
    lPanel.Perform(CM_MOUSELEAVE, 0, 0);
    InvokeApplicationShowHint(lPanel, 'Updated review', True);
    Assert.AreEqual(3, lApi.NotificationCalls, 'A new hint after mouse leave must be announced.');
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ManagerReannouncesLabelHintAfterHintWindowHides;
const
  // Delphi skips tooltip animation at 100 characters, keeping the HWND transitions synchronous.
  cHint = 'A tooltip for a non-windowed label must be announced on its next presentation ' +
    'after the hint window is hidden.';
var
  lApi: IHintTestUiaApi;
  lBounds: TRect;
  lForm: TForm;
  lHintWindow: THintWindow;
  lLabel: TLabel;
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Hint := cHint;
    lLabel.ShowHint := True;
    lHintWindow := THintWindow.Create(lForm);
    lBounds := lHintWindow.CalcHintRect(300, cHint, nil);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(Application);
    lForm.HandleNeeded;

    InvokeApplicationShowHint(lLabel, cHint, True);
    lHintWindow.ActivateHint(lBounds, cHint);
    Assert.IsTrue(IsWindowVisible(lHintWindow.Handle), 'The real hint window must be shown.');
    Assert.AreEqual(1, lApi.NotificationCalls, 'The first tooltip presentation must announce once.');

    InvokeApplicationShowHint(lLabel, cHint, True);
    lHintWindow.ActivateHint(lBounds, cHint);
    Assert.AreEqual(1, lApi.NotificationCalls, 'Showing the same tooltip without hiding it must stay silent.');

    ShowWindow(lHintWindow.Handle, SW_HIDE);
    Assert.IsFalse(IsWindowVisible(lHintWindow.Handle), 'The real hint window must be hidden.');
    InvokeApplicationShowHint(lLabel, cHint, True);
    lHintWindow.ActivateHint(lBounds, cHint);
    Assert.IsTrue(IsWindowVisible(lHintWindow.Handle), 'The real hint window must be shown again.');
    Assert.AreEqual(2, lApi.NotificationCalls, 'The same tooltip must announce again after its window hides.');
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ManagerAnnouncesInheritedLongHint;
var
  lApi: IHintTestUiaApi;
  lForm: TForm;
  lPanel: TPanel;
  lLabel: TLabel;
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lForm := TForm.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Hint := 'Inherited short|Inherited long';
    lLabel := TLabel.Create(lPanel);
    lLabel.Parent := lPanel;
    lLabel.ShowHint := True;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(Application);
    lPanel.HandleNeeded;
    InvokeApplicationShowHint(lLabel, 'Inherited short', True);

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Inherited long', lApi.LastDisplayString);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.UiAutomationClientReceivesFormHintNotification;
var
  lApi: IEventSenderRecordingApi;
  lForm: TForm;
  lLabel: TLabel;
  lMarker: TGUID;
  lText: string;
  lUnreleasedSenders: Integer;
begin
  TAccessibilityManager.Uninstall;
  CreateGUID(lMarker);
  lText := 'UIA hint ' + GUIDToString(lMarker);
  lApi := TEventSenderRecordingApi.Create(False);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Hint := lText;
    lLabel.ShowHint := True;
    lForm.HandleNeeded;
    ShowWindow(lForm.Handle, SW_SHOWNOACTIVATE);

    // Resolve and subscribe to the native HWND before installing the form's provider.
    RequireHintNotification(lForm.Handle, lText,
      procedure
      begin
        TAccessibilityManager.Install(Application);
        InvokeApplicationShowHint(lLabel, lText, True);
      end);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    // Disconnect while the form window still exists; UI Automation ties the sender to that window.
    lUnreleasedSenders := lApi.ReleaseEventSenders;
    lForm.Free;
  end;
  Assert.AreEqual(0, lUnreleasedSenders, 'UI Automation must release the hint notification sender.');
end;

constructor TEventSenderRecordingApi.Create(aNotificationExportMissing: Boolean);
begin
  inherited Create;
  fNotificationExportMissing := aNotificationExportMissing;
  fSenderObjects := TList<TObject>.Create;
  fSenders := TList<IRawElementProviderSimple>.Create;
end;

destructor TEventSenderRecordingApi.Destroy;
begin
  fSenders.Free;
  fSenderObjects.Free;
  inherited Destroy;
end;

procedure TEventSenderRecordingApi.RecordSender(const aSender: IRawElementProviderSimple);
var
  lObject: TObject;
begin
  lObject := aSender as TObject;
  if not (lObject is TInterfacedObject) then
  begin
    raise EInvalidOperation.CreateFmt('Unexpected event sender class %s.', [lObject.ClassName]);
  end;
  fSenders.Add(aSender);
  fSenderObjects.Add(lObject);
end;

function TEventSenderRecordingApi.UnreleasedSenderCount: Integer;
var
  lObject: TObject;
begin
  Result := 0;
  for lObject in fSenderObjects do
  begin
    // fSenders holds the only reference that remains once UI Automation has released the sender.
    if TInterfacedObject(lObject).RefCount > 1 then
    begin
      Inc(Result);
    end;
  end;
end;

function TEventSenderRecordingApi.ReleaseEventSenders: Integer;
const
  cReleaseTimeoutMs = 5000;
  cMwmoInputAvailable = $0004;
var
  lDeadline: UInt64;
  lMessage: TMsg;
  lQuit: Boolean;
  lQuitCode: Integer;
  lSender: IRawElementProviderSimple;
begin
  // UI Automation keeps a reference to an event sender while it delivers the event. With out-of-process clients
  // (any client on an interactive desktop) the release reaches this thread later as a COM call; after an in-process
  // client has unsubscribed, the reference stayed until a later, unrelated test. Disconnecting asks UI Automation to
  // release its references now, and the wait dispatches this thread's messages until only fSenders references each
  // sender, so the senders are freed in the test that raised them. Clearing the lists also breaks the
  // sender -> API -> sender cycle. Returns the number of senders UI Automation still referenced at the deadline.
  lQuit := False;
  lQuitCode := 0;
  try
    for lSender in fSenders do
    begin
      UiaDisconnectProvider(lSender);
    end;
    lSender := nil;
    lDeadline := GetTickCount64 + cReleaseTimeoutMs;
    Result := UnreleasedSenderCount;
    while (Result > 0) and (GetTickCount64 < lDeadline) do
    begin
      MsgWaitForMultipleObjectsEx(0, Pointer(nil)^, 10, QS_ALLINPUT, cMwmoInputAvailable);
      while PeekMessage(lMessage, 0, 0, 0, PM_REMOVE) do
      begin
        if lMessage.message = WM_QUIT then
        begin
          lQuit := True;
          lQuitCode := Integer(lMessage.wParam);
        end else begin
          TranslateMessage(lMessage);
          DispatchMessage(lMessage);
        end;
      end;
      CheckSynchronize;
      Result := UnreleasedSenderCount;
    end;
  finally
    fSenderObjects.Clear;
    fSenders.Clear;
    if lQuit then
    begin
      PostQuitMessage(lQuitCode);
    end;
  end;
end;

function TEventSenderRecordingApi.ClientsAreListening: Boolean;
begin
  Result := UiaClientsAreListening <> BOOL(False);
end;

procedure TAccessibilityHintTests.ZeroCodeOleExceptionFailsHintSubscription;
var
  lError: EOleSysError;
begin
  lError := EOleSysError.Create('Subscription exception', S_OK, 0);
  try
    Assert.AreEqual<HRESULT>(E_FAIL, HintSubscriptionError(lError));
  finally
    lError.Free;
  end;
end;

function TEventSenderRecordingApi.DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
begin
  Result := UiaDisconnectProvider(aProvider);
end;

function TEventSenderRecordingApi.HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
begin
  Result := UiaHostProviderFromHwnd(aHwnd, aProvider);
end;

function TEventSenderRecordingApi.RaiseAutomationEvent(const aProvider: IRawElementProviderSimple;
  aEventId: EVENTID): HRESULT;
begin
  if aEventId = UIA_LiveRegionChangedEventId then
  begin
    RecordSender(aProvider);
  end;
  Result := UiaRaiseAutomationEvent(aProvider, aEventId);
end;

function TEventSenderRecordingApi.RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple;
  aPropertyId: PROPERTYID; const aOldValue, aNewValue: OleVariant): HRESULT;
begin
  Result := UiaRaiseAutomationPropertyChangedEvent(aProvider, aPropertyId, aOldValue, aNewValue);
end;

function TEventSenderRecordingApi.RaiseNotification(const aProvider: IRawElementProviderSimple;
  aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing;
  const aDisplayString, aActivityId: WideString): HRESULT;
begin
  if fNotificationExportMissing then
  begin
    Exit(UIA_E_NOTIFICATION_EXPORT_MISSING);
  end;
  RecordSender(aProvider);
  Result := UiaRaiseNotificationEvent(aProvider, aNotificationKind, aNotificationProcessing, aDisplayString,
    aActivityId);
end;

function TEventSenderRecordingApi.RaiseStructureChanged(const aProvider: IRawElementProviderSimple;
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

function TEventSenderRecordingApi.ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple): LRESULT;
begin
  Result := UiaReturnRawElementProvider(aHwnd, aWParam, aLParam, aProvider);
end;

function FormMsaaChildCount(aWindow: HWND): Integer;
var
  lAccessible: IAccessible;
begin
  Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(aWindow, OBJID_CLIENT, IID_IAccessible, lAccessible));
  Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accChildCount(Result));
end;

function FormUiaNames(aWindow: HWND): string;
var
  lNames: string;
begin
  JoinUiaClient(StartUiaClient(
    procedure(const aClient: IUnknown)
    var
      lElement: IUnknown;
      lNext: IUnknown;
      lName: OleVariant;
      lWalker: IUnknown;
    begin
      Assert.AreEqual<HRESULT>(S_OK, UiaElementFromHandle(aClient, aWindow, lElement));
      Assert.AreEqual<HRESULT>(S_OK, UiaRawViewWalker(aClient, lWalker));
      Assert.AreEqual<HRESULT>(S_OK, UiaCurrentProperty(lElement, UIA_NamePropertyId, lName));
      lNames := VarToStr(lName);
      Assert.AreEqual<HRESULT>(S_OK, UiaFirstChild(lWalker, lElement, lNext));
      while lNext <> nil do
      begin
        lElement := lNext;
        Assert.AreEqual<HRESULT>(S_OK, UiaCurrentProperty(lElement, UIA_NamePropertyId, lName));
        lNames := lNames + #13 + VarToStr(lName);
        Assert.AreEqual<HRESULT>(S_OK, UiaNextSibling(lWalker, lElement, lNext));
      end;
    end));
  Result := lNames;
end;

procedure TAccessibilityHintTests.UiAutomationClientReceivesProgrammaticAnnouncement(aUrgent, aInstallFirst,
  aFallback: Boolean);
var
  lActivityId: string;
  lApi: IEventSenderRecordingApi;
  lChildCount: Integer;
  lForm: TForm;
  lLiveSetting: Integer;
  lMarker: TGUID;
  lProcessing: NotificationProcessing;
  lText: string;
  lUiaNames: string;
  lUnreleasedSenders: Integer;
begin
  TAccessibilityManager.Uninstall;
  CreateGUID(lMarker);
  lText := '  Status ' + GUIDToString(lMarker) + #9 + #$017C + '  ';
  lActivityId := 'vcl-announcement';
  lProcessing := NotificationProcessing_MostRecent;
  lLiveSetting := 0;
  if aUrgent then
  begin
    lActivityId := 'test-status';
    lProcessing := NotificationProcessing_ImportantMostRecent;
  end;
  lApi := TEventSenderRecordingApi.Create(aFallback);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  if aFallback then
  begin
    if aUrgent then
    begin
      lLiveSetting := UIA_LiveSetting_Assertive;
    end else begin
      lLiveSetting := UIA_LiveSetting_Polite;
    end;
  end;

  lForm := TForm.Create(nil);
  try
    lForm.Caption := 'Announcement fixture';
    ShowWindow(lForm.Handle, SW_SHOWNOACTIVATE);
    if aInstallFirst then
    begin
      TAccessibilityManager.Install(lForm);
    end;
    RequireAnnouncementEvent(lForm.Handle, lText, lActivityId, lProcessing, lLiveSetting,
      procedure
      begin
        if not aInstallFirst then
        begin
          TAccessibilityManager.Install(lForm);
        end;
        if aFallback then
        begin
          lChildCount := FormMsaaChildCount(lForm.Handle);
          lUiaNames := FormUiaNames(lForm.Handle);
        end;
        if aUrgent then
        begin
          Assert.IsTrue(TAccessibilityManager.TryAnnounce(lForm, lText, apUrgent, lActivityId));
        end else begin
          Assert.IsTrue(TAccessibilityManager.TryAnnounce(lForm, lText));
        end;
      end);
    if aFallback then
    begin
      Assert.AreEqual(lChildCount, FormMsaaChildCount(lForm.Handle));
      Assert.AreEqual(lUiaNames, FormUiaNames(lForm.Handle));
    end;
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    // Disconnect while the form window still exists; UI Automation ties the sender to that window.
    lUnreleasedSenders := lApi.ReleaseEventSenders;
    lForm.Free;
  end;
  Assert.AreEqual(0, lUnreleasedSenders, 'UI Automation must release the announcement senders.');
end;

procedure WaitForBalloonNotification(const aApi: IHintTestUiaApi; aExpectedCount: Integer;
  aTimeoutMs: Integer = 2000);
var
  lTimer: TStopwatch;
begin
  lTimer := TStopwatch.StartNew;
  repeat
    CheckSynchronize;
    Application.ProcessMessages;
    if aApi.NotificationCalls >= aExpectedCount then
    begin
      Exit;
    end;
    Sleep(1);
  until lTimer.ElapsedMilliseconds >= aTimeoutMs;
end;

procedure TAccessibilityHintTests.DemoBalloonInvokeShowsOneNotificationAndUpdatesStatus;
var
  lApi: IHintTestUiaApi;
  lForm: TAccessibilityDemoMainForm;
  lInvoke: IInvokeProvider;
  lNode: IRawElementProviderFragment;
  lPattern: IUnknown;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderFragment;
  lSibling: IRawElementProviderFragment;
  lStatus: HRESULT;
  lValue: OleVariant;
begin
  TAccessibilityManager.Uninstall;
  // The visible demo can also raise notifications for controls under the desktop pointer.
  lApi := THintTestUiaApi.Create('vcl-balloon-hint');
  lApi.SetClientsAreListening(True);
  lForm := TAccessibilityDemoMainForm.Create(nil);
  try
    lForm.BalloonHint.Delay := 25;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lProvider));
    Assert.IsTrue(Supports(lProvider, IRawElementProviderFragment, lRoot));
    Assert.AreEqual(S_OK, lRoot.Navigate(NavigateDirection_FirstChild, lNode));
    while lNode <> nil do
    begin
      Assert.IsTrue(Supports(lNode, IRawElementProviderSimple, lProvider));
      lStatus := lProvider.GetPropertyValue(UIA_NamePropertyId, lValue);
      Assert.AreEqual(S_OK, lStatus);
      if VarToStr(lValue) = 'Balloon' then
      begin
        Break;
      end;
      Assert.AreEqual(S_OK, lNode.Navigate(NavigateDirection_NextSibling, lSibling));
      lNode := lSibling;
    end;
    Assert.IsTrue(lNode <> nil, 'The demo Balloon control must be in the installed provider tree.');
    lStatus := lProvider.GetPropertyValue(UIA_HelpTextPropertyId, lValue);
    Assert.AreEqual(S_OK, lStatus);
    Assert.AreEqual('Show a balloon hint notification', VarToStr(lValue));
    Assert.AreEqual(S_OK, lProvider.GetPatternProvider(UIA_InvokePatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, IInvokeProvider, lInvoke));
    lForm.Show;
    Assert.AreEqual(S_OK, lInvoke.Invoke);
    DispatchPostedInvokes;
    Assert.IsTrue(lForm.StatusBar.SimpleText.StartsWith('Balloon hint raised at '));
    Assert.AreEqual(0, lApi.NotificationCalls, 'The balloon notification must wait for the balloon to show.');

    WaitForBalloonNotification(lApi, 1);
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Balloon hint raised: The accessibility manager observes hints and exposes them through UI Automation.',
      lApi.LastDisplayString);
    WaitForBalloonNotification(lApi, 2, 500);
    Assert.AreEqual(1, lApi.NotificationCalls, 'One Invoke must stay at one announcement.');
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ManagerBalloonHintUsesWindowBackedSender;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lForm: TForm;
  lPanel: TPanel;
begin
  TAccessibilityManager.Uninstall;
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lForm := TForm.Create(nil);
  try
    lBalloonHint := TBalloonHint.Create(lForm);
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Hint := 'Upload finished|Five files were processed';
    lPanel.CustomHint := lBalloonHint;
    lPanel.ShowHint := True;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManager.Install(lForm);
    lBalloonHint.Delay := 25;
    lPanel.Perform(CM_MOUSEENTER, 0, 0);
    lPanel.Perform(CM_MOUSELEAVE, 0, 0);
    Sleep(2 * lBalloonHint.Delay);
    CheckSynchronize;
    Application.ProcessMessages;
    Assert.AreEqual(0, lApi.NotificationCalls, 'Leaving during the VCL delay must stay silent.');

    // Use a new hint thread so the stay case does not race VCL's cancelled queue cleanup.
    lBalloonHint := TBalloonHint.Create(lForm);
    lBalloonHint.Delay := 25;
    lPanel.CustomHint := lBalloonHint;
    lPanel.Perform(CM_MOUSEENTER, 0, 0);
    WaitForBalloonNotification(lApi, 1);
    Assert.AreEqual(1, lApi.NotificationCalls);
    AssertHintUsesOwningWindow(lForm, lApi);
    Assert.AreEqual('Upload finished: Five files were processed', lApi.LastDisplayString);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.BalloonListenerFailureStillForwardsTheInstalledWindowsHook;
var
  lApi: IHintTestUiaApi;
  lBalloon: TBalloonHint;
  lForm: TForm;
  lHook: HHOOK;
  lLabel: TLabel;
begin
  TAccessibilityManager.Uninstall;
  lForm := TForm.Create(nil);
  lHook := 0;
  try
    lApi := THintTestUiaApi.Create('vcl-balloon-hint');
    lApi.SetClientsAreListening(True);
    lApi.FailNextNotification;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lBalloon := TBalloonHint.Create(lForm);
    lBalloon.Delay := 25;
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Hint := 'First balloon';
    lLabel.CustomHint := lBalloon;
    lLabel.ShowHint := True;

    // Install this hook first so the framework hook must reach it through CallNextHookEx.
    lHook := SetWindowsHookEx(WH_CALLWNDPROCRET, RecordBalloonShow, 0, GetCurrentThreadId);
    Assert.IsTrue(lHook <> 0, SysErrorMessage(GetLastError));
    gWatchedBalloon := lBalloon;
    gBalloonShowForwarded := False;
    TAccessibilityManager.Install(lForm);
    lForm.HandleNeeded;
    lLabel.Perform(CM_MOUSEENTER, 0, 0);
    WaitForBalloonNotification(lApi, 1);
    Assert.AreEqual(1, lApi.NotificationCalls, 'The failed notification must be attempted.');
    Assert.IsTrue(gBalloonShowForwarded, 'The next hook must see the failed balloon show message.');

    lLabel.Perform(CM_MOUSELEAVE, 0, 0);
    lBalloon := TBalloonHint.Create(lForm);
    lBalloon.Delay := 25;
    lLabel.CustomHint := lBalloon;
    lLabel.Hint := 'Following balloon';
    gWatchedBalloon := lBalloon;
    gBalloonShowForwarded := False;
    lLabel.Perform(CM_MOUSEENTER, 0, 0);
    WaitForBalloonNotification(lApi, 2);
    Assert.AreEqual(2, lApi.NotificationCalls);
    Assert.AreEqual('Following balloon', lApi.LastDisplayString);
    Assert.IsTrue(gBalloonShowForwarded);
  finally
    gWatchedBalloon := nil;
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    if lHook <> 0 then
    begin
      UnhookWindowsHookEx(lHook); //PALOFF WARN44 fixture cleanup
    end;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.HintNotificationsWithoutUiaClientsSkipTextPreparationAndEventBatches;
var
  lApi: IHintTestUiaApi;
  lController: TAccessibilityHintController;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lProvider: IAccessibilityProviderNode;
begin
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(False);
  lProvider := TAccessibilityProviderFactory.CreateRoot([705], 0, lApi);
  lController := TAccessibilityHintController.Create(nil, lProvider, lApi);
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  try
    lController.NotifyVisibleHint('Short hint|Long help text|3');
    lController.NotifyBalloonHint('Upload complete', '5 files processed|3');

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(0, lMetrics.HintTextPreparationCount);
    Assert.AreEqual(0, lMetrics.ProviderEventBatchCount);
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lController.Free;
  end;
end;

procedure TAccessibilityHintTests.ManagerApplicationInstallObservesControlBalloonHintsOnMouseEnter;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lForm: TForm;
  lLabel: TLabel;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  lBalloonHint := TBalloonHint.Create(nil);
  try
    lBalloonHint.Delay := 25;
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Upload';
    lLabel.Hint := 'Upload complete|5 files were processed';
    lLabel.CustomHint := lBalloonHint;
    lLabel.ShowHint := True;
    lLabel.Parent := lForm;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);
    TAccessibilityManager.Install(Application);
    lForm.HandleNeeded;

    lLabel.Perform(CM_MOUSEENTER, 0, 0);
    WaitForBalloonNotification(lApi, 1);
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Upload complete: 5 files were processed', lApi.LastDisplayString);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lBalloonHint.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ManagerApplicationInstallUsesFinalControlHintAfterMouseEnterMutation;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lForm: TForm;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
  lPanel: TPanel;
  lProbe: THintMutationProbe;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  lBalloonHint := TBalloonHint.Create(nil);
  lProbe := THintMutationProbe.Create('Final title|Final description');
  try
    lBalloonHint.Delay := 25;
    lPanel := TPanel.Create(lForm);
    lPanel.Hint := 'Initial title|Initial description';
    lPanel.CustomHint := lBalloonHint;
    lPanel.ShowHint := True;
    lPanel.OnMouseEnter := lProbe.HandleMouseEnter;
    lPanel.Parent := lForm;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);
    TAccessibilityManager.Install(Application);
    lPanel.HandleNeeded;

    lPanel.Perform(CM_MOUSEENTER, 0, 0);
    WaitForBalloonNotification(lApi, 1);

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Final title: Final description', lApi.LastDisplayString);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lProbe.Free;
    lBalloonHint.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.BalloonDescriptionSuppressionIsOneShot;
var
  lApi: IHintTestUiaApi;
  lController: TAccessibilityHintController;
  lProvider: IAccessibilityProviderNode;
begin
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lProvider := TAccessibilityProviderFactory.CreateRoot([704], 0, lApi);
  lController := TAccessibilityHintController.Create(nil, lProvider, lApi);
  try
    lController.NotifyBalloonHint('Title', 'Same');
    lController.NotifyVisibleHint('Other');
    lController.NotifyVisibleHint('Same');

    Assert.AreEqual(3, lApi.NotificationCalls);
    Assert.AreEqual('Same', lApi.LastDisplayString);
  finally
    lController.Free;
  end;
end;

procedure TAccessibilityHintTests.FormInstallObservesControlBalloonHintsOnMouseEnter;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lForm: TForm;
  lLabel: TLabel;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  lBalloonHint := TBalloonHint.Create(nil);
  try
    lBalloonHint.Delay := 25;
    lLabel := TLabel.Create(lForm);
    lLabel.Hint := 'Scoped title|Scoped description';
    lLabel.CustomHint := lBalloonHint;
    lLabel.ShowHint := True;
    lLabel.Parent := lForm;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);
    TAccessibilityManager.Install(lForm);
    lForm.HandleNeeded;

    lLabel.Perform(CM_MOUSEENTER, 0, 0);
    WaitForBalloonNotification(lApi, 1);

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Scoped title: Scoped description', lApi.LastDisplayString);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lBalloonHint.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.FormInstallUsesFinalControlHintAfterMouseEnterMutation;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lForm: TForm;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
  lPanel: TPanel;
  lProbe: THintMutationProbe;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  lBalloonHint := TBalloonHint.Create(nil);
  lProbe := THintMutationProbe.Create('Scoped final title|Scoped final description');
  try
    lBalloonHint.Delay := 25;
    lPanel := TPanel.Create(lForm);
    lPanel.Hint := 'Scoped initial title|Scoped initial description';
    lPanel.CustomHint := lBalloonHint;
    lPanel.ShowHint := True;
    lPanel.OnMouseEnter := lProbe.HandleMouseEnter;
    lPanel.Parent := lForm;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);
    TAccessibilityManager.Install(lForm);
    lPanel.HandleNeeded;

    lPanel.Perform(CM_MOUSEENTER, 0, 0);
    WaitForBalloonNotification(lApi, 1);

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Scoped final title: Scoped final description', lApi.LastDisplayString);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lProbe.Free;
    lBalloonHint.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.FormInstallDoesNotHookApplicationHintEvents;
var
  lApi: IHintTestUiaApi;
  lForm: TForm;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  try
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);

    TAccessibilityManager.Install(lForm);

    Assert.AreEqual(TMethod(lOriginalHint).Code, TMethod(Application.OnHint).Code);
    Assert.AreEqual(TMethod(lOriginalHint).Data, TMethod(Application.OnHint).Data);
    Assert.AreEqual(TMethod(lOriginalShowHint).Code, TMethod(Application.OnShowHint).Code);
    Assert.AreEqual(TMethod(lOriginalShowHint).Data, TMethod(Application.OnShowHint).Data);

    Application.Hint := 'Other form short|Other form long';

    Assert.AreEqual(0, lApi.NotificationCalls);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ManagerBalloonHintMouseEnterMatchesVclTitleOnlyParsing;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lForm: TForm;
  lLabel: TLabel;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  lBalloonHint := TBalloonHint.Create(nil);
  try
    lBalloonHint.Delay := 25;
    lLabel := TLabel.Create(lForm);
    lLabel.Hint := 'Title only';
    lLabel.CustomHint := lBalloonHint;
    lLabel.ShowHint := True;
    lLabel.Parent := lForm;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);
    TAccessibilityManager.Install(Application);
    lForm.HandleNeeded;

    lLabel.Perform(CM_MOUSEENTER, 0, 0);
    WaitForBalloonNotification(lApi, 1);

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Title only', lApi.LastDisplayString);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lBalloonHint.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ManagerBalloonHintMouseEnterIgnoresEmptyControlHint;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lForm: TForm;
  lLabel: TLabel;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  lBalloonHint := TBalloonHint.Create(nil);
  try
    lBalloonHint.Title := 'Stale title';
    lBalloonHint.Description := 'Stale description';
    lLabel := TLabel.Create(lForm);
    lLabel.Hint := '';
    lLabel.CustomHint := lBalloonHint;
    lLabel.ShowHint := True;
    lLabel.Parent := lForm;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);
    TAccessibilityManager.Install(Application);
    lForm.HandleNeeded;

    lLabel.Perform(CM_MOUSEENTER, 0, 0);

    Assert.AreEqual(0, lApi.NotificationCalls);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lBalloonHint.Free;
    lForm.Free;
  end;
end;

procedure AssertManagerBalloonHintFollowUpIsSuppressed(const aControlHint: string;
  const aFollowUpHint: string; const aExpectedDisplay: string);
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lForm: TForm;
  lLabel: TLabel;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  lBalloonHint := TBalloonHint.Create(nil);
  try
    lBalloonHint.Delay := 25;
    lLabel := TLabel.Create(lForm);
    lLabel.Hint := aControlHint;
    lLabel.CustomHint := lBalloonHint;
    lLabel.ShowHint := True;
    lLabel.Parent := lForm;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);
    TAccessibilityManager.Install(Application);
    lForm.HandleNeeded;

    lLabel.Perform(CM_MOUSEENTER, 0, 0);
    WaitForBalloonNotification(lApi, 1);
    InvokeApplicationShowHint(lLabel, aFollowUpHint, True);

    Assert.AreEqual(1, lApi.NotificationCalls, aControlHint);
    Assert.AreEqual(aExpectedDisplay, lApi.LastDisplayString, aControlHint);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lBalloonHint.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.ManagerBalloonHintIsNotAlsoAnnouncedAsATooltip;
begin
  AssertManagerBalloonHintFollowUpIsSuppressed('Title only', 'Title only', 'Title only');
  AssertManagerBalloonHintFollowUpIsSuppressed('Upload complete|5 files were processed|3',
    '5 files were processed|3', 'Upload complete: 5 files were processed');
  AssertManagerBalloonHintFollowUpIsSuppressed('Title only||3', '|3', 'Title only');
end;

procedure TAccessibilityHintTests.PreviousApplicationHintHandlerCanUninstallManager;
var
  lApi: IHintTestUiaApi;
  lForm: TForm;
  lOnHint: TNotifyEvent;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
  lProbe: THintUninstallProbe;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lProbe := THintUninstallProbe.Create(nil);
  try
    lForm := TForm.Create(nil);
    try
      Application.OnHint := nil;
      Application.Hint := '';
      Application.OnHint := lProbe.HandleHint;
      TAccessibilityManagerInternals.SetUiaApi(lApi);
      lApi.SetClientsAreListening(True);

      TAccessibilityManager.Install(Application);
      Assert.IsTrue(TAccessibilityManagerInternals.InstalledFormCount > 0);
      lOnHint := Application.OnHint;
      Assert.IsTrue(TObject(TMethod(lOnHint).Data) is TAccessibilityHintController);
      lProbe.WatchController(TComponent(TMethod(lOnHint).Data));

      Application.Hint := 'Uninstall short|Uninstall long';

      Assert.AreEqual(1, lProbe.HintCalls, 'The previous OnHint handler must run.');
      Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);
      Assert.IsFalse(lProbe.ControllerFreedDuringHandler, 'The controller must survive the chained handler.');
      Assert.IsTrue(lProbe.ControllerFreed, 'The controller must be freed after dispatch.');
      Assert.AreEqual(0, lApi.NotificationCalls);
    finally
      TAccessibilityManager.Uninstall;
      TAccessibilityManagerInternals.SetUiaApi(nil);
      Application.OnHint := nil;
      Application.Hint := lOriginalHintText;
      Application.OnHint := lOriginalHint;
      Application.OnShowHint := lOriginalShowHint;
      lForm.Free;
    end;
  finally
    lProbe.Free;
  end;
end;

procedure TAccessibilityHintTests.PreviousApplicationShowHintHandlerCanUninstallManager;
var
  lApi: IHintTestUiaApi;
  lCanShow: Boolean;
  lForm: TForm;
  lHintInfo: Vcl.Controls.THintInfo; //PALOFF WARN5 var argument exercises the installed handler
  lHintStr: string;
  lLabel: TLabel;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
  lProbe: THintUninstallProbe;
  lShowHint: TShowHintEvent;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lProbe := THintUninstallProbe.Create(nil);
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Hint := 'Uninstall hint';
    lLabel.ShowHint := True;
    Application.OnShowHint := lProbe.HandleShowHint;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);

    TAccessibilityManager.Install(Application);
    lShowHint := Application.OnShowHint;
    lHintStr := 'Uninstall hint';
    lCanShow := True;
    lHintInfo := Default(Vcl.Controls.THintInfo);
    lHintInfo.HintControl := lLabel;
    Assert.IsTrue(TAccessibilityManagerInternals.InstalledFormCount > 0);

    lShowHint(lHintStr, lCanShow, lHintInfo);

    Assert.IsTrue(lCanShow, 'Uninstall must preserve the callback show decision.');
    Assert.AreEqual('Uninstall hint', lHintStr, 'Uninstall must preserve the callback hint text.');
    Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);
    Assert.AreEqual(0, lApi.NotificationCalls);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TAccessibilityHintTests.ObserverIndexUsesPointerIdentity;
var
  lApi: IHintTestUiaApi;
  lController: TAccessibilityHintController;
  lFirstForm: TEqualHintTestForm;
  lProvider: IAccessibilityProviderNode;
  lSecondForm: TEqualHintTestForm;
begin
  lApi := THintTestUiaApi.Create;
  lProvider := TAccessibilityProviderFactory.CreateRoot([711], 0, lApi);
  lController := TAccessibilityHintController.Create(nil, lProvider, lApi);
  lFirstForm := TEqualHintTestForm.CreateNew(nil);
  lSecondForm := TEqualHintTestForm.CreateNew(nil);
  try
    lController.ObserveForm(lFirstForm);
    lController.ObserveForm(lSecondForm);

    Assert.AreEqual(2, TAccessibilityHintControllerInternals.ObserverCount(lController),
      'Distinct form instances must never share an observer through virtual equality.');
  finally
    lController.Free;
    lSecondForm.Free;
    lFirstForm.Free;
  end;
end;

procedure TAccessibilityHintTests.RepeatedObserveDoesNotRefreshExistingFormTrees;
const
  cFormCount = 100;
  cRepeatCount = 200;
var
  lApi: IHintTestUiaApi;
  lController: TAccessibilityHintController;
  lForms: TObjectList<TForm>;
  lProvider: IAccessibilityProviderNode;
begin
  lApi := THintTestUiaApi.Create;
  lProvider := TAccessibilityProviderFactory.CreateRoot([712], 0, lApi);
  lController := TAccessibilityHintController.Create(nil, lProvider, lApi);
  lForms := TObjectList<TForm>.Create(True);
  try
    CreateObservedHintForms(lController, lForms, cFormCount);
    Assert.AreEqual(cFormCount, TAccessibilityHintControllerInternals.ObserverRefreshCount(lController));

    RepeatObserveForm(lController, lForms[0], cRepeatCount);

    Assert.AreEqual(cFormCount, TAccessibilityHintControllerInternals.ObserverCount(lController));
    Assert.AreEqual(cFormCount, TAccessibilityHintControllerInternals.ObserverRefreshCount(lController),
      'Observing an indexed form again must not refresh any form tree.');
  finally
    lController.Free;
    lForms.Free;
  end;
end;

procedure TAccessibilityHintTests.DynamicControlBurstHooksEveryControlWithoutFullTreeRefresh;
var
  lApi: IHintTestUiaApi;
  lBalloonHint: TBalloonHint;
  lController: TAccessibilityHintController;
  lForm: TForm;
  lProvider: IAccessibilityProviderNode;
begin
  Assert.IsFalse(TAccessibilityDiagnostics.Enabled, 'Performance acceptance requires diagnostics to be disabled.');
  lApi := THintTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lProvider := TAccessibilityProviderFactory.CreateRoot([713], 0, lApi);
  lController := TAccessibilityHintController.Create(nil, lProvider, lApi);
  lForm := TForm.Create(nil);
  lBalloonHint := TBalloonHint.Create(nil);
  try
    lController.ObserveForm(lForm);
    RunDynamicHintHookBurst(lController, lForm, lApi, lBalloonHint);
  finally
    lController.Free;
    lBalloonHint.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.UninstallDuringObservedMouseEnterDoesNotReadFreedHook;
var
  lApi: IHintTestUiaApi;
  lForm: TForm;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
  lPanel: TPanel;
  lProbe: THintUninstallProbe;
begin
  TAccessibilityManager.Uninstall;
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lForm := TForm.Create(nil);
  lProbe := THintUninstallProbe.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.OnMouseEnter := lProbe.HandleMouseEnter;

    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lApi.SetClientsAreListening(True);
    TAccessibilityManager.Install(Application);

    lPanel.Perform(CM_MOUSEENTER, 0, 0);

    Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);
    Assert.AreEqual(0, lApi.NotificationCalls);
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetUiaApi(nil);
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lProbe.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityHintTests.VisibleHintShortPartAfterLongPartIsSuppressed;
var
  lApi: IHintTestUiaApi;
  lCanShow: Boolean; //PALOFF WARN5 var argument exercises the installed handler
  lController: TAccessibilityHintController;
  lForm: TForm;
  lHintInfo: Vcl.Controls.THintInfo;
  lHintStr: string; //PALOFF WARN5 var argument exercises the installed handler
  lLabel: TLabel;
  lOriginalHint: TNotifyEvent;
  lOriginalHintText: string;
  lOriginalShowHint: TShowHintEvent;
  lProvider: IAccessibilityProviderNode;
  lShowHint: TShowHintEvent;
begin
  lOriginalHint := Application.OnHint;
  lOriginalShowHint := Application.OnShowHint;
  lOriginalHintText := Application.Hint;
  lApi := THintTestUiaApi.Create;
  lProvider := TAccessibilityProviderFactory.CreateRoot([703], 0, lApi);
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Upload';
    lLabel.Hint := 'Short hint|Long help text';
    lLabel.Parent := lForm;
    lApi.SetClientsAreListening(True);

    lController := TAccessibilityHintController.Create(Application, lProvider, lApi);
    try
      Application.Hint := 'Long help text';
      lShowHint := Application.OnShowHint;
      lHintStr := 'Short hint';
      lCanShow := True;
      lHintInfo := Default(Vcl.Controls.THintInfo);
      lHintInfo.HintControl := lLabel;

      lShowHint(lHintStr, lCanShow, lHintInfo);

      Assert.AreEqual(1, lApi.NotificationCalls);
      Assert.AreEqual('Long help text', lApi.LastDisplayString);
    finally
      lController.Free;
    end;
  finally
    Application.OnHint := nil;
    Application.Hint := lOriginalHintText;
    Application.OnHint := lOriginalHint;
    Application.OnShowHint := lOriginalShowHint;
    lForm.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TAccessibilityHintTests);

end.
