unit MaxLogic.Accessibility.Manager.Tests;

interface

uses
  Vcl.StdCtrls,
  DUnitX.TestFramework;

const
  cApplicationRunChildSwitch = '--application-run-child';

// Runs the TAccessibilityManager.Run scenario of RunInstallsCurrentFormsAndUninstallsAfterApplicationRun in this fresh
// process and returns the child exit code.
function RunApplicationRunChild: Integer;
// True for the command-line switch of a VCL shutdown probe child (the *SurviveManagerFinalization tests).
function IsManagerShutdownChildSwitch(const aSwitch: string): Boolean;
// Installs the shutdown probe of aSwitch in this fresh process. Application owns the probe, which sets the process
// exit code during Vcl.Forms finalization; the child runs no DUnitX test, so no test result can mask that exit code.
procedure StartManagerShutdownChild(const aSwitch: string);

type
  TActionMenuReentryPoint = (rpUia, rpMsaa, rpListener, rpForward, rpTimer, rpNotification, rpMappingRelease,
    rpProviderDisconnect);
  TIdleTeardownTarget = (ittUninstall, ittControl, ittListener);
  TInstallReentryOuter = (ioUninstall, ioDestroyForm, ioInstallApplication, ioInstallForm,
    ioInstallFormWithApplication);
  TNativeLabelInput = (nliLabeledEdit, nliEdit, nliEditableCombo, nliComboChild, nliListCombo,
    nliExplicitOverStatic, nliMemo, nliStatic, nliInferred, nliUnlabeled, nliRichEdit, nliListBox);

  TNativeLabelCollection = (nlcListBox, nlcCheckListBox, nlcTreeView, nlcListView);

  TNativeLabelClearRecovery = (nlcrUninstall, nlcrRevision, nlcrRecreate);
  TNativeLabelRecreation = (nlrwInput, nlrwParent, nlrwForm);
  TGetObjectWindow = (gowForm, gowStatusBar, gowGrid, gowGroupBox);
  TFocusEntryCase = (
    feTabControl, feGroupBox, feGroupBoxChild, feRadioGroup, feNestedRadioGroup,
    feEdit, feLabeledEdit, feComboBox, feButton, feBitBtn,
    feMemo, feListBox, feCheckListBox, feCheckBox, feRadioButton,
    fePanel, fePanelChild, feTabSheetChild, feToolBar, feStatusBar,
    feTabControlChild, feFrameChild, feOwnedTabControl, feStockTabControl, fePageControl,
    feStringGrid, feAdvStringGrid, feStaticText, feActionToolBar, feDrawGrid);

  TGridRecreationTrigger = (grGrid, grParent, grForm, grMouse, grKey, grEnter, grEditorOpen, grNested,
    grRepeated);
  TGridRecreationFocus = (gfGrid, gfEdit, gfNone);

  TGridRecreationTarget = (gtGridA, gtGridB, gtPanelA, gtPanelB, gtForm, gtPopupOwner, gtNested, gtRepeated);

  [TestFixture]
  [Category('AccessibilityManager')]
  TAccessibilityManagerTests = class
  public
    // Uninstalls the manager and drops the providers and observers that test UIA mocks recorded, so the per-test
    // leak monitor sees the mocks and their provider trees released.
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('Labeled edit', 'nliLabeledEdit')]
    [TestCase('Explicit label', 'nliEdit')]
    [TestCase('Editable combo', 'nliEditableCombo')]
    [TestCase('Editable combo child', 'nliComboChild')]
    [TestCase('List combo', 'nliListCombo')]
    [TestCase('Explicit label takes precedence', 'nliExplicitOverStatic')]
    [TestCase('Memo', 'nliMemo')]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesExposeExplicitNamesAndClearOnUninstall(aInput: TNativeLabelInput);
    [Test]
    [TestCase('List box', 'nlcListBox')]
    [TestCase('Check list box', 'nlcCheckListBox')]
    [TestCase('Tree view', 'nlcTreeView')]
    [TestCase('List view', 'nlcListView')]
    [Category('NativeLabelNames,NativeCollectionLabels')]
    procedure NativeLabelNamesFollowNativeCollectionLabel(aCollection: TNativeLabelCollection);
    [Test]
    [TestCase('List box', 'nlcListBox')]
    [TestCase('Check list box', 'nlcCheckListBox')]
    [TestCase('Tree view', 'nlcTreeView')]
    [TestCase('List view', 'nlcListView')]
    [Category('NativeLabelNames,NativeCollectionLabels')]
    procedure NativeLabelNamesInferOnlyUnambiguousCollectionLabel(aCollection: TNativeLabelCollection);
    [Test]
    [TestCase('List box', 'nlcListBox')]
    [TestCase('Check list box', 'nlcCheckListBox')]
    [Category('NativeLabelNames,ListBoxPerformance,NativeCollectionLabels')]
    procedure NativeLabeledListNavigationDoesNotSynchronize(aCollection: TNativeLabelCollection);
    [Test]
    [TestCase('ListBox No label', 'nlcListBox,0')]
    [TestCase('ListBox Opt-out beside label', 'nlcListBox,1')]
    [TestCase('ListBox Distant label', 'nlcListBox,2')]
    [TestCase('ListBox Explicit label', 'nlcListBox,3')]
    [TestCase('CheckListBox No label', 'nlcCheckListBox,0')]
    [TestCase('CheckListBox Opt-out beside label', 'nlcCheckListBox,1')]
    [TestCase('CheckListBox Distant label', 'nlcCheckListBox,2')]
    [TestCase('CheckListBox Explicit label', 'nlcCheckListBox,3')]
    [TestCase('TreeView No label', 'nlcTreeView,0')]
    [TestCase('TreeView Opt-out beside label', 'nlcTreeView,1')]
    [TestCase('TreeView Distant label', 'nlcTreeView,2')]
    [TestCase('TreeView Explicit label', 'nlcTreeView,3')]
    [TestCase('ListView No label', 'nlcListView,0')]
    [TestCase('ListView Opt-out beside label', 'nlcListView,1')]
    [TestCase('ListView Distant label', 'nlcListView,2')]
    [TestCase('ListView Explicit label', 'nlcListView,3')]
    [Category('NativeCollectionLabels,ListBoxPerformance,CollectionResizeBudget')]
    procedure NativeCollectionLabelsResizeWithoutRescan(aCollection: TNativeLabelCollection; aScenario: Integer);
    [Test]
    [TestCase('List box', 'nlcListBox')]
    [TestCase('Check list box', 'nlcCheckListBox')]
    [Category('NativeLabelNames,NativeCollectionLabels,CollectionHookUpgrade')]
    procedure NativeCollectionLabelsUpgradePopulatedListHook(aCollection: TNativeLabelCollection);
    [Test]
    [TestCase('Source created first', 'True')]
    [TestCase('Destination created first', 'False')]
    [Category('NativeLabelNames,NativeCollectionLabels,CollectionReparent')]
    procedure NativeCollectionLabelsFollowTreeAcrossInstalledForms(aSourceFirst: Boolean);
    [Test]
    [Category('NativeLabelNames,NativeCollectionLabels,CollectionInitialNameEvent')]
    procedure NativeCollectionLabelsEstablishRuntimeWindowNameSilently;
    [Test]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesAnnotateInferredEditAndPreserveUnqualifiedInputs;
    [Test]
    [TestCase('Edit with label on the left', 'False')]
    [TestCase('Memo with label above', 'True')]
    [Category('NativeLabelNames,AdjacentNativeLabelNames')]
    procedure NativeLabelNamesFollowAdjacentLabel(aMemo: Boolean);
    [Test]
    [Category('NativeLabelNames,AdjacentNativeLabelNames')]
    procedure NativeLabelNamesSelectUnambiguousUnlinkedLabel;
    [Test]
    [TestCase('Hidden explicit label on edit', 'False,0')]
    [TestCase('Empty explicit label on edit', 'False,1')]
    [TestCase('Cross-container explicit label on edit', 'False,2')]
    [TestCase('Hidden explicit label on memo', 'True,0')]
    [TestCase('Empty explicit label on memo', 'True,1')]
    [TestCase('Cross-container explicit label on memo', 'True,2')]
    [Category('NativeLabelNames,NativeExplicitLabelBlocksInference,LabeledBy')]
    procedure NativeLabelNamesDoNotInferWithUnusableExplicitLabel(aMemo: Boolean; aScenario: Integer);
    [Test]
    [TestCase('Edit', '0')]
    [TestCase('Memo', '1')]
    [TestCase('Rich edit', '2')]
    [TestCase('Labeled edit', '3')]
    [TestCase('Editable combo box', '4')]
    [TestCase('List combo box', '5')]
    [Category('LabeledBy,ScannerLabelCompatibility')]
    procedure ScannerLabelCompatibilityPreservesFrameworkAndAgentNames(aInput: Integer);
    [Test]
    [Category('NativeLabelNames,MemoNativeRouting,RichEditNativeRouting')]
    procedure NativeLabelNamesOptOutLeavesMemoAndRichEditNative;
    [Test]
    [Category('NativeLabelNames,MemoNativeRouting')]
    procedure NativeMemoLabelFollowsCaptionRelationAndRecreatedWindow;
    [Test]
    [Category('NativeLabelNames,MemoNativeRouting,MemoAnnotationBaseline')]
    [TestCase('Install', 'False')]
    [TestCase('Recreate after a failed initial annotation', 'True')]
    procedure NativeMemoAnnotationBaselineDoesNotPublishNameChange(aRecreate: Boolean);
    [Test]
    [Category('MemoNativeRouting,MemoValueEvents')]
    procedure NativeMemoTextChangeUsesOnlyNativeValueEvents;
    [Test]
    [TestCase('MSAA', 'False')]
    [TestCase('UIA', 'True')]
    [Category('NativeLabelNames,MemoNativeRouting,RichEditNativeRouting')]
    procedure FormInstallForwardsBothGetObjectIdRepresentationsToNativeRichEdit(aUia: Boolean);
    [Test]
    [Category('NativeLabelNames,MemoNativeRouting,RichEditNativeRouting')]
    procedure NativeRichEditExposesLinkedLabelAndNativeValueWithoutFocusHint;
    [Test]
    [Category('NativeLabelNames,MemoNativeRouting,RichEditNativeRouting')]
    procedure NativeRichEditFollowsAdjacentLabel;
    [Test]
    [TestCase('Linked', 'True')]
    [TestCase('Adjacent', 'False')]
    [Category('NativeLabelNames,MemoNativeRouting,RichEditNativeRouting')]
    procedure NativeRichEditClearsNameOnUninstallAndLabelChange(aLinked: Boolean);
    [Test]
    [Category('NativeCheckListState')]
    procedure NativeCheckListBoxExposesCheckAndGrayedStatesViaMsaa;
    [Test]
    [Category('NativeCheckListState')]
    procedure NativeCheckListBoxToggleRaisesStateChangeWinEvent;
    [Test]
    [Category('NativeCheckListState')]
    procedure NativeCheckListBoxScrolledClickRaisesAbsoluteChildIdStateChange;
    [Test]
    [Category('NativeCheckListState')]
    procedure NativeCheckListBoxRecreateWndReattachesStateAnnotation;
    [Test]
    [Category('NativeCheckListState')]
    procedure NativeCheckListBoxItemMutationsLeaveNoStaleState;
    [Test]
    [Category('NativeCheckListState,ListBoxPerformance')]
    procedure NativeCheckListBoxNavigationDoesNotWriteStateAnnotations;
    [Test]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesHandleUnavailableCom;
    [Test]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesAllowInstalledFormDestruction;
    [Test]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesUpdateBeforeNameWinEvent;
    [Test]
    [TestCase('Move or hide', 'False')]
    [TestCase('Free label', 'True')]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesFollowLabelRelation(aFreeLabel: Boolean);
    [Test]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesFollowBoundCaption;
    [Test]
    [TestCase('Batch failure then uninstall', 'True,nlcrUninstall')]
    [TestCase('Clear failure then uninstall', 'False,nlcrUninstall')]
    [TestCase('Clear failure then revision', 'False,nlcrRevision')]
    [TestCase('Clear failure then recreation', 'False,nlcrRecreate')]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesRetainFailedClear(aBatchFails: Boolean; aRecovery: TNativeLabelClearRecovery);
    [Test]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesSkipClearAfterFailedSet;
    [Test]
    [TestCase('Input HWND', 'nlrwInput')]
    [TestCase('Parent HWND', 'nlrwParent')]
    [TestCase('Form HWND', 'nlrwForm')]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesFollowRecreatedWindow(aRecreation: TNativeLabelRecreation);
    [Test]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesFollowFirstTabActivation;
    [Test]
    [TestCase('Bound edit', 'False')]
    [TestCase('Adjacent label', 'True')]
    [Category('NativeLabelNames,NativeLabelListIdle')]
    procedure NativeLabelNamesStayIdleDuringNativeInput(aInferred: Boolean);
    [Test]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesAllowReentrantIdle;
    [Test]
    [Category('NativeLabelNames')]
    procedure NativeLabelNamesAreVisibleAcrossProcesses;
    [Test]
    [Category('NativeLabelNames,NativeLabelNamesCrossProcessChild')]
    procedure NativeLabelNamesCrossProcessChild;
    [Test]
    [Category('ProviderThreading')]
    procedure RealUiaGridCallsRunOnVclMainThread;
    [Test]
    procedure ApplicationInstallDiscoversFutureFormsAndChainsActiveFormChange;
    [Test]
    [TestCase('NonForwarding', 'False')]
    [TestCase('Forwarding', 'True')]
    [Category('AccessibilityManager,ManagerEventShutdown,ActiveFormDiscovery')]
    procedure ApplicationDiscoversActiveFormUnderReplacement(aForward: Boolean);
    [Test]
    [TestCase('InstallCompletes', 'False')]
    [TestCase('DeferredUninstall', 'True')]
    [Category('AccessibilityManager,InstallReentrancy,ActiveFormDiscovery')]
    procedure ActiveFormHandlerReplacedDuringInstall(aUninstall: Boolean);
    [Test]
    [Category('T112Performance')]
    procedure ApplicationActiveFormChangeTouchesOnlyActiveFutureFormAtScale;
    [Test]
    procedure ApplicationInstallWithCustomRegistryDiscoversFutureTmsForms;
    [Test]
    procedure ApplicationInstallWithCustomRegistryScansCurrentTmsForms;
    [Test]
    [Category('AccessibilityManager,AdapterRegistrars')]
    procedure ApplicationInstallComposesDefaultsAndAdditionalAdapterRegistrars;
    [Test]
    [Category('AccessibilityManager,AdapterRegistrars')]
    procedure ApplicationInstallWithSameAdapterRegistrarsIsIdempotent;
    [Test]
    procedure DemoEnableToggleInstallsUninstallsAndSyncsCurrentAndFutureForms;
    [Test]
    procedure ApplicationCustomRegistryRejectsDefaultFormInstall;
    [Test]
    procedure ApplicationRegistrySwitchRequiresUninstall;
    [Test]
    procedure ApplicationCustomRegistryRejectsInstalledDefaultFormWithoutPartialHook;
    [Test]
    procedure DefaultFormInstallLeavesTmsGridOnDefaultRegistry;
    [Test]
    procedure ApplicationInstallScansCurrentFormsAndIsIdempotent;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuSpeech')]
    procedure ApplicationInstallAnnouncesActionBarSelectionAndUnhooksCleanly;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime')]
    procedure ChainedActionMenuHookPassivatesAndForwards;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime')]
    procedure TopActionMenuHookRestoresPreviousWindowProc;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime')]
    procedure ChainedActionMenuHookIsFreedWithControl;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime')]
    procedure ReinstallAddsFreshActionMenuHookAbovePassiveChain;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime')]
    procedure ActionMenuHookSurvivesReentrantUninstallDuringForwarding;
    [TestCase('BareInstalled', 'False,False')]
    [TestCase('BareUninstalled', 'False,True')]
    [TestCase('CoveredInstalled', 'True,False')]
    [TestCase('CoveredUninstalled', 'True,True')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime')]
    procedure FrameworkWindowHooksSurviveFinalization(aCovered, aUninstallFirst: Boolean);
    [Test]
    [Category('AccessibilityManager,ManagerEventShutdown')]
    procedure ApplicationEventsSurviveManagerFinalization;
    [Test]
    [Category('AccessibilityManager,ManagerEventShutdown')]
    procedure PreFrameworkHandlersSurviveManagerFinalization;
    [Test]
    [Category('AccessibilityManager,ManagerEventShutdown,ActiveFormDiscovery')]
    procedure NonForwardingActiveFormHandlerSurvivesFinalization;
    [Test]
    [Category('AccessibilityManager,ManagerEventShutdown,ManagerEventShutdownHaltChild')]
    procedure HaltDuringInstallCalloutExitsCleanly;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime')]
    procedure PassiveScannerHookSurvivesNestedDispatch;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime')]
    procedure ActionMenuSelectionChecksClientsOnce;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ProviderBoundaryFailures')]
    procedure ActionMenuWinEventFailureIsLoggedAndLeavesNextSelectionUsable;
    [TestCase('UIA', 'rpUia')]
    [TestCase('MSAA', 'rpMsaa')]
    [TestCase('Listener', 'rpListener')]
    [TestCase('Forward', 'rpForward')]
    [TestCase('ForwardedTimer', 'rpTimer')]
    [TestCase('Notification', 'rpNotification')]
    [TestCase('MappingRelease', 'rpMappingRelease')]
    [TestCase('ProviderDisconnect', 'rpProviderDisconnect')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime')]
    procedure ActionMenuReentrySequences(aPoint: TActionMenuReentryPoint);
    [TestCase('Uninstall', 'ioUninstall')]
    [TestCase('DestroyForm', 'ioDestroyForm')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime,InstallReentrancy')]
    procedure InstallReentryDuringTeardownIsMemorySafe(aOuter: TInstallReentryOuter);
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime,InstallReentrancy')]
    procedure InstallOnEveryDisconnectDuringUninstallTerminates;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime,InstallReentrancy')]
    procedure HintDispatchUninstallReleasesControllerOnce;
    // The second value is the exact number of generated cases: callouts x 7 nested actions x live deliveries.
    [TestCase('Uninstall', 'ioUninstall,84')]
    [TestCase('InstallApplication', 'ioInstallApplication,14')]
    [TestCase('InstallForm', 'ioInstallForm,14')]
    [TestCase('InstallFormWithApplication', 'ioInstallFormWithApplication,14')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime,InstallReentrancy')]
    procedure NestedManagerCallsFollowSerializationTable(aOuter: TInstallReentryOuter; aExpectedCases: Integer);
    [TestCase('InstallApplication', 'ioInstallApplication')]
    [TestCase('InstallForm', 'ioInstallForm')]
    [TestCase('InstallFormWithApplication', 'ioInstallFormWithApplication')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime,InstallReentrancy')]
    procedure DeferredUninstallRunsWhenInstallBodyRaises(aOuter: TInstallReentryOuter);
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime,InstallReentrancy')]
    procedure ApplicationScanInstallsFormShiftedByDestroyedForm;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuHookLifetime,InstallReentrancy')]
    procedure ApplicationScanTerminatesWhenCalloutsKeepCreatingForms;

    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuSpeech')]
    procedure ApplicationInstallPublishesActionPopupSelectionThroughMsaa;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus')]
    procedure ActionPopupMsaaQueriesUseVclChildIds;
    [TestCase('Location', 'Location')]
    [TestCase('Description', 'Description')]
    [TestCase('Help', 'Help')]
    [TestCase('Value', 'Value')]
    [TestCase('Select', 'Select')]
    [TestCase('DefaultAction', 'DefaultAction')]
    [TestCase('DoDefaultAction', 'DoDefaultAction')]
    [TestCase('Child', 'Child')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus')]
    procedure ActionPopupMsaaMembersUseVclChildIds(const aMember: string);
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus')]
    procedure ActionPopupMsaaUsesContextItems;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus')]
    procedure ActionPopupMsaaValidatesNumericChildIds;
    [TestCase('Enabled', 'Enabled,Execute')]
    [TestCase('Disabled', 'Disabled,Unavailable')]
    [TestCase('HiddenAction', 'HiddenAction,Unavailable')]
    [TestCase('HiddenClient', 'HiddenClient,Unavailable')]
    [TestCase('Separator', 'Separator,Unavailable')]
    [TestCase('Submenu', 'Submenu,Open')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus')]
    procedure ActionPopupMsaaDefaultActionAvailability(const aState, aExpectedAction: string);
    [TestCase('NaN', 'NaN')]
    [TestCase('PositiveInfinity', 'PositiveInfinity')]
    [TestCase('NegativeInfinity', 'NegativeInfinity')]
    [TestCase('Fraction', 'Fraction')]
    [TestCase('OutOfRange', 'OutOfRange')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus')]
    procedure ActionPopupMsaaRejectsInvalidDoubleChildIds(const aInput: string);
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus')]
    procedure ActionMainMenuMsaaRefusesDefaultActionOnDisabledForm;
    [TestCase('MDI child behind modal', 'MdiChild')]
    [TestCase('ParentWindow host behind modal', 'ParentWindow')]
    [TestCase('Hosted form with disabled HWND', 'DisabledChildWindow')]
    [TestCase('Hidden form', 'Hidden')]
    [TestCase('Reachable form', 'Reachable')]
    [TestCase('Top-level form behind modal', 'TopLevel')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus,ActionMenuReachability,Msaa')]
    procedure ActionMainMenuMsaaDefaultActionRespectsReachability(const aLayout: string);
    [TestCase('During modal', 'Modal')]
    [TestCase('After closing', 'Closed')]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus,ActionMenuReachability,Msaa')]
    procedure ActionPopupMsaaRefusesDefaultActionWhenUnreachable(const aState: string);
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuChildFocus')]
    procedure ActionPopupRaisesOneFocusEventPerItemMove;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuSpeech')]
    procedure ApplicationInstallAnnouncesParentlessActionBarThroughRootOwner;
    [Test]
    [Category('AccessibilityManager,ActionMenu,ActionMenuSpeech')]
    procedure ApplicationInstallSkipsActionBarSelectionWhenNoUiaClients;
    [Test]
    procedure RunInstallsCurrentFormsAndUninstallsAfterApplicationRun;
    [Test]
    procedure RunUninstallsPartialApplicationInstallWhenInstallFails;
    [Test]
    procedure UninstallIsIdempotent;
    [Test]
    procedure ApplicationInstallSkipsInternalNoActiveForm;
    [Test]
    procedure FormInstallIsScopedAndIdempotent;
    [Test]
    [Category('AccessibilityManager,FormCaptionChangeUsesLiveNameWithoutSupplementalEvents')]
    procedure FormCaptionChangeUsesLiveNameWithoutSupplementalEvents;
    [Test]
    [Category('AccessibilityManager,WindowHandleRecreation')]
    procedure FormWindowRecreationRefreshesProviderHandleAndHostCache;
    [TestCase('Form install, logging off', 'False,False')]
    [TestCase('Form install, logging on', 'False,True')]
    [TestCase('Application install, logging off', 'True,False')]
    [TestCase('Application install, logging on', 'True,True')]
    [Category('AccessibilityManager,A11Y196')]
    procedure InstallLeavesUncreatedWindowsLazy(aAppWide, aLogging: Boolean);
    [TestCase('UI Automation', 'False')]
    [TestCase('MSAA', 'True')]
    [Category('AccessibilityManager,A11Y196,LazyHitTest')]
    procedure HitTestPreservesUncreatedChildWindows(aMsaa: Boolean);
    [Category('AccessibilityManager,A11Y196,LazyHitTest,Msaa,A11Y240')]
    [TestCase('UiaRootObjectId', 'True')]
    [TestCase('OBJID_CLIENT', 'False')]
    procedure MsaaHitTestDescendsIntoNativeChildWindows(aUiaRootFirst: Boolean);
    [Category('AccessibilityManager,LazyHitTest,Msaa,A11Y247')]
    [TestCase('UiaRootObjectId', 'True')]
    [TestCase('OBJID_CLIENT', 'False')]
    procedure MsaaScaledHitTestKeepsLastPhysicalPixelInsideControl(aUiaRootFirst: Boolean);
    [Category('AccessibilityManager,LazyHitTest,Msaa,A11Y247')]
    [TestCase('100% UiaRootObjectId', '100,101,103,True')]
    [TestCase('100% OBJID_CLIENT', '100,101,103,False')]
    [TestCase('100% negative UiaRootObjectId', '100,-517,-389,True')]
    [TestCase('100% negative OBJID_CLIENT', '100,-517,-389,False')]
    [TestCase('125% UiaRootObjectId', '125,101,103,True')]
    [TestCase('125% OBJID_CLIENT', '125,101,103,False')]
    [TestCase('125% negative UiaRootObjectId', '125,-517,-389,True')]
    [TestCase('125% negative OBJID_CLIENT', '125,-517,-389,False')]
    [TestCase('150% UiaRootObjectId', '150,101,103,True')]
    [TestCase('150% OBJID_CLIENT', '150,101,103,False')]
    [TestCase('150% negative UiaRootObjectId', '150,-517,-389,True')]
    [TestCase('150% negative OBJID_CLIENT', '150,-517,-389,False')]
    [TestCase('175% UiaRootObjectId', '175,101,103,True')]
    [TestCase('175% OBJID_CLIENT', '175,101,103,False')]
    [TestCase('175% negative UiaRootObjectId', '175,-517,-389,True')]
    [TestCase('175% negative OBJID_CLIENT', '175,-517,-389,False')]
    [TestCase('200% UiaRootObjectId', '200,101,103,True')]
    [TestCase('200% OBJID_CLIENT', '200,101,103,False')]
    [TestCase('200% negative UiaRootObjectId', '200,-517,-389,True')]
    [TestCase('200% negative OBJID_CLIENT', '200,-517,-389,False')]
    [TestCase('225% UiaRootObjectId', '225,101,103,True')]
    [TestCase('225% OBJID_CLIENT', '225,101,103,False')]
    [TestCase('225% negative UiaRootObjectId', '225,-517,-389,True')]
    [TestCase('225% negative OBJID_CLIENT', '225,-517,-389,False')]
    [TestCase('300% UiaRootObjectId', '300,101,103,True')]
    [TestCase('300% OBJID_CLIENT', '300,101,103,False')]
    [TestCase('300% negative UiaRootObjectId', '300,-517,-389,True')]
    [TestCase('300% negative OBJID_CLIENT', '300,-517,-389,False')]
    procedure MsaaScaledHitTestAndLocationFollowWindowPixelGrid(aScalePercent, aFormLeft, aFormTop: Integer;
      aUiaRootFirst: Boolean);
    [Category('AccessibilityManager,LazyHitTest,Msaa,A11Y247')]
    [TestCase('UiaRootObjectId', 'True')]
    [TestCase('OBJID_CLIENT', 'False')]
    procedure MsaaScaleMapsLastPixelOfBorderlessFormAt150Percent(aUiaRootFirst: Boolean);
    [Category('AccessibilityManager,LazyHitTest,Msaa,A11Y247')]
    [TestCase('UiaRootObjectId', 'True')]
    [TestCase('OBJID_CLIENT', 'False')]
    procedure MsaaScaleMapsTwoPixelWideWindowAt300Percent(aUiaRootFirst: Boolean);
    [Test]
    [Category('AccessibilityManager,A11Y196')]
    procedure WindowlessEmptyMemoAndListBoxStayOutOfTree;
    [Test]
    [Category('AccessibilityManager,WindowHandleRecreation,A11Y196')]
    procedure InitiallyLazyWindowsBindOnFirstShowAndRecreation;
    [Test]
    [Category('AccessibilityManager,WindowHandleRecreation,A11Y196')]
    procedure StreamedRadioGroupBindsNewButtonsAtFirstShow;
    [Test]
    [Category('AccessibilityManager,WindowHandleRecreation,ControlWindowRecreationRetainsProviderBehaviorAndTeardownSafety')]
    procedure ControlWindowRecreationRetainsProviderBehaviorAndTeardownSafety;
    [Test]
    [Category('AccessibilityManager,WindowHandleRecreation,WindowRoots,HostedGridHandleGap')]
    [TestCase('VCL cells', 'False,False,False')]
    [TestCase('VCL rows', 'False,True,False')]
    [TestCase('TMS cells', 'True,False,False')]
    [TestCase('VCL cells during parent recreation', 'False,False,True')]
    [TestCase('TMS cells during parent recreation', 'True,False,True')]
    procedure HostedGridKeepsSemanticItemsBetweenWindowHandles(aUseTms, aRowSelect, aRecreateParent: Boolean);
    [Test]
    [Category('WindowRoots,WindowHandleRecreation,ManagerFocusRouting')]
    [TestCase('VCL cell', 'False,False,False,False')]
    [TestCase('VCL row', 'False,True,False,False')]
    [TestCase('TMS cell', 'True,False,False,False')]
    [TestCase('VCL editor open', 'False,False,True,False')]
    [TestCase('TMS editor open', 'True,False,True,False')]
    [TestCase('VCL mouse callback', 'False,False,False,True')]
    [TestCase('TMS mouse callback', 'True,False,False,True')]
    procedure HostedGridRecreationPublishesOneFocusedItem(aUseTms, aRowSelect, aEditorOpen,
      aMouseCallback: Boolean);
    [Test]
    [Category('WindowHandleRecreation,HostedGridRecreationMatrix')]
    [TestCase('VCL Grid from Grid', 'False,grGrid,gfGrid')]
    [TestCase('VCL Grid from Edit', 'False,grGrid,gfEdit')]
    [TestCase('VCL Grid from None', 'False,grGrid,gfNone')]
    [TestCase('VCL Parent from Grid', 'False,grParent,gfGrid')]
    [TestCase('VCL Parent from Edit', 'False,grParent,gfEdit')]
    [TestCase('VCL Parent from None', 'False,grParent,gfNone')]
    [TestCase('VCL Form from Grid', 'False,grForm,gfGrid')]
    [TestCase('VCL Form from Edit', 'False,grForm,gfEdit')]
    [TestCase('VCL Form from None', 'False,grForm,gfNone')]
    [TestCase('VCL Mouse from Grid', 'False,grMouse,gfGrid')]
    [TestCase('VCL Mouse from Edit', 'False,grMouse,gfEdit')]
    [TestCase('VCL Mouse from None', 'False,grMouse,gfNone')]
    [TestCase('VCL Key from Grid', 'False,grKey,gfGrid')]
    [TestCase('VCL Key from Edit', 'False,grKey,gfEdit')]
    [TestCase('VCL Key from None', 'False,grKey,gfNone')]
    [TestCase('VCL Enter from Grid', 'False,grEnter,gfGrid')]
    [TestCase('VCL Enter from Edit', 'False,grEnter,gfEdit')]
    [TestCase('VCL Enter from None', 'False,grEnter,gfNone')]
    [TestCase('VCL EditorOpen from Grid', 'False,grEditorOpen,gfGrid')]
    [TestCase('VCL EditorOpen from Edit', 'False,grEditorOpen,gfEdit')]
    [TestCase('VCL EditorOpen from None', 'False,grEditorOpen,gfNone')]
    [TestCase('VCL Nested from Grid', 'False,grNested,gfGrid')]
    [TestCase('VCL Nested from Edit', 'False,grNested,gfEdit')]
    [TestCase('VCL Nested from None', 'False,grNested,gfNone')]
    [TestCase('VCL Repeated from Grid', 'False,grRepeated,gfGrid')]
    [TestCase('VCL Repeated from Edit', 'False,grRepeated,gfEdit')]
    [TestCase('VCL Repeated from None', 'False,grRepeated,gfNone')]
    [TestCase('TMS Grid from Grid', 'True,grGrid,gfGrid')]
    [TestCase('TMS Grid from Edit', 'True,grGrid,gfEdit')]
    [TestCase('TMS Grid from None', 'True,grGrid,gfNone')]
    [TestCase('TMS Parent from Grid', 'True,grParent,gfGrid')]
    [TestCase('TMS Parent from Edit', 'True,grParent,gfEdit')]
    [TestCase('TMS Parent from None', 'True,grParent,gfNone')]
    [TestCase('TMS Form from Grid', 'True,grForm,gfGrid')]
    [TestCase('TMS Form from Edit', 'True,grForm,gfEdit')]
    [TestCase('TMS Form from None', 'True,grForm,gfNone')]
    [TestCase('TMS Mouse from Grid', 'True,grMouse,gfGrid')]
    [TestCase('TMS Mouse from Edit', 'True,grMouse,gfEdit')]
    [TestCase('TMS Mouse from None', 'True,grMouse,gfNone')]
    [TestCase('TMS Key from Grid', 'True,grKey,gfGrid')]
    [TestCase('TMS Key from Edit', 'True,grKey,gfEdit')]
    [TestCase('TMS Key from None', 'True,grKey,gfNone')]
    [TestCase('TMS Enter from Grid', 'True,grEnter,gfGrid')]
    [TestCase('TMS Enter from Edit', 'True,grEnter,gfEdit')]
    [TestCase('TMS Enter from None', 'True,grEnter,gfNone')]
    [TestCase('TMS EditorOpen from Grid', 'True,grEditorOpen,gfGrid')]
    [TestCase('TMS EditorOpen from Edit', 'True,grEditorOpen,gfEdit')]
    [TestCase('TMS EditorOpen from None', 'True,grEditorOpen,gfNone')]
    [TestCase('TMS Nested from Grid', 'True,grNested,gfGrid')]
    [TestCase('TMS Nested from Edit', 'True,grNested,gfEdit')]
    [TestCase('TMS Nested from None', 'True,grNested,gfNone')]
    [TestCase('TMS Repeated from Grid', 'True,grRepeated,gfGrid')]
    [TestCase('TMS Repeated from Edit', 'True,grRepeated,gfEdit')]
    [TestCase('TMS Repeated from None', 'True,grRepeated,gfNone')]
    procedure HostedGridRecreationSettlesOnCurrentItem(aUseTms: Boolean;
      aTrigger: TGridRecreationTrigger; aFocus: TGridRecreationFocus);
    [Test]
    [Category('WindowHandleRecreation,HostedGridRecreationMatrix')]
    [TestCase('VCL GridA', 'False,gtGridA')]
    [TestCase('VCL GridB', 'False,gtGridB')]
    [TestCase('VCL PanelA', 'False,gtPanelA')]
    [TestCase('VCL PanelB', 'False,gtPanelB')]
    [TestCase('VCL Form', 'False,gtForm')]
    [TestCase('VCL PopupOwner', 'False,gtPopupOwner')]
    [TestCase('VCL Nested', 'False,gtNested')]
    [TestCase('VCL Repeated', 'False,gtRepeated')]
    [TestCase('TMS GridA', 'True,gtGridA')]
    [TestCase('TMS GridB', 'True,gtGridB')]
    [TestCase('TMS PanelA', 'True,gtPanelA')]
    [TestCase('TMS PanelB', 'True,gtPanelB')]
    [TestCase('TMS Form', 'True,gtForm')]
    [TestCase('TMS PopupOwner', 'True,gtPopupOwner')]
    [TestCase('TMS Nested', 'True,gtNested')]
    [TestCase('TMS Repeated', 'True,gtRepeated')]
    procedure HostedGridRecreationTracksEachReplacedWindow(aUseTms: Boolean; aTarget: TGridRecreationTarget);
    [Test]
    [Category('WindowHandleRecreation,HostedGridDeferredFocus')]
    [TestCase('VCL modal key', 'False,0')]
    [TestCase('TMS modal key', 'True,0')]
    [TestCase('VCL modal double click', 'False,1')]
    [TestCase('TMS modal double click', 'True,1')]
    [TestCase('VCL embedded form', 'False,2')]
    [TestCase('TMS embedded form', 'True,2')]
    [TestCase('VCL frame', 'False,3')]
    [TestCase('TMS frame', 'True,3')]
    [TestCase('VCL raising dispatch', 'False,4')]
    [TestCase('TMS raising dispatch', 'True,4')]
    [TestCase('VCL destroy grid', 'False,5')]
    [TestCase('TMS destroy grid', 'True,5')]
    [TestCase('VCL destroy form', 'False,6')]
    [TestCase('TMS destroy form', 'True,6')]
    [TestCase('VCL uninstall', 'False,7')]
    [TestCase('TMS uninstall', 'True,7')]
    [TestCase('VCL pump during recreation', 'False,8')]
    [TestCase('TMS pump during recreation', 'True,8')]
    [TestCase('VCL pump after replacement focus', 'False,9')]
    [TestCase('TMS pump after replacement focus', 'True,9')]
    [TestCase('VCL raising publication', 'False,10')]
    [TestCase('TMS raising publication', 'True,10')]
    [TestCase('VCL application message', 'False,11')]
    [TestCase('TMS application message', 'True,11')]
    [TestCase('VCL swallowed check then Right', 'False,12')]
    [TestCase('TMS swallowed check then Right', 'True,12')]
    [TestCase('VCL swallowed check then entry', 'False,13')]
    [TestCase('TMS swallowed check then entry', 'True,13')]
    [TestCase('VCL swallowed check then click', 'False,14')]
    [TestCase('TMS swallowed check then click', 'True,14')]
    [TestCase('VCL late check', 'False,15')]
    [TestCase('TMS late check', 'True,15')]
    procedure HostedGridDeferredFocusChecksReplacement(aUseTms: Boolean; aScenario: Integer);
    [Test]
    [Category('AccessibilityManager,WindowHandleRecreation')]
    procedure FormRecreationIsSafeWhenAChildIsDestroyedDuringTheTransaction;
    [Test]
    [Category('AccessibilityManager,WindowHandleRecreation,ContainerRecreationDoesNotOverwriteFormRootHandle')]
    procedure ContainerRecreationDoesNotOverwriteFormRootHandle;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization')]
    procedure RuntimeButtonCaptionPublishesNameChangeOnce;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization')]
    procedure RuntimeNonWindowedHintPublishesHelpTextChangeOnce;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,RuntimeEditTextPublishesValueChangeOnce')]
    procedure RuntimeEditTextPublishesValueChangeOnce;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,A11y190')]
    procedure RuntimeMaskingProtectsOldAndNewEditPayloadsAndKeepsNativeRoutes;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,A11y190,A11y190Review')]
    procedure RuntimeMaskedEditPublishesAssociatedLabelNameChanges;
    [Category('AccessibilityManager,A11y190Matrix')]
    [TestCase('VCL edit', 'edit')]
    [TestCase('VCL memo', 'memo')]
    [TestCase('Native edit message', 'native')]
    [TestCase('Native edit style', 'style')]
    [TestCase('Custom edit message only', 'message')]
    [TestCase('Child-accepting edit with native style', 'containerstyle')]
    [TestCase('Child-accepting edit with native character', 'containernative')]
    [TestCase('Child-accepting edit with PasswordChar', 'containerchar')]
    [TestCase('Child-accepting edit with Boolean Password', 'containerboolean')]
    [TestCase('TCurvyEdit forwarding Char shape', 'char')]
    [TestCase('WideChar property', 'wide')]
    [TestCase('AnsiChar property', 'ansi')]
    [TestCase('String property', 'string')]
    [TestCase('Boolean Password property', 'boolean')]
    [TestCase('Boolean IsPassword property', 'ispassword')]
    [TestCase('Boolean PasswordMode property', 'mode')]
    [TestCase('Composite Boolean forwarding', 'composite')]
    [TestCase('Composite public Char forwarding', 'public')]
    [TestCase('Composite sub-object switch', 'nested')]
    [TestCase('Native combo edit', 'combonative')]
    [TestCase('Combo free text and PasswordChar', 'combotext')]
    [TestCase('Combo selected item and PasswordChar', 'comboitem')]
    [TestCase('Native child window', 'childwindow')]
    [TestCase('Native child window password style', 'childstyle')]
    procedure MaskedTextChannelMatrix(const aShape: string);
    [Category('AccessibilityManager,A11y190Matrix,MaskedControlSurvey')]
    [TestCase('TCurvyEdit', 'curvy')]
    [TestCase('TComboBoxEx', 'comboex')]
    [TestCase('Text and Items composite', 'itemschild')]
    [TestCase('Native rich edit composite', 'richchild')]
    procedure MaskedControlSurvey(const aShape: string);
    [Category('AccessibilityManager,A11y190Matrix,MaskedControlSurvey')]
    [TestCase('Panel with forwarded text', 'False')]
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
    [TestCase('TTMSFNCEditButton', 'True')]
{$ENDIF}
    procedure CompositeWithForwardedMaskedText(aFnc: Boolean);
    [Category('AccessibilityManager,A11y190Matrix,MaskedControlSurvey')]
    [TestCase('TCustomEdit', 'TCustomEdit,true')]
    [TestCase('TEdit', 'TEdit,true')]
    [TestCase('TMaskEdit', 'TMaskEdit,true')]
    [TestCase('TLabeledEdit', 'TLabeledEdit,true')]
    [TestCase('TButtonedEdit', 'TButtonedEdit,true')]
    [TestCase('TDBEdit', 'TDBEdit,true')]
    [TestCase('TAdvEdit', 'TAdvEdit,true')]
    [TestCase('TAdvMaskEdit', 'TAdvMaskEdit,true')]
    [TestCase('TAdvEditBtn', 'TAdvEditBtn,true')]
    [TestCase('TAdvIPEdit', 'TAdvIPEdit,true')]
    [TestCase('TAdvSmoothEdit', 'TAdvSmoothEdit,true')]
    [TestCase('TAdvSmoothEditBtn', 'TAdvSmoothEditBtn,true')]
    [TestCase('TAdvDirectoryEdit', 'TAdvDirectoryEdit,true')]
    [TestCase('TAdvFileNameEdit', 'TAdvFileNameEdit,true')]
    [TestCase('TAdvCustomPDFViewer', 'TAdvCustomPDFViewer,false')]
    [TestCase('TAdvPDFViewer', 'TAdvPDFViewer,false')]
    [TestCase('TAdvListBox', 'TAdvListBox,false')]
    [TestCase('TAdvSmoothListBox', 'TAdvSmoothListBox,false')]
    [TestCase('TAdvSmoothComboBox', 'TAdvSmoothComboBox,false')]
    [TestCase('TAdvTreeView', 'TAdvTreeView,false')]
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
    [TestCase('TAdvChartEdit', 'TAdvChartEdit,true')]
    [TestCase('TAdvCloudLookupEdit', 'TAdvCloudLookupEdit,true')]
    [TestCase('TVTEdit', 'TVTEdit,true')]
    [TestCase('TVrStrEdit', 'TVrStrEdit,true')]
    [TestCase('TVrNumEdit', 'TVrNumEdit,true')]
    [TestCase('TTMSFNCEdit', 'TTMSFNCEdit,true')]
    [TestCase('TTMSFNCListBox', 'TTMSFNCListBox,false')]
    [TestCase('TTMSFNCWXCustomPDFViewer', 'TTMSFNCWXCustomPDFViewer,false')]
    [TestCase('TTMSFNCWXPDFViewer', 'TTMSFNCWXPDFViewer,false')]
    [TestCase('TAbCustomZipOutline', 'TAbCustomZipOutline,false')]
    [TestCase('TAbZipOutline', 'TAbZipOutline,false')]
{$ENDIF}
    procedure InstalledMaskPropertySurvey(const aClassName: string; aMasked: Boolean);
    [Category('AccessibilityManager,A11y190Matrix,MaskedControlSurvey')]
    [TestCase('Drop-down list', 'csDropDownList')]
    [TestCase('Owner-draw fixed', 'csOwnerDrawFixed')]
    [TestCase('Owner-draw variable', 'csOwnerDrawVariable')]
    procedure UnmaskedComboListStyle(aStyle: TComboBoxStyle);
    [Test]
    [Category('AccessibilityManager,A11y190Matrix,MaskedControlSurvey')]
    procedure AcceptingContainerProtectsOnlyExactNonEmptyMatch;
    [Test]
    [Category('AccessibilityManager,A11y190Matrix,MaskedControlSurvey')]
    procedure AcceptingContainerKeepsTextMatchingOnlyUnmaskedEdit;
    [Category('AccessibilityManager,A11y190Matrix')]
    [TestCase('VCL containers', 'vcl')]
    [TestCase('Custom text container', 'custom')]
    [TestCase('TMS Office page', 'office')]
    [TestCase('TMS panel', 'advpanel')]
    procedure MaskedDescendantsPreserveContainerAndSiblingText(const aShape: string);
    [Test]
    [Category('AccessibilityManager,A11y190Matrix')]
    procedure UnmaskedTextWrapperKeepsFallbackScannerInclusion;
    [Test]
    [Category('AccessibilityManager,A11y190Matrix')]
    procedure MaskedGetterExceptionDoesNotEchoItsMessage;
    // The per-test leak monitor fails if a raising getter leaves the partial control JSON unreleased.
    [Test]
    [TestCase('Control info', 'control.info')]
    [TestCase('Controls info', 'controls.info')]
    procedure MaskedGetterExceptionReleasesPartialControlInfo(const aCommand: string);
    [Category('AccessibilityManager,A11y190Matrix')]
    [TestCase('Direct child', '1')]
    [TestCase('Grandchild', '2')]
    [TestCase('Beyond depth limit', '3')]
    procedure CompositeReadsSilentInnerEditMask(aDepth: Integer);
    [Test]
    [Category('AccessibilityManager,A11y190Matrix')]
    procedure CompositeStopsAtChildLimit;
    [Test]
    [Category('AccessibilityManager,A11y190Matrix')]
    procedure CompositeEditTextProtectsEchoingHintAndSupportsOptIn;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,RuntimeEnabledChangePublishesStateOnce')]
    procedure RuntimeEnabledChangePublishesStateOnce;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,RuntimeVisibilityPublishesOffscreenOnce')]
    procedure RuntimeVisibilityPublishesOffscreenOnce;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,RuntimeMovePublishesBoundingRectangleOnce')]
    procedure RuntimeMovePublishesBoundingRectangleOnce;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,RuntimeSpecializedProvidersPublishChanges')]
    procedure RuntimeSpecializedProvidersPublishChanges;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,RuntimeDisconnectedChildPublishesNoPropertyChanges')]
    procedure RuntimeDisconnectedChildPublishesNoPropertyChanges;
    [TestCase('Idle uninstall', 'ittUninstall,False')]
    [TestCase('Timer uninstall', 'ittUninstall,True')]
    [TestCase('Idle control destruction', 'ittControl,False')]
    [TestCase('Timer control destruction', 'ittControl,True')]
    [TestCase('Timer listener uninstall', 'ittListener,True')]
    [Category('AccessibilityManager,RuntimePropertySynchronization,IdleCallbackTeardown')]
    procedure RuntimeIdlePropertyCallbackCanRetireProvider(aTarget: TIdleTeardownTarget; aUseTimer: Boolean);
    [TestCase('WinEvent', 'True,False')]
    [TestCase('Covered property event', 'False,False')]
    [TestCase('Covered structure event', 'False,True')]
    [Category('AccessibilityManager,RuntimePropertySynchronization,RuntimeProviderHierarchy,IdleCallbackReview')]
    procedure RuntimeIdleCallbackStopsEventsAfterUninstall(aFromWinEvent, aStructure: Boolean);
    [Test]
    [Category('AccessibilityManager,ProviderBoundaryFailures,ProviderBoundaryComFailures')]
    procedure FormGetObjectExceptionFallsBackAndKeepsBothRoutesUsable;
    [Test]
    [Category('ProviderBoundaryFailures,ManagerProviderFailureReview')]
    procedure RuntimeStateProbeLogsProviderFailureOnce;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,RuntimeIdleReplacementAllowsReinstall')]
    procedure RuntimeIdleReplacementAllowsReinstall;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,IdleHandlerChain')]
    procedure IdleNonForwardingReplacementKeepsRuntimeSync;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,IdleHandlerChain')]
    procedure IdleCoveringHandlersAreEachCalledOnce;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,IdleHandlerChain')]
    procedure IdleCoveringHandlerExceptionLeavesChainUsable;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,IdleHandlerChain')]
    procedure IdleCoveringHandlerCanReinstallDuringDispatch;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,IdleHandlerChain')]
    procedure IdleRestoredChainHandlerDropsHandlersAboveIt;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,IdleHandlerChain')]
    procedure IdleDroppedHandlersStayDroppedAfterUninstall;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,IdleHandlerChain')]
    procedure IdleForeignTopInChainIsCalledOnce;
    [Test]
    [Category('AccessibilityManager,RuntimePropertySynchronization,IdleHandlerChain')]
    procedure IdleChainOverflowDropsOldestHandlers;
    [Test]
    [Category('AccessibilityManager,RuntimeGridMutation')]
    procedure RuntimeStringGridCellMutationPublishesNameOnce;
    [Test]
    [Category('AccessibilityManager,RuntimeGridMutation')]
    procedure RuntimeAdvStringGridCellMutationPublishesNameOnce;
    [Test]
    [Category('A11y190Grid,A11y190Matrix,RuntimePropertySynchronization')]
    procedure RuntimeAdvStringGridMasksCachedNameInEvents;
    [Test]
    [Category('AccessibilityManager,RuntimeGridMutation,RuntimeStringGridShapeMutationReconcilesOnce')]
    procedure RuntimeStringGridShapeMutationReconcilesOnce;
    [Test]
    [Category('AccessibilityManager,RuntimeGridMutation')]
    procedure RuntimeAdvStringGridShapeMutationReconcilesOnce;
    [TestCase('Destroy later form', 'True')]
    [TestCase('Activate later form while reconciling', 'False')]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,IdleCallbackTeardown')]
    procedure RuntimeIdleStructureCallbackCanChangeLaterForms(aDestroy: Boolean);
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeAddedControlJoinsProviderHierarchy')]
    procedure RuntimeAddedControlJoinsProviderHierarchy;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeRemovedControlLeavesProviderHierarchy')]
    procedure RuntimeRemovedControlLeavesProviderHierarchy;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeFreedControlReconciliationIsSafe')]
    procedure RuntimeFreedControlReconciliationIsSafe;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeReparentedControlPreservesProviderIdentity')]
    procedure RuntimeReparentedControlPreservesProviderIdentity;
    [Test]
    [Category('A11Y205,VclAdapters,RuntimeProviderHierarchy')]
    [TestCase('Scroll viewport', 'False,False')]
    [TestCase('Hidden sibling', 'True,False')]
    [TestCase('Border edge', 'False,True')]
    procedure ScrollBoxClipsFrameworkFragmentsWithoutChangingNativeRouting(aProbeHiddenWindow, aProbeBorder: Boolean);
    [Test]
    [Category('A11Y205,RuntimeProviderHierarchy,WindowRoots')]
    procedure DockedSubtreePreservesIdentityAndRoutesItsNativeWindow;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeReparentedControlSurvivesOldParentRemoval')]
    procedure RuntimeReparentedControlSurvivesOldParentRemoval;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,WindowRoots')]
    procedure RuntimeHierarchyRescanDoesNotReinsertHostedGrid;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeNestedReparentSurvivesOldAncestorRemoval')]
    procedure RuntimeNestedReparentSurvivesOldAncestorRemoval;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeStatusBarChildSurvivesOldParentRemoval')]
    procedure RuntimeStatusBarChildSurvivesOldParentRemoval;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeNestedRemovalAndUninstallAreSafe')]
    procedure RuntimeNestedRemovalAndUninstallAreSafe;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeWindowedControlReaddRebindsProviderHook')]
    procedure RuntimeWindowedControlReaddRebindsProviderHook;
    [Test]
    [Category('AccessibilityManager,RuntimeProviderHierarchy,RuntimeDisconnectedMappedProviderLeavesNoStaleSibling')]
    procedure RuntimeDisconnectedMappedProviderLeavesNoStaleSibling;
    [Test]
    [Category('AccessibilityManager,DynamicLabeledBy,LabeledBy,RuntimeExplicitLabeledByReassignmentPublishesRelationshipOnce')]
    procedure RuntimeExplicitLabeledByReassignmentPublishesRelationshipOnce;
    [Test]
    [Category('AccessibilityManager,DynamicLabeledBy,LabeledBy,RuntimeLabeledByTracksGeometryAmbiguityAndRemoval')]
    procedure RuntimeLabeledByTracksGeometryAmbiguityAndRemoval;
    [Test]
    [Category('AccessibilityManager,DynamicLabeledBy,LabeledBy,RuntimeLabeledEditAdditionAndReparentingStayCurrent')]
    procedure RuntimeLabeledEditAdditionAndReparentingStayCurrent;
    [Test]
    procedure FormInstallWithCustomRegistryUsesTmsProviderThroughWmGetObject;
    [Test]
    [Category('AccessibilityManager,AdapterRegistrars')]
    procedure FormInstallWithSameAdapterRegistrarsIsIdempotent;
    [Test]
    procedure FormRegistrySwitchRequiresUninstall;
    [Test]
    procedure FormCustomRegistryRejectsActiveDefaultApplicationInstall;
    [Test]
    procedure FormInstallHandlesUiaGetObjectThroughDefaultProvider;
    [Test]
    procedure FormInstallHandlesChildUiaGetObjectThroughFrameworkProvider;
    [Test]
    procedure FormInstallWalksFrameworkProviderChildrenWithoutProviderNavigation;
    [Test]
    procedure FormInstallChildHookLookupScalesWithHookCount;
    [Test]
    procedure UninstallRetainsLaterHookedControlsWithoutLinearRetainedListScans;
    [Test]
    procedure FormInstallSkipsChildUiaGetObjectForUnpublishedLayoutProvider;
    [Test]
    procedure FormInstallHandlesChildContainerHitTestingForNonWindowedLabel;
    [Test]
    procedure FormInstallLeavesCheckBoxAndRadioButtonNativeGetObject;
    [Test]
    procedure FormInstallLeavesListBoxNativeGetObjectForNativeHwndSpeech;
    [Test]
    procedure FormInstallLeavesUnsupportedFocusableControlNativeGetObject;
    [Test]
    procedure FormInstallPreservesNativeMsaaSemanticsForStandardHwndControls;
    [Test]
    [Category('AccessibilityManager,ManagerFocusRouting')]
    procedure FormInstallExposesPageControlTabHeadersThroughUiaFormProvider;
    [Test]
    [Category('AccessibilityManager,ManagerFocusRouting')]
    [TestCase('UIA', '-25')]
    [TestCase('MSAA', '-4')]
    procedure FormInstallLeavesPageControlNativeGetObject(aObjectId: Integer);
    [Category('AccessibilityManager,ManagerFocusRouting,Msaa,A11Y203')]
    [TestCase('UiaRootObjectId', 'True')]
    [TestCase('OBJID_CLIENT', 'False')]
    procedure NativeWindowObjectNavigationReachesSiblingWindows(aUiaRootFirst: Boolean);
    [Test]
    [Category('AccessibilityManager,ManagerFocusRouting')]
    [TestCase('Page control', 'false')]
    [TestCase('String grid', 'true')]
    procedure FormInstallIgnoresSyntheticPageControlAndGridEntry(aUseGrid: Boolean);
    [Test]
    [Category('AccessibilityManager,ManagerFocusRouting,WindowRoots')]
    [TestCase('Cell selection', 'false')]
    [TestCase('Row selection', 'true')]
    procedure HostedGridEntryPublishesFocusForTheCurrentItem(aRowSelect: Boolean);
    [Test]
    [Category('ManagerFocusRouting,A11Y195')]
    [TestCase('VCL cell', 'False,False,Entry')]
    [TestCase('VCL row', 'False,True,Entry')]
    [TestCase('TMS cell', 'True,False,Entry')]
    [TestCase('Disabled', 'False,False,Disabled')]
    [TestCase('Hidden', 'True,False,Hidden')]
    [TestCase('TabStop off', 'True,False,TabStop')]
    [TestCase('Redirected', 'False,False,Redirected')]
    [TestCase('Disabled parent VCL', 'False,False,DisabledParent')]
    [TestCase('Disabled parent TMS', 'True,False,DisabledParent')]
    [TestCase('Handler exception', 'False,False,Exception')]
    [TestCase('VCL virtual row', 'False,True,Virtual')]
    [TestCase('VCL virtual cell', 'False,False,Virtual')]
    [TestCase('TMS virtual cell', 'True,False,Virtual')]
    procedure HostedGridFragmentSetFocusReportsActualOutcome(aUseTms, aRowSelect: Boolean; const aCase: string);
    [Test]
    [Category('WindowRoots,ManagerFocusRouting')]
    [TestCase('VCL cell', 'false,false,false')]
    [TestCase('VCL row', 'true,false,false')]
    [TestCase('TMS cell', 'false,true,false')]
    [TestCase('Offscreen VCL row', 'true,false,true')]
    [TestCase('TMS hidden mapping', 'false,true,true')]
    procedure HostedGridFocusPropertiesAndMsaaState(aRowSelect, aUseTms, aNoItem: Boolean);
    [Test]
    [Category('WindowRoots,ManagerFocusRouting')]
    [TestCase('VCL cell move', 'false,false,true')]
    [TestCase('VCL cell same', 'false,false,false')]
    [TestCase('VCL row move', 'true,false,true')]
    [TestCase('VCL row same', 'true,false,false')]
    [TestCase('TMS cell move', 'false,true,true')]
    [TestCase('TMS cell same', 'false,true,false')]
    [TestCase('TMS row move', 'true,true,true')]
    [TestCase('TMS row same', 'true,true,false')]
    procedure HostedGridMouseEntryPublishesOnlyFinalFocus(aRowSelect, aUseTms, aMove: Boolean);
    [Test]
    [Category('WindowRoots,ManagerFocusRouting')]
    [TestCase('VCL cell', 'false,false,false')]
    [TestCase('VCL row', 'true,false,false')]
    [TestCase('TMS cell', 'false,true,false')]
    [TestCase('Nested change', 'false,false,true')]
    procedure HostedGridClickChangesFocusedItem(aRowSelect, aUseTms, aNotify: Boolean);
    [Test]
    [Category('WindowRoots,ManagerFocusRouting')]
    procedure HostedGridMouseEntryPublishesFocusWhenHandlerRaises;
    [Test]
    [Category('AccessibilityManager,ManagerFocusRouting')]
    [TestCase('Grid descendant', 'true')]
    [TestCase('Panel itself', 'false')]
    procedure FormInstallPublishesContainerFocusOnlyWhenItIsTheTarget(aFocusGrid: Boolean);
    [Test]
    [Category('A11y175Focus,A11y175Fix1')]
    [TestCase('Tab control with adapter', 'feTabControl,0,0')]
    [TestCase('Group box itself', 'feGroupBox,1,1')]
    [TestCase('Grouped radio button', 'feGroupBoxChild,1,1')]
    [TestCase('Radio group item', 'feRadioGroup,1,1')]
    [TestCase('Radio group item in group box', 'feNestedRadioGroup,1,1')]
    [TestCase('Edit', 'feEdit,1,1')]
    [TestCase('Labeled edit', 'feLabeledEdit,1,1')]
    [TestCase('Combo box', 'feComboBox,1,1')]
    [TestCase('Button', 'feButton,1,1')]
    [TestCase('Bit button', 'feBitBtn,1,1')]
    [TestCase('Memo', 'feMemo,0,0')]
    [TestCase('Native list box', 'feListBox,0,0')]
    [TestCase('Native check list box', 'feCheckListBox,0,0')]
    [TestCase('Preserved check box', 'feCheckBox,1,0')]
    [TestCase('Preserved standalone radio button', 'feRadioButton,1,0')]
    [TestCase('Panel itself', 'fePanel,1,1')]
    [TestCase('Edit inside panel', 'fePanelChild,1,1')]
    [TestCase('Edit inside tab sheet', 'feTabSheetChild,1,1')]
    [TestCase('Toolbar', 'feToolBar,1,1')]
    [TestCase('Status bar', 'feStatusBar,1,1')]
    [TestCase('Edit inside tab control', 'feTabControlChild,1,1')]
    [TestCase('Edit inside frame', 'feFrameChild,1,1')]
    [TestCase('Framework-owned tab control', 'feOwnedTabControl,1,1')]
    [TestCase('Stock tab control', 'feStockTabControl,0,0')]
    [TestCase('Page control', 'fePageControl,0,0')]
    [TestCase('String grid', 'feStringGrid,0,1')]
    [TestCase('Opt-in TMS grid', 'feAdvStringGrid,0,1')]
    [TestCase('Native static text', 'feStaticText,0,0')]
    [TestCase('Native action toolbar', 'feActionToolBar,0,0')]
    [TestCase('Stock draw grid', 'feDrawGrid,0,0')]
    procedure FormInstallPublishesFocusOncePerEntry(aCase: TFocusEntryCase;
      aExpectedWinEvents, aExpectedUiaEvents: Integer);
    [Test]
    [Category('A11y175Fix1')]
    [TestCase('Group box', 'False')]
    [TestCase('Radio group', 'True')]
    procedure FormInstallAnnouncesGroupOnEntryFromOutside(aRadioGroup: Boolean);
    [Test]
    [Category('A11y175Fix1')]
    [TestCase('Nested groups', 'True')]
    [TestCase('Group on a tab sheet', 'False')]
    procedure FormInstallAnnouncesGroupsAlongFocusPath(aNested: Boolean);
    [Test]
    [Category('A11y175Fix1')]
    [TestCase('OnExit', 'True')]
    [TestCase('OnEnter', 'False')]
    procedure FormInstallRejectsRedirectedFocus(aOnExit: Boolean);
    [Test]
    [Category('AccessibilityManager,ManagerFocusRouting')]
    procedure FormInstallExposesPageControlTabHeadersThroughMsaaFormProvider;
    [Test]
    [Category('AccessibilityManager,ManagerFocusRouting,Msaa')]
    procedure FormInstallDisconnectsFrameworkMsaaTabHeaderOnUninstall;
    [Test]
    [Category('Msaa')]
    procedure FormInstallRoutesMsaaGetObjectWithoutEnteringUiaHandler;
    [Test]
    [Category('Msaa')]
    [TestCase('Form MSAA', 'gowForm,False')]
    [TestCase('Status bar MSAA', 'gowStatusBar,False')]
    [TestCase('String grid MSAA', 'gowGrid,False')]
    [TestCase('Group box MSAA', 'gowGroupBox,False')]
    [TestCase('Form UIA', 'gowForm,True')]
    [TestCase('Status bar UIA', 'gowStatusBar,True')]
    [TestCase('String grid UIA', 'gowGrid,True')]
    [TestCase('Group box UIA', 'gowGroupBox,True')]
    procedure FormInstallRoutesBothGetObjectIdRepresentations(aTarget: TGetObjectWindow; aUia: Boolean);
    [Test]
    [Category('Msaa')]
    [TestCase('MSAA', 'False')]
    [TestCase('UIA', 'True')]
    procedure ActionMenuRoutesBothGetObjectIdRepresentations(aUia: Boolean);
    [Test]
    [Category('Msaa')]
    procedure FormInstallForwardsBothGetObjectIdRepresentationsToNativeEditAndListBox;
    [Test]
    [Category('Msaa,MemoNativeRouting')]
    [TestCase('MSAA', 'False')]
    [TestCase('UIA', 'True')]
    procedure FormInstallForwardsBothGetObjectIdRepresentationsToNativeMemo(aUia: Boolean);
    [Test]
    [Category('AccessibilityManager,ManagerFocusRouting')]
    procedure FormInstallObjectFromPointReturnsPageControlTabHeader;
    [Test]
    procedure FormInstallObjectFromPointReturnsActiveTabSheetNestedLabel;
    [Test]
    procedure FormInstallLeavesInputNativeGetObjectForBothProtocols;
    [Test]
    procedure FormInstallHandlesStringGridMsaaGetObjectForFocusedCell;
    [Test]
    procedure FormInstallRaisesFocusedControlHintNotificationOnFocus;
    [Test]
    procedure FormInstallRaisesInputFocusEventOnFocus;
    [Test]
    procedure FormInstallRaisesComboBoxFocusEventOnFocus;
    [Test]
    procedure FormInstallRaisesLabeledEditFocusEventOnFocus;
    [Test]
    procedure FormInstallRaisesFocusedEditTextHintNotificationOnFocus;
    [Test]
    procedure FormInstallRaisesInputFocusAnnouncementMatchingMouseOverSurface;
    [Test]
    procedure FormInstallSkipsDuplicateFocusAnnouncementBuildForPairedFocusMessages;
    [Test]
    procedure FormInstallFocusAnnouncementUsesInProcessProviderProperties;
    [Test]
    procedure FormInstallRaisesInputMsaaFocusWinEventWithDefaultApi;
    [Test]
    procedure FormInstallRaisesPageControlTabHoverNotification;
    [Test]
    procedure FormInstallRaisesPageControlTabHoverNotificationFromFormMouseMove;
    [Test]
    procedure FormInstallSkipsPageControlHoverHitTestingWhenNoUiaClients;
    [Test]
    procedure FormInstallRaisesActiveTabSheetLabelHoverNotification;
    [Test]
    procedure FormInstallRaisesActiveTabSheetPanelLabelHoverNotification;
    [Test]
    [Category('MemoNativeRouting')]
    procedure FormInstallRaisesMemoListBoxAndStatusBarHoverNotifications;
    [Test]
    procedure FormInstallCachesRepeatedLeafHoverHitTesting;
    [Test]
    procedure FormInstallCachesRepeatedBlankPanelHoverResolution;
    [Test]
    procedure FormInstallCachesRepeatedBlankFormHoverResolution;
    [Test]
    procedure FormInstallCachesRepeatedBlankGroupBoxHoverResolution;
    [Test]
    procedure FormInstallDoesNotCacheBlankHoverAcrossUnprovenVirtualChildren;
    [Test]
    procedure FormInstallKeepsBlankHoverCachedAcrossRepaint;
    [Test]
    procedure FormInstallKeepsSuccessfulHoverCachedAcrossRepaint;
    [Test]
    procedure FormInstallInvalidatesBlankPanelHoverCacheAfterChildGeometryChange;
    [Test]
    procedure FormInstallInvalidatesBlankPanelHoverCacheAfterAncestorMove;
    [Test]
    procedure FormInstallInvalidatesBlankPanelHoverCacheAfterSiblingFocusChange;
    [Test]
    procedure FormInstallInvalidatesBlankPanelHoverCacheAfterSemanticChanges;
    [Test]
    procedure UninstallPassivatesPopulatedBlankPanelHoverSnapshot;
    [Test]
    procedure FormInstallHoverUsesVclLookupForSimpleLeafProviders;
    [Test]
    procedure FormInstallRaisesWindowedButtonHoverNotificationAndKeepsCheckBoxNative;
    [Test]
    procedure FormInstallRaisesGroupBoxHoverAndRadioGroupItemHoverProviders;
    [Test]
    [Category('T118Performance')]
    procedure DemoFormInstallRaisesViewModeGroupHoverFromGroupWindow;
    [Test]
    [Category('T118Performance')]
    procedure DemoFormInstallRaisesDensityGroupHoverFromGroupWindow;
    [Test]
    procedure DemoFormInstallReturnsGroupProvidersFromGroupWindows;
    [Test]
    procedure FormInstallRaisesGroupBoxHoverFromNonClientMouseMove;
    [Test]
    procedure FormInstallIgnoresFormNonClientHoverWithoutRangeCheck;
    [Test]
    [Category('T118Performance')]
    procedure FormInstallRaisesRadioGroupItemHoverFromButtonWindow;
    [Test]
    [Category('T118Performance')]
    procedure FormInstallRaisesRadioGroupItemFocusNotificationFromButtonWindow;
    [Test]
    [Category('T118Performance')]
    procedure FormInstallRaisesGroupedRadioButtonFocusNotificationWithFrameworkProvider;
    [Test]
    procedure FormInstallRaisesGroupedRadioButtonSelectionNotificationWithFrameworkProvider;
    [Test]
    [Category('T118Performance')]
    procedure SupplementalInteractionFanoutMetricsCountGroupedRadioSelection;
    [Test]
    [Category('T118Performance')]
    procedure FormInstallRaisesGroupedRadioButtonArrowNavigationNotificationWithFrameworkProvider;
    [Test]
    procedure FormInstallSkipsGroupedRadioSelectionScanWhenNoUiaClients;
    [Test]
    [Category('T118Performance')]
    procedure FormInstallRaisesRadioGroupItemArrowNavigationNotificationFromButtonWindow;
    [Test]
    procedure FormInstallReturnsGroupedRadioButtonProviderFromGroupBoxRadioWindow;
    [Test]
    procedure FormInstallBindsRadioGroupButtonWindowByControlIdentity;
    [Test]
    procedure FormInstallReturnsRadioGroupItemProviderFromButtonWindow;
    [Test]
    procedure DemoFormInstallRaisesRadioGroupItemHoverFromButtonWindow;
    [Test]
    procedure DemoFormInstallReturnsRadioGroupItemProviderFromButtonWindow;
    [Test]
    procedure FormInstallRaisesLazyRadioGroupItemHoverFromButtonWindow;
    [Test]
    procedure FormInstallCheckBoxHoverWithoutUiaClientsSkipsProviderBatch;
    [Test]
    procedure FormInstallCheckBoxHoverSkipsUnusedAnnouncementTextBuild;
    [Test]
    procedure FormInstallRaisesCheckBoxHoverNativeWinEventsWithoutProviderReplacement;
    [Test]
    [Category('T118Performance')]
    procedure SupplementalInteractionFanoutMetricsCountCheckBoxHover;
    [Test]
    [Category('T118Performance')]
    procedure SupplementalInteractionFanoutMetricsCountFocusedCheckBoxToggle;
    [Test]
    [Category('T118Performance')]
    procedure FormInstallRaisesCheckBoxFocusNativeWinEventsWithoutProviderReplacement;
    [Test]
    procedure FormInstallRaisesRadioButtonHoverAndFocusNativeWinEventsWithoutProviderReplacement;
    [Test]
    procedure FormInstallLeavesCheckBoxToggleToNativeWindow;
    [Test]
    procedure FormInstallLeavesRadioButtonSelectionToNativeWindow;
    [Test]
    procedure FormInstallRaisesToggleSpeedButtonHoverWithoutCheckBoxStateText;
    [Test]
    procedure FormInstallRaisesGridCellFocusEventAfterStringGridCellChangeMessage;
    [Test]
    procedure FormInstallRaisesGridCellFocusEventAfterStringGridArrowKey;
    [Test]
    [Category('AccessibilityManager,GridNavigationNotification')]
    [TestCase('Cell Down', 'false,true,40,0,2,1,1')]
    [TestCase('Cell Right into blank', 'false,true,39,1,1,1,1')]
    [TestCase('Row Down into blank', 'true,true,40,0,2,1,1')]
    [TestCase('Cell Down with no UIA clients', 'false,false,40,0,2,1,1')]
    [TestCase('Cell Left boundary', 'false,true,37,0,1,0,1')]
    [TestCase('Row Up boundary', 'true,true,38,0,1,0,1')]
    [TestCase('Down boundary after assigning Row', 'false,true,40,0,2,0,2')]
    procedure StringGridArrowKeyPublishesFocusOnlyOnMovement(aRowSelect, aUiaClients: Boolean;
      aKey, aExpectedCol, aExpectedRow, aExpectedEvents, aStartRow: Integer);
    [Test]
    procedure FormInstallRaisesStringGridRowFocusEventForRowSelect;
    [Test]
    procedure FormInstallSkipsStringGridFocusTextWhenNoUiaClients;
    [Test]
    procedure FormInstallLeavesListBoxArrowKeySpeechToNativeWindow;
    [Test]
    procedure FormInstallTracksListBoxSelectionOncePerMutation;
    [Test]
    procedure FormInstallDoesNotRaiseGridMsaaFocusWinEventWhenUnfocused;
    [Test]
    procedure FormInstallRaisesGridCellFocusEventAfterAdvStringGridCellChangeMessage;
    [Test]
    procedure FormInstallRaisesGridCellFocusEventAfterAdvStringGridArrowKey;
    [Test]
    [Category('AccessibilityManager,WindowHandleRecreation,PassiveHookUiaRelease')]
    procedure LaterWindowProcHookCanCallManagerAfterUninstallWithoutUiaReturn;
    [Test]
    [Category('AccessibilityManager,WindowHandleRecreation,PassiveHookUiaRelease')]
    procedure LaterChildWindowProcHookCanCallManagerAfterUninstallWithoutUiaReturn;
    [Test]
    procedure DestroyedFormIsRemovedFromInstallState;
    [Test]
    procedure InstallerFailureDoesNotMarkFormInstalled;
    [Test]
    procedure LaterHookStillCallsOriginalAfterManagerUninstallWithoutScanning;
    [Test]
    procedure UninstallRestoresOriginalActiveFormChangeHandler;
  end;

implementation

uses
  System.Actions, System.Classes, System.Diagnostics, System.Generics.Collections, System.IOUtils, System.JSON,
  System.Math,
  System.Rtti, System.SysUtils, System.Types, System.TypInfo, System.Variants,
  System.Win.ComObj,
  Winapi.ActiveX, Winapi.CommCtrl, Winapi.Messages, Winapi.oleacc, Winapi.Windows,
  Vcl.ActnCtrls, Vcl.ActnList, Vcl.ActnMan, Vcl.ActnMenus, Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.Controls,
  Vcl.DBCtrls, Vcl.ExtCtrls, Vcl.Forms, Vcl.Grids, Vcl.Mask, Vcl.StdStyleActnCtrls,
  AdvCustomControl, AdvDirectoryEdit, AdvEdBtn, AdvEdit, AdvFileNameEdit, AdvGrid, AdvIPEdit, AdvListBox, AdvObj,
  AdvOfficePager, AdvPanel, AdvPDFViewer, AdvSmoothComboBox, AdvSmoothEdit, AdvSmoothEditButton, AdvSmoothListBox,
  AdvTreeView, CurvyControls,
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
  AbZipOut, AdvChartEdit, CloudLookupEdit, VCL.TMSFNCEdit, VCL.TMSFNCListBox, VCL.TMSFNCWXPDFViewer,
  VirtualTrees, VirtualTrees.EditLink, VirtualTrees.Types, VrEdit,
{$ENDIF}
  AccessibilityDemoMainForm, MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.Diagnostics,
  MaxLogic.Accessibility.LeakMonitor, MaxLogic.Accessibility.Manager,
  MaxLogic.Accessibility.Msaa, MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner,
  MaxLogic.Accessibility.TestProcessState, MaxLogic.Accessibility.TmsAdvStringGridAdapters,
  MaxLogic.Accessibility.UIAutomationCore, MaxLogic.Accessibility.UiaClientHarness, MaxLogic.Accessibility.VclAdapters;

const
  cActionMenuProbeMessage = WM_APP + 115;
  cNativeActionMenuUiaResult = 531;
  cNativeActionMenuMsaaResult = 532;
  cNativeActionMenuTimerResult = 533;
  cChainedShutdownChild = '--manager-event-shutdown-chained-child';
  cBareShutdownChild = '--manager-event-shutdown-bare-child';
  cShutdownProbePending = 70;
  cShutdownProbeWrongHandler = 71;
  cShutdownProbeReleasedScreen = 1;
  cShutdownProbeReleasedIdle = 2;
  cShutdownProbeReleasedBase = 80;
  cPreFrameworkShutdownChild = '--manager-event-shutdown-pre-framework-child';
  cActiveFormDiscoveryShutdownChild = '--active-form-discovery-shutdown-child';
  // The pre-framework child exits with this base plus the failure flags below, or 0 when every check passed.
  cPreFrameworkResultBase = $1000;
  cPreFrameworkScreenFirst = $1;
  cPreFrameworkIdleFirst = $2;
  cPreFrameworkCallRaised = $4;
  cPreFrameworkHandlerChanged = $8;
  cPreFrameworkFormInstalled = $10;
  cPreFrameworkScreenSecond = $20;
  cPreFrameworkIdleSecond = $40;
  cPreFrameworkRecursion = $80;
  cPreFrameworkReceiverReleased = $100;
  cPreFrameworkStateVisible = $200;
  cPreFrameworkAllFlags = $3FF;
  cHaltDuringInstallChild = '--include:ManagerEventShutdownHaltChild';
  // The child calls Halt with this code from an adapter callout of Install(Application).
  cHaltDuringInstallExitCode = 93;
  cIdlePropertyCallout = 'Property';
  cIdleStructureCallout = 'Structure';
  cReentryCalloutDisconnect = 'Disconnect';
  cReentryCalloutMappingRelease = 'MappingRelease';
  cReentryWatchCapacity = 1024;
  // The manager's marker-removal bound: the markers present at the start plus two re-installs of every form.
  cReentryNestedInstallRounds = 2;
  // Nested installs allowed beyond that bound before the test stops installing, so an unbounded loop fails, not hangs.
  cReentryRepeatGuardMargin = 8;
  cReentryCalloutAdapter = 'AdapterCreateInfo';
  cReentryAdapterFailureMessage = 'Reentry adapter failed after its nested call.';
  // The manager's message for an Install that a running install or uninstall rejects.
  cInstallDuringOperationMessage = 'TAccessibilityManager.Install cannot run while an accessibility install or ' +
    'uninstall is in progress; call it after the current call returns.';

type
  TWinControlAccess = class(TWinControl);

  TInstalledFormMarkerStorageAccess = class(TComponent)
  public
    fHook: TObject;
  end;

  TFormWindowHookStorageAccess = class(TComponent)
  public
    fApi: IAccessibilityUiaApi;
    fChildHooks: TList<TObject>;
    fChildHooksByControl: TDictionary<Pointer, TObject>;
  end;

  IFormInstallRecorder = interface(IAccessibilityFormInstaller)
    ['{89B798B7-0880-4AE5-B799-58E4EB14DF22}']
    function CountFor(aForm: TCustomForm): Integer;
    procedure FailNextInstall;
  end;

  // Observes every UIA callout that can pump messages during teardown: provider disconnects and mapping releases.
  TManagerTestCallout = reference to procedure(const aKind: string; aHwnd: HWND;
    const aProvider: IRawElementProviderSimple);

  IManagerTestUiaApi = interface(IAccessibilityUiaApi)
    ['{40F38FD9-3290-4894-A855-082E2884C0C1}']
    function ActionMenuMapping: IRawElementProviderSimple;
    procedure SetCalloutObserver(const aObserver: TManagerTestCallout);
    procedure SetIdleObserver(const aObserver: TManagerTestCallout);
    function ClientsAreListeningCalls: Integer;
    procedure WatchActionMenu(aHwnd: HWND; aPoint: TActionMenuReentryPoint; const aReenter: TProc);
    function DisconnectCalls: Integer;
    function EventCalls: Integer;
    function HostCalls: Integer;
    function LastHwnd: HWND;
    function LastHostHwnd: HWND;
    function LastEventId: EVENTID;
    function LastEventProvider: IRawElementProviderSimple;
    function LastLParam: LPARAM;
    function LastNotificationProcessing: NotificationProcessing;
    function LastNotificationProvider: IRawElementProviderSimple;
    function LastNotificationText: string;
    function PreviousNotificationText: string;
    procedure RecordNotificationTexts(aTexts: TList<string>);
    procedure RecordFocusProviders(aProviders: TList<IRawElementProviderSimple>);
    procedure WatchPropertyChanges(const aObserver:
      TProc<IRawElementProviderSimple, PROPERTYID, OleVariant, OleVariant>);
    procedure WatchFocusProvider(const aProvider: IRawElementProviderSimple);
    function WatchedFocusCalls: Integer;
    function LastWParam: WPARAM;
    function LabeledByPropertyChangedCalls: Integer;
    function LastLabeledByNewValue: OleVariant;
    function LastLabeledByOldValue: OleVariant;
    function LastPropertyChangedNewValue: OleVariant;
    function LastPropertyChangedOldValue: OleVariant;
    function LastPropertyChangedPropertyId: PROPERTYID;
    function LastPropertyChangedProvider: IRawElementProviderSimple;
    function LastStructureChangeProvider: IRawElementProviderSimple;
    function LastStructureChangeType: StructureChangeType;
    function ReturnedProvider: IRawElementProviderSimple;
    function NotificationCalls: Integer;
    function PropertyChangedCalls: Integer;
    function ReturnCalls: Integer;
    function StructureChangedCalls: Integer;
    procedure ResetClientsAreListeningCalls;
    procedure SetClientsAreListening(aValue: Boolean);
  end;

  TManagerTestUiaApi = class(TInterfacedObject, IManagerTestUiaApi)
  private
    fClientsAreListening: Boolean;
    fClientsAreListeningCalls: Integer;
    fActionMenuHwnd: HWND;
    fActionMenuMapping: IRawElementProviderSimple;
    fActionMenuDisconnectTarget: IRawElementProviderSimple;
    fCalloutObserver: TManagerTestCallout;
    fIdleObserver: TManagerTestCallout;
    fOnActionMenuReentry: TProc;
    fWatchPoint: TActionMenuReentryPoint;
    fDisconnectCalls: Integer;
    fEventCalls: Integer;
    fHostCalls: Integer;
    fLastEventId: EVENTID;
    fLastEventProvider: IRawElementProviderSimple;
    fLastHwnd: HWND;
    fLastHostHwnd: HWND;
    fLastLParam: LPARAM;
    fLastNotificationProcessing: NotificationProcessing;
    fLastNotificationProvider: IRawElementProviderSimple;
    fLastNotificationText: string;
    fPreviousNotificationText: string;
    fRecordedFocusProviders: TList<IRawElementProviderSimple>;
    fRecordedNotificationTexts: TList<string>;
    fPropertyObserver: TProc<IRawElementProviderSimple, PROPERTYID, OleVariant, OleVariant>;
    fWatchedFocusProvider: IRawElementProviderSimple;
    fWatchedFocusCalls: Integer;
    fLabeledByPropertyChangedCalls: Integer;
    fLastLabeledByNewValue: OleVariant;
    fLastLabeledByOldValue: OleVariant;
    fLastPropertyChangedNewValue: OleVariant;
    fLastPropertyChangedOldValue: OleVariant;
    fLastPropertyChangedPropertyId: PROPERTYID;
    fLastPropertyChangedProvider: IRawElementProviderSimple;
    fLastStructureChangeProvider: IRawElementProviderSimple;
    fLastStructureChangeType: StructureChangeType;
    fLastWParam: WPARAM;
    fNotificationCalls: Integer;
    fPropertyChangedCalls: Integer;
    fReturnedProvider: IRawElementProviderSimple;
    fReturnCalls: Integer;
    fStructureChangedCalls: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    // Drops recorded providers, values and observers. Providers hold this API, so keeping them forms a reference
    // cycle that would keep the mock and its provider trees alive after the test.
    procedure ReleaseRecordedReferences;
    function ClientsAreListening: Boolean;
    function ActionMenuMapping: IRawElementProviderSimple;
    function ClientsAreListeningCalls: Integer;
    procedure SetCalloutObserver(const aObserver: TManagerTestCallout);
    procedure SetIdleObserver(const aObserver: TManagerTestCallout);
    procedure WatchActionMenu(aHwnd: HWND; aPoint: TActionMenuReentryPoint; const aReenter: TProc);
    function DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
    function DisconnectCalls: Integer;
    function EventCalls: Integer;
    function HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
    function HostCalls: Integer;
    function LastEventId: EVENTID;
    function LastEventProvider: IRawElementProviderSimple;
    function LastHwnd: HWND;
    function LastHostHwnd: HWND;
    function LastLParam: LPARAM;
    function LastNotificationProcessing: NotificationProcessing;
    function LastNotificationProvider: IRawElementProviderSimple;
    function LastNotificationText: string;
    function PreviousNotificationText: string;
    procedure RecordNotificationTexts(aTexts: TList<string>);
    procedure RecordFocusProviders(aProviders: TList<IRawElementProviderSimple>);
    procedure WatchPropertyChanges(const aObserver:
      TProc<IRawElementProviderSimple, PROPERTYID, OleVariant, OleVariant>);
    procedure WatchFocusProvider(const aProvider: IRawElementProviderSimple);
    function WatchedFocusCalls: Integer;
    function LabeledByPropertyChangedCalls: Integer;
    function LastLabeledByNewValue: OleVariant;
    function LastLabeledByOldValue: OleVariant;
    function LastPropertyChangedNewValue: OleVariant;
    function LastPropertyChangedOldValue: OleVariant;
    function LastPropertyChangedPropertyId: PROPERTYID;
    function LastPropertyChangedProvider: IRawElementProviderSimple;
    function LastStructureChangeProvider: IRawElementProviderSimple;
    function LastStructureChangeType: StructureChangeType;
    function LastWParam: WPARAM;
    function NotificationCalls: Integer;
    function PropertyChangedCalls: Integer;
    function ReturnedProvider: IRawElementProviderSimple;
    function RaiseAutomationEvent(const aProvider: IRawElementProviderSimple; aEventId: EVENTID): HRESULT; virtual;
    function RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID;
      const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
    function RaiseNotification(const aProvider: IRawElementProviderSimple; aNotificationKind: NotificationKind;
      aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
      const aActivityId: WideString): HRESULT;
    function RaiseStructureChanged(const aProvider: IRawElementProviderSimple; aStructureChangeType: StructureChangeType;
      const aRuntimeId: TArray<Integer>): HRESULT;
    procedure ResetClientsAreListeningCalls;
    function ReturnCalls: Integer;
    function StructureChangedCalls: Integer;
    function ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
      const aProvider: IRawElementProviderSimple): LRESULT;
    procedure SetClientsAreListening(aValue: Boolean);
  end;

  TMaskSurveyPdfAccess = class(TAdvCustomPDFViewer);
  TMaskSurveyTmsControlAccess = class(TAdvCustomControl);
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
  TMaskSurveyWxPdfAccess = class(TTMSFNCWXCustomPDFViewer);
  TMaskSurveyZipAccess = class(TAbCustomZipOutline);
{$ENDIF}

  TMatrixEdit = class(TEdit)
  private
    fReply: Boolean;
    fStyle: Boolean;
  protected
    procedure CreateParams(var aParams: TCreateParams); override;
    procedure WndProc(var aMessage: TMessage); override;
  end;

  TMatrixContainerEdit = class(TMatrixEdit)
  private
    fPassword: Boolean;
  published
    property Password: Boolean read fPassword write fPassword;
  end;

  TMatrixCombo = class(TComboBox)
  private
    fPasswordChar: Char;
  published
    property PasswordChar: Char read fPasswordChar write fPasswordChar;
  end;

  TMatrixTextContainer = class(TCustomControl)
  published
    property Caption;
    property Text;
  end;

  TMatrixWrapper = class(TCustomControl)
  private
    fEdit: TEdit;
    fText: string;
    fMasked: Boolean;
    function ReadText: string;
    procedure WriteText(const aValue: string);
  published
    property Text: string read ReadText write WriteText;
  end;

  TMatrixPanel = class(TCustomPanel)
  private
    fEdit: TEdit;
    function ReadText: string;
    procedure WriteText(const aValue: string);
  public
    constructor Create(aOwner: TComponent); override;
  published
    property Text: string read ReadText write WriteText;
  end;

  TMatrixItems = class(TMatrixWrapper)
  private
    fItems: TStringList;
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Items: TStringList read fItems;
  end;

  TMatrixThrowingText = class(TCustomControl)
  private
    function ReadText: string;
    function ReadPassword: Boolean;
  published
    property Password: Boolean read ReadPassword;
    property Text: string read ReadText;
  end;

  TMatrixEditText = class(TCustomControl)
  private
    fEdit: TEdit;
    function ReadEditText: string;
  published
    property EditText: string read ReadEditText;
  end;

  TMatrixChar = class(TMatrixWrapper)
  private
    fChar: Char;
  published
    property PasswordChar: Char read fChar write fChar;
  end;

  TMatrixWide = class(TMatrixWrapper)
  private
    fChar: WideChar;
  published
    property PasswordChar: WideChar read fChar write fChar;
  end;

  TMatrixAnsi = class(TMatrixWrapper)
  private
    fChar: AnsiChar;
  published
    property PasswordChar: AnsiChar read fChar write fChar;
  end;

  TMatrixString = class(TMatrixWrapper)
  private
    fChar: string;
  published
    property PasswordChar: string read fChar write fChar;
  end;

  TMatrixBoolean = class(TMatrixWrapper)
  published
    property Password: Boolean read fMasked write fMasked;
  end;

  TMatrixIsPassword = class(TMatrixWrapper)
  published
    property IsPassword: Boolean read fMasked write fMasked;
  end;

  TMatrixMode = class(TMatrixWrapper)
  published
    property PasswordMode: Boolean read fMasked write fMasked;
  end;

  TMatrixComposite = class(TMatrixWrapper)
  private
    function ReadPassword: Boolean;
    procedure WritePassword(aValue: Boolean);
  published
    property Password: Boolean read ReadPassword write WritePassword;
  end;

  {$RTTI EXPLICIT PROPERTIES([])}
  TMatrixPublicChar = class(TMatrixWrapper)
  private
    function ReadPasswordChar: Char;
    procedure WritePasswordChar(aValue: Char);
  public
    property PasswordChar: Char read ReadPasswordChar write WritePasswordChar;
  end;
  {$RTTI INHERIT PROPERTIES([vcPublic, vcPublished])}

  TRadioNavigationTestHandler = class
  public
    TargetItemIndex: Integer;
    TargetRadio: TRadioButton;
    TargetRadioGroup: TRadioGroup;
    procedure SelectTargetRadio(aSender: TObject; var aKey: Word; aShift: TShiftState);
    procedure SelectTargetRadioGroupItem(aSender: TObject; var aKey: Word; aShift: TShiftState);
  end;

  TFormInstallRecorder = class(TInterfacedObject, IFormInstallRecorder)
  private
    fForms: TList<TCustomForm>;
    fFailNextInstall: Boolean;
    fOnInstall: TProc<TCustomForm>;
  public
    constructor Create;
    destructor Destroy; override;
    function CountFor(aForm: TCustomForm): Integer;
    procedure FailNextInstall;
    procedure InstallForm(aForm: TCustomForm);
  end;

  IWinEventRecorder = interface(IAccessibilityWinEventSink)
    ['{1E3DBEBB-AB58-4B83-B10A-C7B7C5051814}']
    function CallCount: Integer;
    function LastEventWasClientFocus(aHwnd: HWND): Boolean;
    function FocusCount: Integer;
    function LastFocusHwnd: HWND;
    procedure WatchFocus(aHwnd: HWND);
    function WatchedFocusCount: Integer;
  end;

  TWinEventRecorder = class(TInterfacedObject, IAccessibilityWinEventSink, IWinEventRecorder)
  private
    fCalls: Integer;
    fFocusCount: Integer;
    fLastChildId: Cardinal;
    fLastFocusHwnd: HWND;
    fWatchedFocusHwnd: HWND;
    fWatchedFocusCount: Integer;
    fLastEvent: DWORD;
    fLastHwnd: HWND;
    fLastObjectId: Cardinal;
    fOnEvent: TProc;
  public
    function CallCount: Integer;
    function LastEventWasClientFocus(aHwnd: HWND): Boolean;
    function FocusCount: Integer;
    function LastFocusHwnd: HWND;
    procedure WatchFocus(aHwnd: HWND);
    function WatchedFocusCount: Integer;
    procedure NotifyEvent(aEvent: DWORD; aHwnd: HWND; aObjectId: Cardinal; aChildId: Cardinal);
    property OnEvent: TProc read fOnEvent write fOnEvent;
    property Calls: Integer read fCalls;
    property LastChildId: Cardinal read fLastChildId;
    property LastEvent: DWORD read fLastEvent;
    property LastHwnd: HWND read fLastHwnd;
    property LastObjectId: Cardinal read fLastObjectId;
  end;

  TActiveFormChangeProbe = class
  private
    fCalls: Integer;
  public
    procedure HandleActiveFormChange(aSender: TObject);
    property Calls: Integer read fCalls;
  end;

  TIdleProbe = class
  private
    fCallingPrior: Boolean;
    fCalls: Integer;
    fPrior: TIdleEvent;
  public
    procedure HandleIdle(aSender: TObject; var aDone: Boolean);
    property Calls: Integer read fCalls;
    property Prior: TIdleEvent read fPrior write fPrior;
  end;

  // A forwarding idle handler that can run an action before it forwards, or raise instead of forwarding.
  TIdleActionProbe = class
  private
    fBeforeForward: TProc;
    fCalls: Integer;
    fPrior: TIdleEvent;
    fRaiseNext: Boolean;
  public
    procedure HandleIdle(aSender: TObject; var aDone: Boolean);
    property BeforeForward: TProc read fBeforeForward write fBeforeForward;
    property Calls: Integer read fCalls;
    property Prior: TIdleEvent read fPrior write fPrior;
    property RaiseNext: Boolean read fRaiseNext write fRaiseNext;
  end;

  // Raised by TIdleActionProbe to model an application idle handler that fails.
  EIdleProbeFailure = class(Exception);

  TChainedActiveFormChangeProbe = class
  private
    fCalls: Integer;
    fPrior: TNotifyEvent;
  public
    procedure HandleActiveFormChange(aSender: TObject);
    property Calls: Integer read fCalls;
    property Prior: TNotifyEvent read fPrior write fPrior;
  end;

  TManagerEventShutdownProbe = class(TComponent)
  private
    fActiveFormChanges: Integer;
    fIdleCalls: Integer;
    fPriorActiveFormChange: TNotifyEvent;
    fPriorIdle: TIdleEvent;
    procedure ActiveFormChanged(aSender: TObject);
    procedure Idle(aSender: TObject; var aDone: Boolean);
  public
    destructor Destroy; override;
    procedure Install(aChained: Boolean);
  end;

  // One application handler pair in the pre-framework shutdown chain. A receiver forwards to its priors and records
  // a nested call as recursion instead of forwarding again.
  TShutdownChainReceiver = class
  private
    fIdleCalls: Integer;
    fIdleDepth: Integer;
    fPriorActiveFormChange: TNotifyEvent;
    fPriorIdle: TIdleEvent;
    fRecursed: Boolean;
    fScreenCalls: Integer;
    fScreenDepth: Integer;
  public
    procedure ActiveFormChanged(aSender: TObject);
    procedure Idle(aSender: TObject; var aDone: Boolean);
  end;

  // Receiver A is installed before the framework and receiver B on top of it. Application owns the probe, so its
  // destructor runs after the Manager unit has finalized.
  TPreFrameworkShutdownProbe = class(TComponent)
  private
    fForm: TForm;
    fReceiverA: TShutdownChainReceiver;
    fReceiverB: TShutdownChainReceiver;
    fForwardScreen: Boolean;
    function ChainIsIntact: Boolean;
    function DispatchRound(aScreenFlag, aIdleFlag: Integer): Integer;
    function RunChecks: Integer;
  public
    destructor Destroy; override;
    procedure Install(aForwardScreen: Boolean);
  end;

  TWindowProcProbe = class
  private
    fBeforeForward: TProc;
    fCalls: Integer;
    fGetObjectCalls: Integer;
    fPrior: TWndMethod;
  public
    procedure WindowProc(var aMessage: TMessage);
    property Calls: Integer read fCalls;
    property GetObjectCalls: Integer read fGetObjectCalls;
    property Prior: TWndMethod read fPrior write fPrior;
  end;

  TActionMenuHookLifetimeProbe = class(TComponent)
  private
    fHook: TComponent;
    fReleaseCount: Integer;
    fHookClassName: string;
    fIsMenuHook: Boolean;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    procedure Watch(const aWindowProc: TWndMethod); overload;
    procedure Watch(aHook: TComponent); overload;
    property Hook: TComponent read fHook;
    property ReleaseCount: Integer read fReleaseCount;
  end;

  TWindowHookShutdownProbe = class
  private
    fControl: TWinControl;
    fHooks: TObjectList<TActionMenuHookLifetimeProbe>;
    fNative: TWindowProcProbe;
    fHost: TWindowProcProbe;
  public
    constructor Create(aControl: TWinControl);
    destructor Destroy; override;
    procedure AddHost;
    procedure CheckDispatch(aCovered: Boolean);
    procedure CheckReleased;
    procedure GuardTeardown;
    procedure WatchChain(aClasses: TStrings);
  end;

  TActionMenuWindowProbe = class(TActionMainMenuBar)
  private
    fProbeCalls: Integer;
    fOnForward: TProc;
    fTimerProbeId: WPARAM;
    fUninstallDuringProbe: TActionMenuHookLifetimeProbe;
    fHookAliveAfterReentrantUninstall: Boolean;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  end;

  TActionMenuHookFixture = class
  private
    fApi: IManagerTestUiaApi;
    fForm: TForm;
    fHookLifetime: TActionMenuHookLifetimeProbe;
    fHostHook: TWindowProcProbe;
    fMenuBar: TActionMenuWindowProbe;
    fOriginalWindowProc: TWndMethod;
    fPriorActionMenuWindowProc: TWndMethod;
    fWinEvents: IWinEventRecorder;
  public
    constructor Create(aInstall: Boolean = True);
    destructor Destroy; override;
    procedure ChainHostHook;
    procedure Install;
    procedure DispatchSelection(aIndex: Integer);
    procedure ReadUiaProvider(out aProvider: IAccessibilityProviderNode);
  end;

  TActionMenuReentryOperation = (roUninstall, roReinstall, roAddHost, roRemoveHost, roDestroy);

  TActionMenuSequenceFixture = class(TActionMenuHookFixture)
  private
    fPoint: TActionMenuReentryPoint;
    fOperations: TArray<TActionMenuReentryOperation>;
    fActive: Boolean;
    fExecuted: Integer;
    fCompletedReentry: Boolean;
    fListenChecksToSkip: Integer;
    fListenerCallsBeforeOuter: Integer;
    fListenerCallsAtNotification: Integer;
    fOldHookSurvived: Boolean;
    fOldControlHookSurvived: Boolean;
    fRetiredDuringReentry: Boolean;
    fNotificationsAtReturn: Integer;
    fEventsAtReturn: Integer;
    fWatchedHooks: TObjectList<TActionMenuHookLifetimeProbe>;
    fPredecessorHook: TActionMenuHookLifetimeProbe;
    fHosts: TObjectList<TWindowProcProbe>;
    fExpectedMapping: IRawElementProviderSimple;
    fMsaaName: string;
    procedure AddHost;
    procedure Apply(aOperation: TActionMenuReentryOperation);
    procedure CheckHooksReleased;
    procedure CheckRoutes;
    procedure Enter;
    function MarshalMsaa(aWParam: WPARAM; const aAccessible: IAccessible): LRESULT;
    function RunOuterCall: LRESULT;
    function FindWatchedHook(aHook: Pointer): TActionMenuHookLifetimeProbe;
    procedure Watch(aHook: TComponent; aIsMenuHook: Boolean);
    procedure WatchInstalledPredecessors;
    procedure WatchMenuProcedure;
  public
    constructor Create(aPoint: TActionMenuReentryPoint);
    destructor Destroy; override;
    procedure CheckSingleListenerQuery;
    procedure Run(const aOperations: array of TActionMenuReentryOperation; aInitiallyCovered: Boolean);
  end;

  TInstallReentryAction = (naUninstall, naInstallApplication, naInstallForm, naDestroyForm, naReinstall,
    naActivateForm, naIdle, naCreateForm);
  TInstallReentryDelivery = (rdDirect, rdDispatched);

  // Raised by the reentry adapter after its nested call, to fail the install body that made the callout.
  EReentryAdapterFailure = class(Exception);

  // A panel class of its own, so that only the install-side reentry registry gives it the calling-out adapter.
  TReentryPanel = class(TPanel);

  // Calls out from CreateInfo, the adapter callout an install makes while it scans and builds a form.
  TReentryPanelAdapter = class(TInterfacedObject, IAccessibilityControlAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
  end;

  // Re-enters the manager at one recorded UIA callout of an outer teardown and checks that no framework object
  // is released while its frame is on the stack (M1) and that every one is released exactly once (M2).
  TInstallReentryFixture = class(TActionMenuHookFixture)
  private
    fAction: TInstallReentryAction;
    fActionHook: TActionMenuHookLifetimeProbe;
    fCalloutClasses: TStringList;
    fCalloutDispatchable: TList<Boolean>;
    fCalloutIndex: Integer;
    fDelivery: TInstallReentryDelivery;
    fEdit: TEdit;
    fEditChain: TList<TActionMenuHookLifetimeProbe>;
    fEditControlHook: TActionMenuHookLifetimeProbe;
    fEditHwnd: HWND;
    fEditLifetime: TActionMenuHookLifetimeProbe;
    fEditProbe: TWindowHookShutdownProbe;
    fExpectedInstalledCount: Integer;
    fFailures: TStrings;
    fFrameworkIdle: TIdleEvent;
    fFormHook: TActionMenuHookLifetimeProbe;
    fFormHwnd: HWND;
    fInNested: Boolean;
    fInstalledAfterOuter: Integer;
    fMarker: TActionMenuHookLifetimeProbe;
    fMarkerFormHooks: TList<TActionMenuHookLifetimeProbe>;
    fMarkerProbes: TList<TActionMenuHookLifetimeProbe>;
    fMenuControlHook: TActionMenuHookLifetimeProbe;
    fMenuHwnd: HWND;
    fMenuProvider: IRawElementProviderSimple;
    fNativeResults: TArray<LRESULT>;
    fNestedRuns: Integer;
    fOriginalActiveFormChange: TNotifyEvent;
    fOriginalIdle: TIdleEvent;
    fOuter: TInstallReentryOuter;
    fOuterError: string;
    fOuterForm: TForm;
    fOuterMarkerReleases: Integer;
    fPanel: TReentryPanel;
    fProbes: TObjectList<TWindowHookShutdownProbe>;
    fRaiseAfterNested: Boolean;
    fRaised: Boolean;
    fRecording: Boolean;
    fRegistry: IAccessibilityAdapterRegistry;
    fRepeatBound: Integer;
    fRepeatGuardHit: Boolean;
    fRepeatNested: Boolean;
    fSecondForms: TObjectList<TForm>;
    fSequence: string;
    fSerialization: Boolean;
    fTrigger: Integer;
    fTriggerClass: string;
    fTriggered: Boolean;
    fWatched: TObjectList<TActionMenuHookLifetimeProbe>;
    fWatchSlots: TList<Integer>;
    procedure Callout(const aKind: string; aHwnd: HWND; const aProvider: IRawElementProviderSimple);
    procedure CheckFrame(aFrame: TList<TActionMenuHookLifetimeProbe>; const aWhere: string);
    procedure CheckRepeatedOuter;
    procedure CheckSerializationEndState;
    function FormComponents: TArray<TComponent>;
    procedure ActivateSecondForm;
    procedure AdapterCallout;
    procedure CreateSecondForm;
    procedure InstallNested;
    procedure RunIdleDuringOperation;
    procedure RunSerializedAction;
    procedure WatchMarkersOn(aForm: TCustomForm);
    function WatchedReleases: Integer;
    function ClassifyCallout(const aKind: string; aHwnd: HWND; const aProvider: IRawElementProviderSimple): string;
    procedure CollectOuterFrame(const aClass: string; aHwnd: HWND; aFrame: TList<TActionMenuHookLifetimeProbe>);
    procedure DeliverNested(const aClass: string; aHwnd: HWND);
    function EditDispatchable: Boolean;
    procedure Fail(const aText: string);
    function NativeResults: TArray<LRESULT>;
    procedure RunNestedAction;
    procedure AddWatch(aComponent: TComponent);
    function FindWatched(aComponent: TComponent): TActionMenuHookLifetimeProbe;
    function Watch(aComponent: TComponent): TActionMenuHookLifetimeProbe;
    procedure WatchChainOf(aProbe: TWindowHookShutdownProbe; aChain: TList<TActionMenuHookLifetimeProbe>);
    procedure WatchFrameworkObjects;
  public
    constructor Create(aOuter: TInstallReentryOuter; aTrigger: Integer; aAction: TInstallReentryAction;
      aDelivery: TInstallReentryDelivery; aFailures: TStrings);
    destructor Destroy; override;
    procedure Run;
    property CalloutClasses: TStringList read fCalloutClasses;
    property CalloutDispatchable: TList<Boolean> read fCalloutDispatchable;
  end;

  TMsaaControlSnapshot = record
    fDefaultAction: string;
    fDefaultActionResult: HRESULT;
    fHwnd: HWND;
    fName: string;
    fNameResult: HRESULT;
    fRole: string;
    fRoleResult: HRESULT;
    fState: string;
    fStateResult: HRESULT;
    fValue: string;
    fValueResult: HRESULT;
    fWindowResult: HRESULT;
  end;

  TDestroyControlOnRecreateProbe = class
  private
    fControl: TControl;
    fPrior: TWndMethod;
  public
    procedure WindowProc(var aMessage: TMessage);
    property Control: TControl read fControl write fControl;
    property Prior: TWndMethod read fPrior write fPrior;
  end;

  TRecreateHandleProbeStringGrid = class(TStringGrid)
  private
    fAfterDestroyWnd: TProc;
    fObservedCreateHwnd: HWND;
    fProvider: IRawElementProviderSimple;
  protected
    procedure DestroyWnd; override;
    procedure WndProc(var aMessage: TMessage); override;
  public
    property AfterDestroyWnd: TProc read fAfterDestroyWnd write fAfterDestroyWnd;
    property ObservedCreateHwnd: HWND read fObservedCreateHwnd;
    property Provider: IRawElementProviderSimple read fProvider write fProvider;
  end;

  TRecreateHandleProbeAdvStringGrid = class(TAdvStringGrid)
  private
    fAfterDestroyWnd: TProc;
  protected
    procedure DestroyWnd; override;
  public
    property AfterDestroyWnd: TProc read fAfterDestroyWnd write fAfterDestroyWnd;
  end;

  TNativeAccessibleProbeControl = class(TCustomControl)
  private
    fGetObjectCalls: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    property GetObjectCalls: Integer read fGetObjectCalls;
  end;

  TNativeAccessibleProbePageControl = class(TPageControl)
  protected
    procedure WndProc(var aMessage: TMessage); override;
  end;

  TNativeAccessibleProbeEdit = class(TEdit)
  private
    fGetObjectCalls: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    property GetObjectCalls: Integer read fGetObjectCalls;
  end;

  TNativeAccessibleProbeMemo = class(TMemo)
  private
    fGetObjectCalls: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    property GetObjectCalls: Integer read fGetObjectCalls;
  end;

  TNativeAccessibleProbeRichEdit = class(TRichEdit)
  private
    fGetObjectCalls: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    property GetObjectCalls: Integer read fGetObjectCalls;
  end;

  TNativeAccessibleProbeCheckBox = class(TCheckBox)
  private
    fGetObjectCalls: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    property GetObjectCalls: Integer read fGetObjectCalls;
  end;

  TNativeAccessibleProbeRadioButton = class(TRadioButton)
  private
    fGetObjectCalls: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    property GetObjectCalls: Integer read fGetObjectCalls;
  end;

  TCheckedReadProbeRadioButton = class(TRadioButton)
  private
    class var fCheckedReadCount: Integer;
  protected
    function GetChecked: Boolean; override;
    procedure WndProc(var aMessage: TMessage); override;
  public
    class function CheckedReadCount: Integer; static;
    class procedure ResetCheckedReadCount; static;
  end;

  TNativeAccessibleProbeListBox = class(TListBox)
  private
    fGetObjectCalls: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    property GetObjectCalls: Integer read fGetObjectCalls;
  end;

  TSelectionReadProbeListBox = class(TListBox)
  private
    fBulkSelectionMessageCount: Integer;
  protected
    procedure WndProc(var aMessage: TMessage); override;
  public
    procedure ResetBulkSelectionMessageCount;
    property BulkSelectionMessageCount: Integer read fBulkSelectionMessageCount;
  end;

  TManagerListBoxFixture = record
    fApi: IManagerTestUiaApi;
    fCurrent: IRawElementProviderFragment;
    fForm: TForm;
    fListBox: TSelectionReadProbeListBox;
    fListBoxFragment: IRawElementProviderFragment;
  end;

  TAdditionalPanelAdapter = class(TInterfacedObject, IAccessibilityControlAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
  end;

  TFocusOwnedTabAdapter = class(TAdditionalPanelAdapter, IAccessibilityVclProviderAdapter)
  public
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  TFailingFocusGrid = class(TStringGrid)
  public
    procedure SetFocus; override;
  end;

  THiddenColumnMappingGrid = class(TAdvStringGrid)
  public
    function RealColIndex(ACol: Integer): Integer; override;
  end;

  TGridClickProbe = class
  private
    fRaisedError: EInvalidOperation;
    fCalls: Integer;
  public
    procedure MouseDown(aSender: TObject; aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer);
    procedure RecreateOnMouseDown(aSender: TObject; aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer);
    procedure RejectCell(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
  end;

  TGridRecreationProbe = class
  private
    fGrid: TStringGrid;
    fPrior: TWndMethod;
    fRecreations: Integer;
    procedure RecreateGrid;
  public
    procedure Enter(aSender: TObject);
    procedure MouseDown(aSender: TObject; aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer);
    procedure SelectCell(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
    procedure WindowProc(var aMessage: TMessage);
  end;

  TGridRecreationMatrixProbe = class
  public
    Target: TWinControl;
    GridWithScrollBars: TStringGrid;
    NestedGrid: TStringGrid;
    Prior: TWndMethod;
    AfterRun: TProc;
    Runs: Integer;
    procedure Run;
    procedure SelectCell(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
    procedure Enter(aSender: TObject);
    procedure KeyDown(aSender: TObject; var aKey: Word; aShift: TShiftState);
    procedure MouseDown(aSender: TObject; aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer);
    procedure WindowProc(var aMessage: TMessage);
  end;

  IDeferredGridTestApi = interface(IManagerTestUiaApi)
    ['{DA3F994B-86C6-4BAE-A60A-AC30412A198D}']
    procedure FailNextFocus;
  end;

  TDeferredGridTestApi = class(TManagerTestUiaApi, IDeferredGridTestApi)
  private
    fFailNextFocus: Boolean;
  public
    procedure FailNextFocus;
    function RaiseAutomationEvent(const aProvider: IRawElementProviderSimple; aEventId: EVENTID): HRESULT; override;
  end;

  TDeferredGridFocusProbe = class
  public
    Dialog: TForm;
    Timer: TTimer;
    ModalBody: TProc;
    AfterCreate: TProc;
    AfterFocus: TProc;
    Prior: TWndMethod;
    Failure: string;
    SwallowedMessage: UINT;
    SwallowedCount: Integer;
    procedure FilterMessage(var aMessage: TMsg; var aHandled: Boolean);
    procedure CaptureDeliveryException(aSender: TObject; aError: Exception);
    procedure GridWindowProc(var aMessage: TMessage);
    procedure ModalTimer(aSender: TObject);
    procedure OpenModal(aSender: TObject);
    procedure OpenModalOnKey(aSender: TObject; var aKey: Word; aShift: TShiftState);
    procedure RaiseAfterRecreation(var aMessage: TMessage);
  end;

  TFocusTransitionProbe = class
  private
    fTarget: TWinControl;
    fModalResultCount: Integer;
    fRedirects: Integer;
  public
    constructor Create(aTarget: TWinControl);
    procedure CloseModal(aSender: TObject);
    procedure RedirectFocus(aSender: TObject);
    property ModalResultCount: Integer read fModalResultCount;
    property Redirects: Integer read fRedirects;
  end;

  TLyingRadioGroupAdapter = class(TInterfacedObject, IAccessibilityControlAdapter, IAccessibilityVclProviderAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  TLyingRadioGroupProvider = class(TAccessibilityProviderRoot, IAccessibilityVclControlProviderInfo)
  private
    fControl: TRadioGroup;
  protected
    function DoElementProviderFromPoint(aX: Double; aY: Double; out aProvider: IRawElementProviderFragment):
      HResult; override;
  public
    constructor Create(aRadioGroup: TRadioGroup; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    function Control: TControl;
  end;

  TTestVclControlProvider = class(TAccessibilityProviderNode, IAccessibilityVclControlProviderInfo)
  private
    fControl: TControl;
  public
    constructor Create(aControl: TControl; aRuntimeId: Integer; aControlTypeId: Integer; const aName: string;
      const aHelpText: string; const aApi: IAccessibilityUiaApi);
    function Control: TControl;
  end;

  TStateFailurePanelProvider = class(TTestVclControlProvider, IToggleProvider)
  protected
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
  public
    function Get_ToggleState(out aState: ToggleState): HResult; stdcall;
    function Toggle: HResult; stdcall;
  end;

  TStateFailurePanelAdapter = class(TAdditionalPanelAdapter, IAccessibilityVclProviderAdapter)
  public
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  TVirtualHoverPanelAdapter = class(TInterfacedObject, IAccessibilityControlAdapter,
    IAccessibilityVclProviderAdapter)
  public
    function CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
    function CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
  end;

  TVirtualHoverChildProvider = class(TAccessibilityProviderNode)
  private
    fPanel: TCustomPanel;
  protected
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
  public
    constructor Create(aPanel: TCustomPanel; aRuntimeId: Integer; const aApi: IAccessibilityUiaApi);
  end;

  TVirtualHoverPanelProvider = class(TAccessibilityProviderRoot, IAccessibilityVclControlProviderInfo)
  private
    fPanel: TCustomPanel;
    fVirtualProvider: IAccessibilityProviderNode;
  protected
    function DoElementProviderFromPoint(aX: Double; aY: Double; out aProvider: IRawElementProviderFragment):
      HResult; override;
  public
    constructor Create(aPanel: TCustomPanel; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    function Control: TControl;
  end;

  TNoActiveForm = class(TForm);

  TReleasedControlStorageEdit = class(TEdit)
  private
    class var fRetainNextInstanceStorage: Boolean;
    class var fRetainedInstance: Pointer;
    class var fReuseRetainedInstanceStorage: Boolean;
  public
    class function NewInstance: TObject; override;
    class procedure RetainNextInstanceStorage; static;
    class procedure ReleaseRetainedInstance; static;
    class procedure ReuseRetainedInstanceStorage; static;
    procedure FreeInstance; override;
  end;

constructor TFormInstallRecorder.Create;
begin
  inherited Create;
  fForms := TList<TCustomForm>.Create;
end;

destructor TFormInstallRecorder.Destroy;
begin
  fForms.Free;
  inherited Destroy;
end;

function TFormInstallRecorder.CountFor(aForm: TCustomForm): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to Pred(fForms.Count) do
  begin
    if fForms[i] = aForm then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TReleasedControlStorageEdit.FreeInstance;
var
  lInstanceSize: Integer;
begin
  if not fRetainNextInstanceStorage then
  begin
    inherited FreeInstance;
    Exit;
  end;

  fRetainNextInstanceStorage := False;
  lInstanceSize := InstanceSize;
  CleanupInstance;
  fRetainedInstance := Pointer(Self);
  FillChar(PByte(fRetainedInstance)^, lInstanceSize, 0);
end;

class function TReleasedControlStorageEdit.NewInstance: TObject;
var
  lInstance: Pointer;
begin
  if not fReuseRetainedInstanceStorage then
  begin
    Result := inherited NewInstance;
    Exit;
  end;

  fReuseRetainedInstanceStorage := False;
  lInstance := fRetainedInstance;
  fRetainedInstance := nil;
  if lInstance = nil then
  begin
    raise EInvalidOperation.Create('No retained control storage is available.');
  end;

  Result := InitInstance(lInstance);
end;

class procedure TReleasedControlStorageEdit.ReleaseRetainedInstance;
begin
  fRetainNextInstanceStorage := False;
  fReuseRetainedInstanceStorage := False;
  if fRetainedInstance <> nil then
  begin
    FreeMem(fRetainedInstance);
    fRetainedInstance := nil;
  end;
end;

class procedure TReleasedControlStorageEdit.RetainNextInstanceStorage;
begin
  fRetainNextInstanceStorage := True;
end;

class procedure TReleasedControlStorageEdit.ReuseRetainedInstanceStorage;
begin
  if fRetainedInstance = nil then
  begin
    raise EInvalidOperation.Create('No retained control storage is available.');
  end;

  fReuseRetainedInstanceStorage := True;
end;

procedure TFormInstallRecorder.FailNextInstall;
begin
  fFailNextInstall := True;
end;

procedure TFormInstallRecorder.InstallForm(aForm: TCustomForm);
begin
  if fFailNextInstall then
  begin
    fFailNextInstall := False;
    raise EInvalidOperation.Create('Synthetic install failure.');
  end;

  fForms.Add(aForm);
  if Assigned(fOnInstall) then
  begin
    fOnInstall(aForm);
  end;
end;

function TWinEventRecorder.CallCount: Integer;
begin
  Result := fCalls;
end;

function TWinEventRecorder.LastEventWasClientFocus(aHwnd: HWND): Boolean;
begin
  Result := (fLastEvent = EVENT_OBJECT_FOCUS) and (fLastHwnd = aHwnd) and
    (fLastObjectId = Cardinal(OBJID_CLIENT)) and (fLastChildId = CHILDID_SELF);
end;

function TWinEventRecorder.FocusCount: Integer;
begin
  Result := fFocusCount;
end;

function TWinEventRecorder.LastFocusHwnd: HWND;
begin
  Result := fLastFocusHwnd;
end;

procedure TWinEventRecorder.WatchFocus(aHwnd: HWND);
begin
  fWatchedFocusHwnd := aHwnd;
  fWatchedFocusCount := 0;
end;

function TWinEventRecorder.WatchedFocusCount: Integer;
begin
  Result := fWatchedFocusCount;
end;

procedure TWinEventRecorder.NotifyEvent(aEvent: DWORD; aHwnd: HWND; aObjectId: Cardinal; aChildId: Cardinal);
begin
  Inc(fCalls);
  if aEvent = EVENT_OBJECT_FOCUS then
  begin
    Inc(fFocusCount);
    fLastFocusHwnd := aHwnd;
    if aHwnd = fWatchedFocusHwnd then
    begin
      Inc(fWatchedFocusCount);
    end;
  end;
  fLastEvent := aEvent;
  fLastHwnd := aHwnd;
  fLastObjectId := aObjectId;
  fLastChildId := aChildId;
  if Assigned(fOnEvent) then
  begin
    fOnEvent;
  end;
end;

procedure TActiveFormChangeProbe.HandleActiveFormChange(aSender: TObject);
begin
  Inc(fCalls);
end;

var
  gShutdownMemoryManager: TMemoryManagerEx;
  gShutdownScreenReceiver: Pointer;
  gShutdownIdleReceiver: Pointer;
  gShutdownReleasedReceivers: Integer;

function RecordShutdownFree(aBlock: Pointer): Integer;
begin
  Result := gShutdownMemoryManager.FreeMem(aBlock);
  if Result = 0 then
  begin
    if aBlock = gShutdownScreenReceiver then
    begin
      gShutdownReleasedReceivers := gShutdownReleasedReceivers or cShutdownProbeReleasedScreen;
    end;
    if aBlock = gShutdownIdleReceiver then
    begin
      gShutdownReleasedReceivers := gShutdownReleasedReceivers or cShutdownProbeReleasedIdle;
    end;
  end;
end;

procedure MarkShutdownProbePending;
begin
  if ExitCode = 0 then
  begin
    ExitCode := cShutdownProbePending;
  end;
end;

procedure TManagerEventShutdownProbe.ActiveFormChanged(aSender: TObject);
begin
  Inc(fActiveFormChanges);
  if Assigned(fPriorActiveFormChange) and ((gShutdownReleasedReceivers and cShutdownProbeReleasedScreen) = 0) then
  begin
    fPriorActiveFormChange(aSender);
  end;
end;

procedure TManagerEventShutdownProbe.Idle(aSender: TObject; var aDone: Boolean);
begin
  Inc(fIdleCalls);
  if Assigned(fPriorIdle) and ((gShutdownReleasedReceivers and cShutdownProbeReleasedIdle) = 0) then
  begin
    fPriorIdle(aSender, aDone);
  end;
end;

destructor TManagerEventShutdownProbe.Destroy;
var
  lActiveFormChanges: Integer;
  lIdleCalls: Integer;
  lDone: Boolean;
begin
  // Vcl.Forms destroys Application-owned components after the Manager unit finalizes.
  if ExitCode = cShutdownProbePending then
  begin
    ExitCode := cShutdownProbeWrongHandler;
    if (TMethod(Screen.OnActiveFormChange).Data = Self) and (TMethod(Application.OnIdle).Data = Self) then
    begin
      lActiveFormChanges := fActiveFormChanges;
      lIdleCalls := fIdleCalls;
      lDone := True;
      Screen.OnActiveFormChange(Screen);
      Application.OnIdle(Application, lDone);
      if (fActiveFormChanges = lActiveFormChanges + 1) and (fIdleCalls = lIdleCalls + 1) and lDone then
      begin
        ExitCode := 0;
        // The probe observes actual FreeMem calls and avoids dispatch to a released receiver.
        if Assigned(fPriorActiveFormChange) and (gShutdownReleasedReceivers <> 0) then
        begin
          ExitCode := cShutdownProbeReleasedBase + gShutdownReleasedReceivers;
        end;
      end;
    end;
  end;
  Screen.OnActiveFormChange := nil;
  Application.OnIdle := nil;
  if Assigned(gShutdownMemoryManager.FreeMem) then
  begin
    SetMemoryManager(gShutdownMemoryManager);
  end;
  inherited Destroy;
end;

procedure TManagerEventShutdownProbe.Install(aChained: Boolean);
var
  lMemoryManager: TMemoryManagerEx;
begin
  if not aChained then
  begin
    Screen.OnActiveFormChange := ActiveFormChanged;
    Application.OnIdle := Idle;
  end;
  TForm.Create(Self).Name := 'ManagerEventShutdownForm';
  TAccessibilityManager.Install(Application);
  Assert.IsTrue(Assigned(Screen.OnActiveFormChange) and (TMethod(Screen.OnActiveFormChange).Data <> Self),
    'The manager must install the active-form handler before finalization.');
  Assert.IsTrue(Assigned(Application.OnIdle) and (TMethod(Application.OnIdle).Data <> Self),
    'The manager must install the idle handler before finalization.');
  if aChained then
  begin
    fPriorActiveFormChange := Screen.OnActiveFormChange;
    fPriorIdle := Application.OnIdle;
    gShutdownScreenReceiver := TMethod(fPriorActiveFormChange).Data;
    gShutdownIdleReceiver := TMethod(fPriorIdle).Data;
    Screen.OnActiveFormChange := ActiveFormChanged;
    Application.OnIdle := Idle;
  end;
  GetMemoryManager(gShutdownMemoryManager);
  lMemoryManager := gShutdownMemoryManager;
  lMemoryManager.FreeMem := RecordShutdownFree;
  SetMemoryManager(lMemoryManager);
  AddExitProc(MarkShutdownProbePending);
end;

procedure TShutdownChainReceiver.ActiveFormChanged(aSender: TObject);
begin
  Inc(fScreenCalls);
  if fScreenDepth > 0 then
  begin
    fRecursed := True;
    Exit;
  end;
  if Assigned(fPriorActiveFormChange) then
  begin
    Inc(fScreenDepth);
    try
      fPriorActiveFormChange(aSender);
    finally
      Dec(fScreenDepth);
    end;
  end;
end;

procedure TShutdownChainReceiver.Idle(aSender: TObject; var aDone: Boolean);
begin
  Inc(fIdleCalls);
  if fIdleDepth > 0 then
  begin
    fRecursed := True;
    Exit;
  end;
  if Assigned(fPriorIdle) then
  begin
    Inc(fIdleDepth);
    try
      fPriorIdle(aSender, aDone);
    finally
      Dec(fIdleDepth);
    end;
  end;
end;

destructor TPreFrameworkShutdownProbe.Destroy;
begin
  // Vcl.Forms destroys Application-owned components after the Manager unit finalizes.
  if ExitCode = cShutdownProbePending then
  begin
    ExitCode := RunChecks;
  end;
  Screen.OnActiveFormChange := nil;
  Application.OnIdle := nil;
  if Assigned(gShutdownMemoryManager.FreeMem) then
  begin
    SetMemoryManager(gShutdownMemoryManager);
  end;
  fReceiverB.Free;
  fReceiverA.Free;
  inherited Destroy;
end;

function TPreFrameworkShutdownProbe.ChainIsIntact: Boolean;
var
  lExpectedIdle: TIdleEvent;
  lExpectedScreen: TNotifyEvent;
begin
  lExpectedScreen := fReceiverB.ActiveFormChanged;
  lExpectedIdle := fReceiverB.Idle;
  Result := (TMethod(Screen.OnActiveFormChange).Code = TMethod(lExpectedScreen).Code) and
    (TMethod(Screen.OnActiveFormChange).Data = TMethod(lExpectedScreen).Data) and
    (TMethod(Application.OnIdle).Code = TMethod(lExpectedIdle).Code) and
    (TMethod(Application.OnIdle).Data = TMethod(lExpectedIdle).Data);
end;

function TPreFrameworkShutdownProbe.DispatchRound(aScreenFlag, aIdleFlag: Integer): Integer;
var
  lDone: Boolean;
  lExpectedScreenA: Integer;
  lIdleA: Integer;
  lIdleB: Integer;
  lScreenA: Integer;
  lScreenB: Integer;
begin
  Result := 0;
  // Counts are relative to this snapshot, so VCL events delivered outside this dispatch cannot fail the round.
  lScreenA := fReceiverA.fScreenCalls;
  lScreenB := fReceiverB.fScreenCalls;
  Screen.OnActiveFormChange(Screen);
  lExpectedScreenA := lScreenA + Ord(fForwardScreen);
  if ((fReceiverB.fScreenCalls - lScreenB) <> 1) or (fReceiverA.fScreenCalls <> lExpectedScreenA) then
  begin
    Result := Result or aScreenFlag;
  end;
  lIdleA := fReceiverA.fIdleCalls;
  lIdleB := fReceiverB.fIdleCalls;
  lDone := True;
  Application.OnIdle(Application, lDone);
  if ((fReceiverB.fIdleCalls - lIdleB) <> 1) or ((fReceiverA.fIdleCalls - lIdleA) <> 1) or not lDone then
  begin
    Result := Result or aIdleFlag;
  end;
  if fReceiverA.fRecursed or fReceiverB.fRecursed then
  begin
    Result := Result or cPreFrameworkRecursion;
  end;
end;

function TPreFrameworkShutdownProbe.RunChecks: Integer;
var
  lFlags: Integer;
  lProvider: IRawElementProviderSimple;
begin
  if not ChainIsIntact then
  begin
    Exit(cShutdownProbeWrongHandler);
  end;

  lFlags := 0;
  try
    if TAccessibilityManagerInternals.ApplicationInstalled or (TAccessibilityManagerInternals.InstalledFormCount <> 0) then
    begin
      lFlags := lFlags or cPreFrameworkStateVisible;
    end;
    if not fForwardScreen then
    begin
      if not fForm.SetFocusedControl(fForm) or (Screen.ActiveCustomForm <> fForm) then
      begin
        Exit(cPreFrameworkResultBase + cPreFrameworkCallRaised);
      end;
    end;
    lFlags := lFlags or DispatchRound(cPreFrameworkScreenFirst, cPreFrameworkIdleFirst);
    // Public calls after Manager finalization must do nothing, raise nothing and leave every handler in place.
    try
      TAccessibilityManager.Uninstall;
      TAccessibilityManager.Install(Application);
      TAccessibilityManager.Install(fForm);
    except
      on Exception do
      begin
        lFlags := lFlags or cPreFrameworkCallRaised;
      end;
    end;
    if not ChainIsIntact then
    begin
      lFlags := lFlags or cPreFrameworkHandlerChanged;
    end;
    lFlags := lFlags or DispatchRound(cPreFrameworkScreenSecond, cPreFrameworkIdleSecond);
    if TAccessibilityManagerInternals.TryGetInstalledFormProvider(fForm, lProvider) then
    begin
      lFlags := lFlags or cPreFrameworkFormInstalled;
    end;
    lProvider := nil;
    if TAccessibilityManagerInternals.ApplicationInstalled or (TAccessibilityManagerInternals.InstalledFormCount <> 0) then
    begin
      lFlags := lFlags or cPreFrameworkStateVisible;
    end;
  except
    on Exception do
    begin
      lFlags := lFlags or cPreFrameworkCallRaised;
    end;
  end;
  if gShutdownReleasedReceivers <> 0 then
  begin
    lFlags := lFlags or cPreFrameworkReceiverReleased;
  end;

  if lFlags = 0 then
  begin
    Exit(0);
  end;
  Result := cPreFrameworkResultBase + lFlags;
end;

procedure TPreFrameworkShutdownProbe.Install(aForwardScreen: Boolean);
var
  lMemoryManager: TMemoryManagerEx;
begin
  fForwardScreen := aForwardScreen;
  fReceiverA := TShutdownChainReceiver.Create;
  fReceiverB := TShutdownChainReceiver.Create;
  Screen.OnActiveFormChange := fReceiverA.ActiveFormChanged;
  Application.OnIdle := fReceiverA.Idle;
  fForm := TForm.Create(Self);
  fForm.Name := 'ManagerEventShutdownPreFrameworkForm';
  TAccessibilityManager.Install(Application);
  Assert.IsTrue(Assigned(Screen.OnActiveFormChange) and (TMethod(Screen.OnActiveFormChange).Data <> fReceiverA),
    'The manager must install the active-form handler above receiver A.');
  Assert.IsTrue(Assigned(Application.OnIdle) and (TMethod(Application.OnIdle).Data <> fReceiverA),
    'The manager must install the idle handler above receiver A.');
  if fForwardScreen then
  begin
    fReceiverB.fPriorActiveFormChange := Screen.OnActiveFormChange;
  end;
  fReceiverB.fPriorIdle := Application.OnIdle;
  Screen.OnActiveFormChange := fReceiverB.ActiveFormChanged;
  Application.OnIdle := fReceiverB.Idle;
  // The two watch slots of the shared FreeMem recorder observe receivers A and B here.
  gShutdownScreenReceiver := Pointer(fReceiverA);
  gShutdownIdleReceiver := Pointer(fReceiverB);
  GetMemoryManager(gShutdownMemoryManager);
  lMemoryManager := gShutdownMemoryManager;
  lMemoryManager.FreeMem := RecordShutdownFree;
  SetMemoryManager(lMemoryManager);
  AddExitProc(MarkShutdownProbePending);
end;

function DescribePreFrameworkShutdownResult(aExitCode: DWORD): string;
var
  lFlags: DWORD;
begin
  case aExitCode of
    cShutdownProbePending:
      Exit('The probe destructor did not run after Manager finalization.');
    cShutdownProbeWrongHandler:
      Exit('Receiver B was not the top Screen and idle handler when the probe ran.');
  end;
  // Decode flags only inside the defined range; anything else (a runtime error, a crash) is reported as is.
  if (aExitCode <= DWORD(cPreFrameworkResultBase)) or
    (aExitCode > DWORD(cPreFrameworkResultBase + cPreFrameworkAllFlags)) then
  begin
    Exit(Format('The pre-framework shutdown child failed with exit code %d.', [aExitCode]));
  end;

  lFlags := aExitCode and not DWORD(cPreFrameworkResultBase);
  Result := Format('Pre-framework shutdown child failed (exit code %d):', [aExitCode]);
  if (lFlags and cPreFrameworkScreenFirst) <> 0 then
  begin
    Result := Result + ' first Screen.OnActiveFormChange dispatch did not call B and A once;';
  end;
  if (lFlags and cPreFrameworkIdleFirst) <> 0 then
  begin
    Result := Result + ' first Application.OnIdle dispatch did not call B and A once;';
  end;
  if (lFlags and cPreFrameworkCallRaised) <> 0 then
  begin
    Result := Result + ' a manager call or dispatch after finalization raised;';
  end;
  if (lFlags and cPreFrameworkHandlerChanged) <> 0 then
  begin
    Result := Result + ' manager calls after finalization replaced a top-level handler;';
  end;
  if (lFlags and cPreFrameworkFormInstalled) <> 0 then
  begin
    Result := Result + ' Install(Form) after finalization installed a provider;';
  end;
  if (lFlags and cPreFrameworkScreenSecond) <> 0 then
  begin
    Result := Result + ' second Screen.OnActiveFormChange dispatch did not call B and A once;';
  end;
  if (lFlags and cPreFrameworkIdleSecond) <> 0 then
  begin
    Result := Result + ' second Application.OnIdle dispatch did not call B and A once;';
  end;
  if (lFlags and cPreFrameworkRecursion) <> 0 then
  begin
    Result := Result + ' a receiver was re-entered through the framework handler (recursion);';
  end;
  if (lFlags and cPreFrameworkReceiverReleased) <> 0 then
  begin
    Result := Result + ' a receiver was freed before the probe released it;';
  end;
  if (lFlags and cPreFrameworkStateVisible) <> 0 then
  begin
    Result := Result + ' after finalization ApplicationInstalled was True or InstalledFormCount was not 0;';
  end;
end;

procedure TIdleProbe.HandleIdle(aSender: TObject; var aDone: Boolean);
begin
  Inc(fCalls);
  if Assigned(fPrior) and not fCallingPrior then
  begin
    fCallingPrior := True;
    try
      fPrior(aSender, aDone);
    finally
      fCallingPrior := False;
    end;
  end;
end;

procedure TIdleActionProbe.HandleIdle(aSender: TObject; var aDone: Boolean);
var
  lAction: TProc;
begin
  Inc(fCalls);
  if fRaiseNext then
  begin
    fRaiseNext := False;
    raise EIdleProbeFailure.Create('Idle probe failure.');
  end;
  if Assigned(fBeforeForward) then
  begin
    // Run the action once.
    lAction := fBeforeForward;
    fBeforeForward := nil;
    lAction;
  end;
  if Assigned(fPrior) then
  begin
    fPrior(aSender, aDone);
  end;
end;

procedure TChainedActiveFormChangeProbe.HandleActiveFormChange(aSender: TObject);
begin
  Inc(fCalls);
  if Assigned(fPrior) then
  begin
    fPrior(aSender);
  end;
end;

procedure TWindowProcProbe.WindowProc(var aMessage: TMessage);
begin
  if Assigned(fBeforeForward) then
  begin
    fBeforeForward;
  end;
  Inc(fCalls);
  if aMessage.Msg = WM_GETOBJECT then
  begin
    Inc(fGetObjectCalls);
  end;
  if Assigned(fPrior) then
  begin
    fPrior(aMessage);
  end;
end;

procedure TActionMenuHookLifetimeProbe.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fHook) then
  begin
    fHook := nil;
    Inc(fReleaseCount);
  end;
end;

procedure TActionMenuHookLifetimeProbe.Watch(const aWindowProc: TWndMethod);
begin
  Watch(TComponent(TMethod(aWindowProc).Data));
end;

procedure TActionMenuHookLifetimeProbe.Watch(aHook: TComponent);
begin
  fHook := aHook;
  fHookClassName := fHook.ClassName;
  fHook.FreeNotification(Self);
end;

constructor TWindowHookShutdownProbe.Create(aControl: TWinControl);
begin
  inherited Create;
  fControl := aControl;
  fHooks := TObjectList<TActionMenuHookLifetimeProbe>.Create(True);
  fNative := TWindowProcProbe.Create;
  fNative.Prior := fControl.WindowProc;
  fControl.WindowProc := fNative.WindowProc;
end;

destructor TWindowHookShutdownProbe.Destroy;
begin
  fHooks.Free;
  fHost.Free;
  fNative.Free;
  inherited Destroy;
end;

procedure TWindowHookShutdownProbe.AddHost;
begin
  fHost := TWindowProcProbe.Create;
  fHost.Prior := fControl.WindowProc;
  fControl.WindowProc := fHost.WindowProc;
end;

procedure TWindowHookShutdownProbe.CheckDispatch(aCovered: Boolean);
var
  lBefore: Integer;
  lHook: TActionMenuHookLifetimeProbe;
  lNative: TWndMethod;
  lTop: TWndMethod;
begin
  if aCovered then
  begin
    // Check each actual predecessor before dispatch. On RED, the assertion
    // fires before VCL can call the freed object, even if its bytes still look valid.
    for lHook in fHooks do
    begin
      Assert.IsNotNull(lHook.Hook, fControl.ClassName + ' still calls released ' + lHook.fHookClassName);
    end;
  end else begin
    lTop := fControl.WindowProc;
    lNative := fNative.WindowProc;
    Assert.IsTrue((TMethod(lTop).Code = TMethod(lNative).Code) and (TMethod(lTop).Data = TMethod(lNative).Data),
      'Bare control must restore its pre-install WindowProc.');
    CheckReleased;
  end;
  lBefore := fNative.Calls;
  fControl.Perform(cActionMenuProbeMessage, 0, 0);
  Assert.AreEqual(lBefore + 1, fNative.Calls, fControl.ClassName + ' must reach its original VCL procedure once.');
end;

procedure TWindowHookShutdownProbe.CheckReleased;
var
  lHook: TActionMenuHookLifetimeProbe;
begin
  for lHook in fHooks do
  begin
    Assert.AreEqual(1, lHook.ReleaseCount, lHook.fHookClassName + ' must be destroyed exactly once.');
  end;
end;

procedure TWindowHookShutdownProbe.GuardTeardown;
var
  lHook: TActionMenuHookLifetimeProbe;
begin
  if fHost <> nil then
  begin
    for lHook in fHooks do
    begin
      if lHook.Hook = nil then
      begin
        // Restore the native entry point before VCL destroys a failing fixture.
        fControl.WindowProc := fNative.WindowProc;
        Exit;
      end;
    end;
  end;
end;

procedure TWindowHookShutdownProbe.WatchChain(aClasses: TStrings);
var
  lContext: TRttiContext;
  lComponent: TComponent;
  lField: TRttiField;
  lHook: TActionMenuHookLifetimeProbe;
  lProc: TWndMethod;
begin
  lContext := TRttiContext.Create;
  try
    lProc := fControl.WindowProc;
    while TMethod(lProc).Data <> Pointer(fNative) do
    begin
      Assert.IsTrue(fHooks.Count < 8, 'WindowProc chain did not reach the pre-install procedure.');
      Assert.IsTrue(TObject(TMethod(lProc).Data) is TComponent, 'WindowProc chain contains an unknown object.');
      lComponent := TComponent(TMethod(lProc).Data);
      lField := lContext.GetType(lComponent.ClassType).GetField('fOriginalWindowProc');
      Assert.IsNotNull(lField, lComponent.ClassName + ' must expose its predecessor to the test.');
      lHook := TActionMenuHookLifetimeProbe.Create(nil);
      fHooks.Add(lHook);
      lHook.Watch(lComponent);
      aClasses.Add(lHook.fHookClassName);
      lField.GetValue(lComponent).ExtractRawData(@@lProc);
    end;
    Assert.IsTrue(fHooks.Count > 0, fControl.ClassName + ' must exercise an installed framework hook.');
  finally
    lContext.Free;
  end;
end;

procedure TActionMenuWindowProbe.WndProc(var aMessage: TMessage);
begin
  if (aMessage.Msg = WM_NCDESTROY) and (aMessage.WParam = cActionMenuProbeMessage) then
  begin
    // Exercise the framework's handle-loss path without destroying the test HWND.
    Exit;
  end;

  if aMessage.Msg = cActionMenuProbeMessage then
  begin
    Inc(fProbeCalls);
    if Assigned(fOnForward) then
    begin
      fOnForward;
    end;
    if fUninstallDuringProbe <> nil then
    begin
      TAccessibilityManager.Uninstall;
      fHookAliveAfterReentrantUninstall := fUninstallDuringProbe.Hook <> nil;
    end;
    Exit;
  end;

  if (aMessage.Msg = WM_TIMER) and (aMessage.WParam = fTimerProbeId) then
  begin
    if Assigned(fOnForward) then
    begin
      fOnForward;
    end;
    aMessage.Result := cNativeActionMenuTimerResult;
    Exit;
  end;

  if aMessage.Msg = WM_GETOBJECT then
  begin
    if aMessage.LParam = LPARAM(UiaRootObjectId) then
    begin
      aMessage.Result := cNativeActionMenuUiaResult;
    end else if aMessage.LParam = LPARAM(OBJID_CLIENT) then
    begin
      aMessage.Result := cNativeActionMenuMsaaResult;
    end;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

procedure TDestroyControlOnRecreateProbe.WindowProc(var aMessage: TMessage);
begin
  if (aMessage.Msg = CM_RECREATEWND) and (fControl <> nil) then
  begin
    FreeAndNil(fControl);
  end;
  if Assigned(fPrior) then
  begin
    fPrior(aMessage);
  end;
end;

procedure TRecreateHandleProbeAdvStringGrid.DestroyWnd;
begin
  inherited DestroyWnd;
  if Assigned(fAfterDestroyWnd) then
  begin
    fAfterDestroyWnd;
  end;
end;

procedure TRecreateHandleProbeStringGrid.DestroyWnd;
begin
  inherited DestroyWnd;
  if Assigned(fAfterDestroyWnd) then
  begin
    fAfterDestroyWnd;
  end;
end;

procedure TRecreateHandleProbeStringGrid.WndProc(var aMessage: TMessage);
var
  lNativeWindow: IAccessibilityProviderNativeWindow;
begin
  if (aMessage.Msg = WM_NCCREATE) and Supports(fProvider, IAccessibilityProviderNativeWindow, lNativeWindow) then
  begin
    fObservedCreateHwnd := lNativeWindow.NativeWindowHandle;
  end;
  inherited WndProc(aMessage);
end;

procedure TNativeAccessibleProbeControl.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_GETOBJECT then
  begin
    Inc(fGetObjectCalls);
    aMessage.Result := 13579;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

procedure TNativeAccessibleProbePageControl.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_GETOBJECT then
  begin
    aMessage.Result := 64201;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

procedure TNativeAccessibleProbeEdit.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_GETOBJECT then
  begin
    Inc(fGetObjectCalls);
    aMessage.Result := 64200;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

procedure TNativeAccessibleProbeMemo.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_GETOBJECT then
  begin
    Inc(fGetObjectCalls);
    aMessage.Result := 71802;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

procedure TNativeAccessibleProbeRichEdit.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_GETOBJECT then
  begin
    Inc(fGetObjectCalls);
    aMessage.Result := 71803;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

procedure TNativeAccessibleProbeCheckBox.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_GETOBJECT then
  begin
    Inc(fGetObjectCalls);
    aMessage.Result := 24680;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

procedure TNativeAccessibleProbeRadioButton.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_GETOBJECT then
  begin
    Inc(fGetObjectCalls);
    aMessage.Result := 97531;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

class function TCheckedReadProbeRadioButton.CheckedReadCount: Integer;
begin
  Result := fCheckedReadCount;
end;

function TCheckedReadProbeRadioButton.GetChecked: Boolean;
begin
  Inc(fCheckedReadCount);
  Result := inherited GetChecked;
end;

procedure TCheckedReadProbeRadioButton.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_KEYDOWN then
  begin
    aMessage.Result := 0;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

class procedure TCheckedReadProbeRadioButton.ResetCheckedReadCount;
begin
  fCheckedReadCount := 0;
end;

procedure TNativeAccessibleProbeListBox.WndProc(var aMessage: TMessage);
begin
  if aMessage.Msg = WM_GETOBJECT then
  begin
    Inc(fGetObjectCalls);
    aMessage.Result := 86420;
    Exit;
  end;

  inherited WndProc(aMessage);
end;

procedure TSelectionReadProbeListBox.ResetBulkSelectionMessageCount;
begin
  fBulkSelectionMessageCount := 0;
end;

procedure TSelectionReadProbeListBox.WndProc(var aMessage: TMessage);
begin
  if (aMessage.Msg = LB_GETSELCOUNT) or (aMessage.Msg = LB_GETSELITEMS) then
  begin
    Inc(fBulkSelectionMessageCount);
  end;
  inherited WndProc(aMessage);
end;

function TestProviderWindowHandle(aControl: TControl): HWND;
begin
  Result := 0;
  if aControl is TWinControl then
  begin
    Result := TWinControl(aControl).Handle;
  end;
end;

function TLyingRadioGroupAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  if aControl is TRadioGroup then
  begin
    Result := TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText);
  end else begin
    Result := TAccessibilityControlInfo.Omit;
  end;
end;

function TLyingRadioGroupAdapter.CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TLyingRadioGroupProvider.Create(TRadioGroup(aControl), aRuntimeId, aName, aHelpText, aApi) as //PALOFF STWA6 adapter contract fixes control type
    IAccessibilityProviderNode;
end;

function TLyingRadioGroupProvider.Control: TControl;
begin
  Result := fControl;
end;

constructor TLyingRadioGroupProvider.Create(aRadioGroup: TRadioGroup; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi);
var
  i: Integer;
  lButton: TRadioButton;
  lProvider: IAccessibilityProviderNode;
begin
  aRadioGroup.HandleNeeded;
  inherited CreateNode([aRuntimeId], aRadioGroup.Handle, aApi, aRadioGroup);
  fControl := aRadioGroup;
  SetProperty(UIA_NamePropertyId, aName);
  SetProperty(UIA_ControlTypePropertyId, UIA_GroupControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, aRadioGroup.ClassName);
  SetProperty(UIA_HelpTextPropertyId, aHelpText);
  SetProperty(UIA_NativeWindowHandlePropertyId, Integer(aRadioGroup.Handle));

  for i := 0 to Pred(aRadioGroup.Items.Count) do
  begin
    lButton := aRadioGroup.Buttons[i];
    lButton.HandleNeeded;
    lProvider := TTestVclControlProvider.Create(lButton, (aRuntimeId * 100) + i + 1,
      UIA_RadioButtonControlTypeId, aRadioGroup.Items[i], '', aApi) as IAccessibilityProviderNode;
    AddChild(lProvider);
  end;
end;

function TLyingRadioGroupProvider.DoElementProviderFromPoint(aX: Double; aY: Double;
  out aProvider: IRawElementProviderFragment): HResult;
begin
  aProvider := Self as IRawElementProviderFragment;
  Result := S_OK;
end;

function TTestVclControlProvider.Control: TControl;
begin
  Result := fControl;
end;

constructor TTestVclControlProvider.Create(aControl: TControl; aRuntimeId: Integer; aControlTypeId: Integer;
  const aName: string; const aHelpText: string; const aApi: IAccessibilityUiaApi);
var
  lHwnd: HWND;
begin
  lHwnd := TestProviderWindowHandle(aControl);
  inherited CreateNode([aRuntimeId], lHwnd, aApi, aControl);
  fControl := aControl;
  SetProperty(UIA_NamePropertyId, aName);
  SetProperty(UIA_ControlTypePropertyId, aControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, aControl.ClassName);
  SetProperty(UIA_HelpTextPropertyId, aHelpText);
  if lHwnd <> 0 then
  begin
    SetProperty(UIA_NativeWindowHandlePropertyId, Integer(lHwnd));
  end;
end;

function TStateFailurePanelProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  if aPatternId = UIA_TogglePatternId then
  begin
    Exit(Self as IToggleProvider);
  end;

  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TStateFailurePanelProvider.Get_ToggleState(out aState: ToggleState): HResult;
begin
  aState := ToggleState_Off;
  Result := E_UNEXPECTED;
end;

function TStateFailurePanelProvider.Toggle: HResult;
begin
  Result := E_NOTIMPL;
end;

function TStateFailurePanelAdapter.CreateProvider(aControl: TControl; aRuntimeId: Integer;
  const aName: string; const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TStateFailurePanelProvider.Create(aControl, aRuntimeId, UIA_PaneControlTypeId, aName, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

function TVirtualHoverPanelAdapter.CreateInfo(aControl: TControl;
  const aFallback: TAccessibilityTextInfo): TAccessibilityControlInfo;
begin
  if aControl is TCustomPanel then
  begin
    Result := TAccessibilityControlInfo.Include(aControl, aFallback.Name, aFallback.HelpText);
  end else begin
    Result := TAccessibilityControlInfo.Omit;
  end;
end;

function TVirtualHoverPanelAdapter.CreateProvider(aControl: TControl; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TVirtualHoverPanelProvider.Create(aControl as TCustomPanel, aRuntimeId, aName, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

constructor TVirtualHoverChildProvider.Create(aPanel: TCustomPanel; aRuntimeId: Integer;
  const aApi: IAccessibilityUiaApi);
begin
  inherited CreateNode([aRuntimeId], 0, aApi, aPanel);
  fPanel := aPanel;
  SetProperty(UIA_NamePropertyId, 'Virtual action');
  SetProperty(UIA_ControlTypePropertyId, UIA_TextControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, 'VirtualHoverChild');
end;

function TVirtualHoverChildProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lPoint: TPoint;
begin
  Result := fPanel <> nil;
  if not Result then
  begin
    aValue := Default(UiaRect);
    Exit;
  end;

  lPoint := fPanel.ClientToScreen(Point(8, 8));
  aValue.Left := lPoint.X;
  aValue.Top := lPoint.Y;
  aValue.Width := 120;
  aValue.Height := 24;
end;

constructor TVirtualHoverPanelProvider.Create(aPanel: TCustomPanel; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi);
begin
  aPanel.HandleNeeded;
  inherited CreateNode([aRuntimeId], aPanel.Handle, aApi, aPanel);
  fPanel := aPanel;
  SetProperty(UIA_NamePropertyId, aName);
  SetProperty(UIA_ControlTypePropertyId, UIA_PaneControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, aPanel.ClassName);
  SetProperty(UIA_HelpTextPropertyId, aHelpText);
  SetProperty(UIA_NativeWindowHandlePropertyId, Integer(aPanel.Handle));
  fVirtualProvider := TVirtualHoverChildProvider.Create(aPanel, (aRuntimeId * 100) + 1, aApi) as
    IAccessibilityProviderNode;
  AddChild(fVirtualProvider);
end;

function TVirtualHoverPanelProvider.Control: TControl;
begin
  Result := fPanel;
end;

function TVirtualHoverPanelProvider.DoElementProviderFromPoint(aX: Double; aY: Double;
  out aProvider: IRawElementProviderFragment): HResult;
var
  lPoint: TPoint;
begin
  lPoint := fPanel.ScreenToClient(Point(Round(aX), Round(aY)));
  if PtInRect(Rect(8, 8, 128, 32), lPoint) then
  begin
    aProvider := fVirtualProvider.FragmentProvider;
  end else begin
    aProvider := Self as IRawElementProviderFragment;
  end;
  Result := S_OK;
end;

var
  // Live test UIA mocks, so the fixture teardown can break the mock-provider reference cycles.
  gLiveManagerTestApis: TList<TManagerTestUiaApi>;

procedure ReleaseManagerTestApis;
var
  lApis: TArray<TManagerTestUiaApi>;
  lKeepAlive: TArray<IManagerTestUiaApi>;
  i: Integer;
begin
  lApis := gLiveManagerTestApis.ToArray;
  // Hold every mock while clearing: releasing one mock's references can free another mock of the list.
  SetLength(lKeepAlive, Length(lApis));
  for i := 0 to High(lApis) do
  begin
    lKeepAlive[i] := lApis[i];
  end;
  for i := 0 to High(lApis) do
  begin
    lApis[i].ReleaseRecordedReferences;
  end;
end;

procedure ResetManager;
begin
  TAccessibilityManager.Uninstall;
  TAccessibilityManagerInternals.SetFormInstaller(nil);
  TAccessibilityManagerInternals.SetUiaApi(nil);
  TAccessibilityManagerInternals.SetWinEventSink(nil);
end;

procedure TAccessibilityManagerTests.TearDown;
begin
  ResetManager;
  ReleaseManagerTestApis;
  // The freed mocks left the list; give back the capacity the test grew.
  gLiveManagerTestApis.TrimExcess;
  TAccessibilityTestProcessState.ReleaseCaches;
end;

constructor TActionMenuHookFixture.Create(aInstall: Boolean);
var
  lAction: TAction;
  lBarItem: TActionBarItem;
  lManager: TActionManager;
begin
  inherited Create;
  ResetManager;
  fApi := TManagerTestUiaApi.Create;
  fApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(fApi);
  fWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(fWinEvents);
  fHookLifetime := TActionMenuHookLifetimeProbe.Create(nil);

  fForm := TForm.Create(nil);
  lManager := TActionManager.Create(fForm);
  fMenuBar := TActionMenuWindowProbe.Create(fForm);
  fMenuBar.Parent := fForm;
  lBarItem := lManager.ActionBars.Add;
  lBarItem.ActionBar := fMenuBar;
  lAction := TAction.Create(fForm);
  lAction.ActionList := lManager;
  lAction.Caption := '&File';
  lBarItem.Items.Add.Action := lAction;
  lAction := TAction.Create(fForm);
  lAction.ActionList := lManager;
  lAction.Caption := '&Edit';
  lBarItem.Items.Add.Action := lAction;
  fMenuBar.RecreateControls;
  fMenuBar.HandleNeeded;
  fOriginalWindowProc := fMenuBar.WindowProc;
  if aInstall then
  begin
    Install;
  end;
end;

procedure TActionMenuHookFixture.Install;
begin
  TAccessibilityManager.Install(Application);
  fPriorActionMenuWindowProc := fMenuBar.WindowProc;
  DispatchSelection(0);
  Assert.IsTrue(TMethod(fPriorActionMenuWindowProc).Data <> TMethod(fMenuBar.WindowProc).Data,
    'Direct focus dispatch must install the action-menu hook.');
  fHookLifetime.Watch(fMenuBar.WindowProc);
end;

destructor TActionMenuHookFixture.Destroy;
begin
  TAccessibilityManager.Uninstall;
  if (fMenuBar <> nil) and (fHostHook <> nil) and (fHookLifetime.Hook = nil) then
  begin
    // A failing lifetime assertion must leave a callable procedure for VCL destruction.
    fMenuBar.WindowProc := fOriginalWindowProc;
  end;
  fForm.Free;
  fHostHook.Free;
  fHookLifetime.Free;
  ResetManager;
  inherited Destroy;
end;

procedure TActionMenuHookFixture.ChainHostHook;
begin
  fHostHook := TWindowProcProbe.Create;
  fHostHook.Prior := fMenuBar.WindowProc;
  fMenuBar.WindowProc := fHostHook.WindowProc;
end;

procedure TActionMenuHookFixture.DispatchSelection(aIndex: Integer);
begin
  TAccessibilityManagerInternals.DispatchActionMenuFocus(fMenuBar.Handle, Succ(aIndex));
end;

procedure TActionMenuHookFixture.ReadUiaProvider(out aProvider: IAccessibilityProviderNode);
begin
  Assert.AreEqual<LRESULT>(2468, fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId));
  Assert.IsTrue(Supports(fApi.ReturnedProvider, IAccessibilityProviderNode, aProvider));
end;

constructor TActionMenuSequenceFixture.Create(aPoint: TActionMenuReentryPoint);
begin
  inherited Create;
  fPoint := aPoint;
  fActive := True;
  fWatchedHooks := TObjectList<TActionMenuHookLifetimeProbe>.Create(True);
  fHosts := TObjectList<TWindowProcProbe>.Create(True);
  Watch(TComponent(TMethod(fPriorActionMenuWindowProc).Data), True);
  fPredecessorHook := fWatchedHooks[0];
  WatchInstalledPredecessors;
  TAccessibilityManagerInternals.SetActionMenuMsaaMarshal(MarshalMsaa);
end;

destructor TActionMenuSequenceFixture.Destroy;
begin
  TAccessibilityManagerInternals.SetActionMenuMsaaMarshal(nil);
  if fApi <> nil then
  begin
    fApi.WatchActionMenu(0, fPoint, nil);
  end;
  try
    inherited Destroy;
  finally
    fWatchedHooks.Free;
    fHosts.Free;
  end;
end;

function TActionMenuSequenceFixture.FindWatchedHook(aHook: Pointer): TActionMenuHookLifetimeProbe;
var
  lProbe: TActionMenuHookLifetimeProbe;
begin
  if Pointer(fHookLifetime.Hook) = aHook then
  begin
    Exit(fHookLifetime);
  end;
  for lProbe in fWatchedHooks do
  begin
    if Pointer(lProbe.Hook) = aHook then
    begin
      Exit(lProbe);
    end;
  end;
  Result := nil;
end;

procedure TActionMenuSequenceFixture.Watch(aHook: TComponent; aIsMenuHook: Boolean);
var
  lProbe: TActionMenuHookLifetimeProbe;
begin
  if FindWatchedHook(Pointer(aHook)) = nil then
  begin
    lProbe := TActionMenuHookLifetimeProbe.Create(nil);
    fWatchedHooks.Add(lProbe);
    lProbe.Watch(aHook);
    lProbe.fIsMenuHook := aIsMenuHook;
  end;
end;

procedure TActionMenuSequenceFixture.WatchInstalledPredecessors;
var
  lControlHook: TComponent;
  lFormHook: TComponent;
begin
  TAccessibilityManagerInternals.ReadInstalledWindowHooks(fForm, fMenuBar, lFormHook, lControlHook);
  Assert.IsNotNull(lFormHook, 'Installed form must have a framework hook.');
  Watch(lFormHook, False);
  Watch(TComponent(TMethod(fForm.WindowProc).Data), False);
  if lControlHook <> nil then
  begin
    Watch(lControlHook, True);
  end;
end;

procedure TActionMenuSequenceFixture.WatchMenuProcedure;
begin
  Watch(TComponent(TMethod(fMenuBar.WindowProc).Data), True);
end;

procedure TActionMenuSequenceFixture.AddHost;
var
  lHost: TWindowProcProbe;
  lProbe: TActionMenuHookLifetimeProbe;
begin
  lHost := TWindowProcProbe.Create;
  fHosts.Add(lHost);
  lHost.Prior := fMenuBar.WindowProc;
  lProbe := FindWatchedHook(TMethod(lHost.Prior).Data);
  if lProbe <> nil then
  begin
    lHost.fBeforeForward :=
      procedure
      begin
        Assert.IsNotNull(lProbe.Hook, 'The host is about to call a released framework hook.');
      end;
  end;
  fMenuBar.WindowProc := lHost.WindowProc;
end;

procedure TActionMenuSequenceFixture.Apply(aOperation: TActionMenuReentryOperation);
var
  lCurrent: TWndMethod;
  lHost: TWindowProcProbe;
begin
  case aOperation of
    roUninstall, roReinstall:
      begin
        TAccessibilityManager.Uninstall;
        fActive := False;
        fExpectedMapping := nil;
        fRetiredDuringReentry := True;
        if (aOperation = roReinstall) and (fMenuBar <> nil) then
        begin
          TAccessibilityManager.Install(Application);
          fActive := True;
          WatchInstalledPredecessors;
          WatchMenuProcedure;
          if not (fPoint in [rpListener, rpNotification]) then
          begin
            DispatchSelection(1);
            WatchMenuProcedure;
            Assert.AreEqual<LRESULT>(2468, fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
              'Nested lookup must return the fresh provider.');
            fExpectedMapping := fApi.ActionMenuMapping;
            Assert.IsTrue(fExpectedMapping <> nil, 'Nested lookup must map the fresh provider.');
          end;
        end;
      end;
    roAddHost:
      if fMenuBar <> nil then
      begin
        AddHost;
      end;
    roRemoveHost:
      if fMenuBar <> nil then
      begin
        lCurrent := fMenuBar.WindowProc;
        for lHost in fHosts do
        begin
          if TMethod(lCurrent).Data = Pointer(lHost) then
          begin
            fMenuBar.WindowProc := lHost.Prior;
            Break;
          end;
        end;
      end;
    roDestroy:
      begin
        FreeAndNil(fMenuBar);
        fExpectedMapping := nil;
        fRetiredDuringReentry := True;
      end;
  end;
end;

procedure TActionMenuSequenceFixture.Enter;
var
  lOperation: TActionMenuReentryOperation;
begin
  if fListenChecksToSkip > 0 then
  begin
    Dec(fListenChecksToSkip);
    Exit;
  end;
  if fExecuted > 0 then
  begin
    Exit;
  end;
  Inc(fExecuted);
  if fPoint = rpNotification then
  begin
    fListenerCallsAtNotification := fApi.ClientsAreListeningCalls;
  end else if fPoint in [rpMappingRelease, rpProviderDisconnect] then
  begin
    // A synchronous client can query the retiring HWND from inside either callout.
    Assert.AreEqual<LRESULT>(cNativeActionMenuUiaResult, fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
      'The retired UIA provider must already be withdrawn on entering the callout.');
    Assert.AreEqual<LRESULT>(cNativeActionMenuMsaaResult, fMenuBar.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)),
      'The retired MSAA provider must already be withdrawn on entering the callout.');
  end;
  fExpectedMapping := fApi.ActionMenuMapping;
  for lOperation in fOperations do
  begin
    Apply(lOperation);
  end;
  fOldHookSurvived := fHookLifetime.Hook <> nil;
  fOldControlHookSurvived := fPredecessorHook.Hook <> nil;
  fNotificationsAtReturn := fApi.NotificationCalls;
  fEventsAtReturn := fWinEvents.CallCount;
  fCompletedReentry := True;
end;

function TActionMenuSequenceFixture.MarshalMsaa(aWParam: WPARAM; const aAccessible: IAccessible): LRESULT;
var
  lChild: OleVariant;
  lName: WideString;
begin
  lChild := CHILDID_SELF;
  Assert.AreEqual<HRESULT>(S_OK, aAccessible.Get_accName(lChild, lName));
  fMsaaName := lName;
  if fPoint = rpMsaa then
  begin
    Enter;
  end;
  Result := 2469;
end;

function TActionMenuSequenceFixture.RunOuterCall: LRESULT;
begin
  Result := 0;
  fApi.WatchActionMenu(fMenuBar.Handle, fPoint, Enter);
  case fPoint of
    rpUia:
      Result := fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId);
    rpMsaa:
      Result := fMenuBar.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT));
    rpListener, rpNotification:
      begin
        fListenerCallsBeforeOuter := fApi.ClientsAreListeningCalls;
        DispatchSelection(0);
      end;
    rpMappingRelease, rpProviderDisconnect:
      begin
        Assert.AreEqual<LRESULT>(2468, fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
          'Provider must be mapped before simulating handle loss.');
        fMenuBar.Perform(WM_NCDESTROY, cActionMenuProbeMessage, 0);
      end;
    rpForward:
      begin
        fMenuBar.fOnForward := Enter;
        fMenuBar.Perform(cActionMenuProbeMessage, 0, 0);
      end;
    rpTimer:
      begin
        fMenuBar.fOnForward := Enter;
        fMenuBar.fTimerProbeId := WPARAM(fHookLifetime.Hook);
        Result := fMenuBar.Perform(WM_TIMER, fMenuBar.fTimerProbeId, 0);
      end;
  end;
end;

procedure TActionMenuSequenceFixture.CheckRoutes;
begin
  if fMenuBar = nil then
  begin
    Exit;
  end;
  if fActive then
  begin
    // Activate any replacement after the old focus-dispatch guard is clear.
    if fRetiredDuringReentry and (fPoint in [rpListener, rpNotification]) then
    begin
      DispatchSelection(1);
      WatchMenuProcedure;
    end else if not fRetiredDuringReentry and (fPoint in [rpMappingRelease, rpProviderDisconnect]) then
    begin
      DispatchSelection(0);
    end;
    Assert.AreEqual<LRESULT>(2468, fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId));
    Assert.IsTrue(fApi.ActionMenuMapping <> nil, 'Current UIA provider must be mapped.');
    if fExpectedMapping <> nil then
    begin
      Assert.IsTrue(fExpectedMapping = fApi.ActionMenuMapping, 'Lookup must keep the same current provider.');
    end;
    Assert.AreEqual<LRESULT>(2469, fMenuBar.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
    if fRetiredDuringReentry then
    begin
      Assert.AreEqual('Edit', fMsaaName, 'MSAA must expose the fresh selection.');
    end else begin
      Assert.AreEqual('File', fMsaaName, 'MSAA must expose the original selection.');
    end;
  end else begin
    Assert.AreEqual<LRESULT>(cNativeActionMenuUiaResult, fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId));
    Assert.AreEqual<LRESULT>(cNativeActionMenuMsaaResult, fMenuBar.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
  end;
end;

procedure TActionMenuSequenceFixture.CheckHooksReleased;
var
  lProbe: TActionMenuHookLifetimeProbe;
begin
  TAccessibilityManager.Uninstall;
  FreeAndNil(fMenuBar);
  FreeAndNil(fForm);
  Assert.AreEqual(1, fHookLifetime.ReleaseCount, 'Original action-menu hook must be destroyed exactly once.');
  for lProbe in fWatchedHooks do
  begin
    Assert.AreEqual(1, lProbe.ReleaseCount, lProbe.fHookClassName + ' must be destroyed exactly once.');
  end;
end;

procedure TActionMenuSequenceFixture.Run(const aOperations: array of TActionMenuReentryOperation;
  aInitiallyCovered: Boolean);
var
  lOuterResult: LRESULT;
  lOperation: TActionMenuReentryOperation;
  lProbe: TActionMenuHookLifetimeProbe;
begin
  for lOperation in aOperations do
  begin
    fOperations := fOperations + [lOperation];
  end;
  if aInitiallyCovered then
  begin
    AddHost;
  end;
  lOuterResult := RunOuterCall;
  Assert.AreEqual(1, fExecuted, 'The requested reentry point must be reached.');
  // The WinEvent entry point logs exceptions raised inside callbacks.
  Assert.IsTrue(fCompletedReentry, 'Every operation in the reentry callback must complete.');
  if fPoint = rpNotification then
  begin
    Assert.AreEqual(fListenerCallsBeforeOuter + 1, fListenerCallsAtNotification,
      'Entering publication must reuse the listener check for the current installation.');
  end;
  if fRetiredDuringReentry then
  begin
    Assert.AreEqual(fNotificationsAtReturn, fApi.NotificationCalls, 'Retired selection was published.');
    Assert.AreEqual(fEventsAtReturn, fWinEvents.CallCount, 'Retired MSAA event was published.');
  end;
  if fExpectedMapping <> nil then
  begin
    Assert.IsTrue(fApi.ActionMenuMapping = fExpectedMapping, 'Retired UIA call erased the fresh HWND mapping.');
  end else if not fActive or (fMenuBar = nil) then
  begin
    Assert.IsTrue(fApi.ActionMenuMapping = nil, 'A retired HWND mapping survived.');
  end;
  if not (fPoint in [rpListener, rpNotification]) then
  begin
    Assert.IsTrue(fOldHookSurvived, 'Action-menu hook was released while its callback was running.');
  end;
  if fPoint in [rpForward, rpTimer] then
  begin
    Assert.IsTrue(fOldControlHookSurvived, 'Predecessor control hook was released while forwarding.');
  end;
  if fPoint = rpTimer then
  begin
    Assert.AreEqual<LRESULT>(cNativeActionMenuTimerResult, lOuterResult,
      'The action-menu hook must forward timer messages to its predecessor.');
  end;
  if fRetiredDuringReentry and (fMenuBar <> nil) then
  begin
    if fPoint = rpUia then
    begin
      Assert.AreEqual<LRESULT>(cNativeActionMenuUiaResult, lOuterResult, 'Retired UIA request must return native result.');
    end else if fPoint = rpMsaa then
    begin
      Assert.AreEqual<LRESULT>(cNativeActionMenuMsaaResult, lOuterResult, 'Retired MSAA request must return native result.');
    end;
  end;
  if fMenuBar = nil then
  begin
    Assert.AreEqual(1, fHookLifetime.ReleaseCount, 'Control destruction must release the action-menu hook.');
    for lProbe in fWatchedHooks do
    begin
      if lProbe.fIsMenuHook then
      begin
        Assert.AreEqual(1, lProbe.ReleaseCount, lProbe.fHookClassName + ' is released at control destruction.');
      end;
    end;
  end;
  CheckRoutes;
  CheckHooksReleased;
end;

procedure TActionMenuSequenceFixture.CheckSingleListenerQuery;
var
  lChecks: Integer;
  lNotifications: Integer;
begin
  AddHost;
  fOperations := [roUninstall];
  fListenChecksToSkip := 1;
  lChecks := fApi.ClientsAreListeningCalls;
  lNotifications := fApi.NotificationCalls;
  fApi.WatchActionMenu(fMenuBar.Handle, rpListener, Enter);
  DispatchSelection(0);
  if fExecuted > 0 then
  begin
    Assert.AreEqual(fNotificationsAtReturn, fApi.NotificationCalls,
      'Selection was published after the second listener query completed uninstall.');
  end;
  Assert.AreEqual(lChecks + 1, fApi.ClientsAreListeningCalls, 'Selection needs one listener query.');
  Assert.AreEqual(lNotifications + 1, fApi.NotificationCalls, 'Current selection must publish exactly once.');
end;

type
  TFanoutExpectation = record
    UiaFocusCount: Integer;
    UiaSelectionCount: Integer;
    UiaTogglePropertyCount: Integer;
    UiaSelectionPropertyCount: Integer;
    UiaNotificationCount: Integer;
    MsaaFocusCount: Integer;
    MsaaStateChangeCount: Integer;
  end;

function Fanout(aUiaFocusCount: Integer; aUiaSelectionCount: Integer; aUiaTogglePropertyCount: Integer;
  aUiaSelectionPropertyCount: Integer; aUiaNotificationCount: Integer; aMsaaFocusCount: Integer;
  aMsaaStateChangeCount: Integer): TFanoutExpectation;
begin
  Result.UiaFocusCount := aUiaFocusCount;
  Result.UiaSelectionCount := aUiaSelectionCount;
  Result.UiaTogglePropertyCount := aUiaTogglePropertyCount;
  Result.UiaSelectionPropertyCount := aUiaSelectionPropertyCount;
  Result.UiaNotificationCount := aUiaNotificationCount;
  Result.MsaaFocusCount := aMsaaFocusCount;
  Result.MsaaStateChangeCount := aMsaaStateChangeCount;
end;

procedure AssertInteractionFanout(const aMetrics: TAccessibilityProviderHotspotMetrics; const aScenario: string;
  const aExpected: TFanoutExpectation);
var
  lAutomationCount: Integer;
  lDetails: string;
  lPropertyCount: Integer;
  lUiaCount: Integer;
begin
  lAutomationCount := aExpected.UiaFocusCount + aExpected.UiaSelectionCount;
  lDetails := aMetrics.ToJson(aScenario, 'Manager test');
  lPropertyCount := aExpected.UiaTogglePropertyCount + aExpected.UiaSelectionPropertyCount;
  lUiaCount := lAutomationCount + lPropertyCount + aExpected.UiaNotificationCount;
  Assert.AreEqual(lUiaCount, aMetrics.SupplementalUiaEventCount,
    aScenario + ': total UIA events. ' + lDetails);
  Assert.AreEqual(lAutomationCount, aMetrics.SupplementalUiaAutomationEventCount,
    aScenario + ': automation events');
  Assert.AreEqual(aExpected.UiaFocusCount, aMetrics.SupplementalUiaFocusEventCount,
    aScenario + ': UIA focus events');
  Assert.AreEqual(aExpected.UiaSelectionCount, aMetrics.SupplementalUiaSelectionEventCount,
    aScenario + ': UIA selection events');
  Assert.AreEqual(0, aMetrics.SupplementalUiaOtherAutomationEventCount,
    aScenario + ': other UIA automation events');
  Assert.AreEqual(lPropertyCount, aMetrics.SupplementalUiaPropertyChangedEventCount,
    aScenario + ': UIA property events');
  Assert.AreEqual(aExpected.UiaTogglePropertyCount, aMetrics.SupplementalUiaTogglePropertyChangedEventCount,
    aScenario + ': UIA toggle property events');
  Assert.AreEqual(aExpected.UiaSelectionPropertyCount,
    aMetrics.SupplementalUiaSelectionPropertyChangedEventCount,
    aScenario + ': UIA selection property events');
  Assert.AreEqual(0, aMetrics.SupplementalUiaOtherPropertyChangedEventCount,
    aScenario + ': other UIA property events');
  Assert.AreEqual(aExpected.UiaNotificationCount, aMetrics.SupplementalUiaNotificationEventCount,
    aScenario + ': UIA notification events');
  Assert.AreEqual(0, aMetrics.SupplementalUiaStructureChangedEventCount,
    aScenario + ': UIA structure events');
  Assert.AreEqual(aExpected.MsaaFocusCount + aExpected.MsaaStateChangeCount,
    aMetrics.SupplementalMsaaEventCount,
    aScenario + ': total MSAA events. ' + lDetails);
  Assert.AreEqual(aExpected.MsaaFocusCount, aMetrics.SupplementalMsaaFocusEventCount,
    aScenario + ': MSAA focus events');
  Assert.AreEqual(aExpected.MsaaStateChangeCount, aMetrics.SupplementalMsaaStateChangeEventCount,
    aScenario + ': MSAA state events');
  Assert.AreEqual(0, aMetrics.SupplementalMsaaSelectionEventCount, aScenario + ': MSAA selection events');
  Assert.AreEqual(0, aMetrics.SupplementalMsaaOtherEventCount, aScenario + ': other MSAA events');
end;

procedure AssertCheckedInteractionFanout(aRadioButton: TRadioButton;
  const aMetrics: TAccessibilityProviderHotspotMetrics; const aScenario: string;
  const aExpected: TFanoutExpectation);
begin
  Assert.IsTrue(aRadioButton.Checked);
  AssertInteractionFanout(aMetrics, aScenario, aExpected);
end;

procedure AssertBlankHoverReResolved(aPanel: TCustomPanel; const aApi: IManagerTestUiaApi;
  const aPoint: TPoint; const aReason: string);
begin
  aApi.ResetClientsAreListeningCalls;
  aPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(aPoint));
  Assert.AreEqual(1, aApi.ClientsAreListeningCalls, aReason);
end;

procedure HideTestForm(aForm: TCustomForm);
begin
  if (aForm <> nil) and aForm.Visible then
  begin
    aForm.Hide;
    Application.ProcessMessages;
  end;
end;

function T112ArtifactFileName: string;
var
  lAgentsDir: string;
  lRunsDir: string;
begin
  lAgentsDir := TPath.Combine(GetCurrentDir, '.agents');
  lRunsDir := TPath.Combine(lAgentsDir, 'runs');
  ForceDirectories(lRunsDir);
  Result := TPath.Combine(lRunsDir, 't112-active-form-current.json');
end;

function T112MillisecondsFromTicks(aTicks: Int64): Double;
begin
  Result := (aTicks * 1000.0) / TStopwatch.Frequency;
end;

function T112NearestRankIndex(aSampleCount: Integer; aPercentile: Integer): Integer;
begin
  Result := (((aSampleCount * aPercentile) + 99) div 100) - 1;
end;

procedure WriteT112Artifact(const aSamples: TArray<Int64>; aInactiveFormCount: Integer;
  aFirstActivationTicks: Int64);
const
{$IFDEF RELEASE}
  cBuildConfiguration = 'Release';
{$ELSE}
  cBuildConfiguration = 'Debug';
{$ENDIF}
var
  lDiagnosticsState: string;
  lJson: string;
  lSampleCount: Integer;
begin
  lSampleCount := Length(aSamples);
  if TAccessibilityDiagnostics.Enabled then
  begin
    lDiagnosticsState := 'enabled';
  end else begin
    lDiagnosticsState := 'disabled';
  end;
  lJson := Format('{"scenario":"t112-active-form-change","phase":"warm-installed-active-form-callback",' + //PALOFF WARN64 verified 15 placeholders and arguments
    '"buildConfiguration":"%s","diagnosticsState":"%s","sampleCount":%d,"inactiveFormCount":%d,' +
    '"stopwatchFrequency":%d,"firstActivationTicks":%d,"firstActivationMs":%.6f,' +
    '"medianTicks":%d,"p95Ticks":%d,"p99Ticks":%d,"maximumTicks":%d,' +
    '"medianMs":%.6f,"p95Ms":%.6f,"p99Ms":%.6f,"maximumMs":%.6f}',
    [cBuildConfiguration, lDiagnosticsState, lSampleCount, aInactiveFormCount, TStopwatch.Frequency,
    aFirstActivationTicks, T112MillisecondsFromTicks(aFirstActivationTicks),
    aSamples[T112NearestRankIndex(lSampleCount, 50)], aSamples[T112NearestRankIndex(lSampleCount, 95)],
    aSamples[T112NearestRankIndex(lSampleCount, 99)], aSamples[Pred(lSampleCount)],
    T112MillisecondsFromTicks(aSamples[T112NearestRankIndex(lSampleCount, 50)]),
    T112MillisecondsFromTicks(aSamples[T112NearestRankIndex(lSampleCount, 95)]),
    T112MillisecondsFromTicks(aSamples[T112NearestRankIndex(lSampleCount, 99)]),
    T112MillisecondsFromTicks(aSamples[Pred(lSampleCount)])], TFormatSettings.Invariant);
  TFile.WriteAllText(T112ArtifactFileName, lJson, TEncoding.UTF8);
end;

function ActivateT112Form(aForm: TCustomForm): Int64;
var
  lStopwatch: TStopwatch;
begin
  lStopwatch := TStopwatch.StartNew;
  aForm.Show;
  Application.ProcessMessages;
  Result := lStopwatch.ElapsedTicks;
end;

function CountT112InstalledForms(const aRecorder: IFormInstallRecorder; const aForms: TArray<TForm>): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to Pred(Length(aForms)) do
  begin
    if aRecorder.CountFor(aForms[i]) > 0 then
    begin
      Inc(Result);
    end;
  end;
end;

procedure CreateT112FutureForms(aOwner: TObjectList<TForm>; aInactiveFormCount: Integer;
  out aInactiveForms: TArray<TForm>; var aActiveForm: TForm);
var
  i: Integer;
begin
  SetLength(aInactiveForms, aInactiveFormCount);
  for i := 0 to Pred(aInactiveFormCount) do
  begin
    aInactiveForms[i] := TForm.Create(nil);
    aOwner.Add(aInactiveForms[i]);
  end;
  aActiveForm := TForm.Create(nil);
  aOwner.Add(aActiveForm);
end;

procedure MeasureT112ActiveFormChanges(aInactiveFormCount: Integer; aFirstActivationTicks: Int64);
const
  cSampleCount = 200;
var
  i: Integer;
  lSamples: TArray<Int64>;
  lStopwatch: TStopwatch;
begin
  SetLength(lSamples, cSampleCount);
  for i := 0 to Pred(cSampleCount) do
  begin
    lStopwatch := TStopwatch.StartNew;
    Screen.OnActiveFormChange(Screen);
    lSamples[i] := lStopwatch.ElapsedTicks;
  end;
  TArray.Sort<Int64>(lSamples);
  WriteT112Artifact(lSamples, aInactiveFormCount, aFirstActivationTicks);
end;

constructor TManagerTestUiaApi.Create;
begin
  inherited Create;
  gLiveManagerTestApis.Add(Self);
end;

destructor TManagerTestUiaApi.Destroy;
begin
  gLiveManagerTestApis.Remove(Self);
  inherited Destroy;
end;

procedure TManagerTestUiaApi.ReleaseRecordedReferences;
begin
  fActionMenuMapping := nil;
  fActionMenuDisconnectTarget := nil;
  fCalloutObserver := nil;
  fIdleObserver := nil;
  fOnActionMenuReentry := nil;
  fLastEventProvider := nil;
  fLastNotificationProvider := nil;
  fRecordedFocusProviders := nil;
  fRecordedNotificationTexts := nil;
  fPropertyObserver := nil;
  fWatchedFocusProvider := nil;
  fLastLabeledByNewValue := Unassigned;
  fLastLabeledByOldValue := Unassigned;
  fLastPropertyChangedNewValue := Unassigned;
  fLastPropertyChangedOldValue := Unassigned;
  fLastPropertyChangedProvider := nil;
  fLastStructureChangeProvider := nil;
  fReturnedProvider := nil;
end;

function TManagerTestUiaApi.ActionMenuMapping: IRawElementProviderSimple;
begin
  Result := fActionMenuMapping;
end;

procedure TManagerTestUiaApi.WatchActionMenu(aHwnd: HWND; aPoint: TActionMenuReentryPoint; const aReenter: TProc);
begin
  fActionMenuHwnd := aHwnd;
  fActionMenuDisconnectTarget := nil;
  fWatchPoint := aPoint;
  fOnActionMenuReentry := aReenter;
end;

function TManagerTestUiaApi.ClientsAreListening: Boolean;
begin
  Inc(fClientsAreListeningCalls);
  if (fWatchPoint = rpListener) and Assigned(fOnActionMenuReentry) then
  begin
    fOnActionMenuReentry;
  end;
  Result := fClientsAreListening;
end;

function TManagerTestUiaApi.ClientsAreListeningCalls: Integer;
begin
  Result := fClientsAreListeningCalls;
end;

function TManagerTestUiaApi.DisconnectProvider(const aProvider: IRawElementProviderSimple): HRESULT;
begin
  Inc(fDisconnectCalls);
  if (fWatchPoint = rpProviderDisconnect) and (aProvider = fActionMenuDisconnectTarget) and
    Assigned(fOnActionMenuReentry) then
  begin
    fOnActionMenuReentry;
  end;
  if Assigned(fCalloutObserver) then
  begin
    fCalloutObserver(cReentryCalloutDisconnect, 0, aProvider);
  end;
  Result := S_OK;
end;

procedure TManagerTestUiaApi.SetCalloutObserver(const aObserver: TManagerTestCallout);
begin
  fCalloutObserver := aObserver;
end;

procedure TManagerTestUiaApi.SetIdleObserver(const aObserver: TManagerTestCallout);
begin
  fIdleObserver := aObserver;
end;

function TManagerTestUiaApi.DisconnectCalls: Integer;
begin
  Result := fDisconnectCalls;
end;

function TManagerTestUiaApi.EventCalls: Integer;
begin
  Result := fEventCalls;
end;

function TManagerTestUiaApi.HostProviderFromHwnd(aHwnd: HWND; out aProvider: IRawElementProviderSimple): HRESULT;
begin
  Inc(fHostCalls);
  fLastHostHwnd := aHwnd;
  aProvider := nil;
  Result := S_FALSE;
end;

function TManagerTestUiaApi.HostCalls: Integer;
begin
  Result := fHostCalls;
end;

function TManagerTestUiaApi.LastEventId: EVENTID;
begin
  Result := fLastEventId;
end;

function TManagerTestUiaApi.LastEventProvider: IRawElementProviderSimple;
begin
  Result := fLastEventProvider;
end;

function TManagerTestUiaApi.LastHwnd: HWND;
begin
  Result := fLastHwnd;
end;

function TManagerTestUiaApi.LastHostHwnd: HWND;
begin
  Result := fLastHostHwnd;
end;

function TManagerTestUiaApi.LastLParam: LPARAM;
begin
  Result := fLastLParam;
end;

function TManagerTestUiaApi.LastNotificationProcessing: NotificationProcessing;
begin
  Result := fLastNotificationProcessing;
end;

function TManagerTestUiaApi.LastNotificationProvider: IRawElementProviderSimple;
begin
  Result := fLastNotificationProvider;
end;

procedure TManagerTestUiaApi.RecordNotificationTexts(aTexts: TList<string>);
begin
  fRecordedNotificationTexts := aTexts;
end;

procedure TManagerTestUiaApi.WatchFocusProvider(const aProvider: IRawElementProviderSimple);
begin
  fWatchedFocusProvider := aProvider;
  fWatchedFocusCalls := 0;
end;

function TManagerTestUiaApi.WatchedFocusCalls: Integer;
begin
  Result := fWatchedFocusCalls;
end;

function TManagerTestUiaApi.PreviousNotificationText: string;
begin
  Result := fPreviousNotificationText;
end;

function TManagerTestUiaApi.LastNotificationText: string;
begin
  Result := fLastNotificationText;
end;

function TManagerTestUiaApi.LabeledByPropertyChangedCalls: Integer;
begin
  Result := fLabeledByPropertyChangedCalls;
end;

function TManagerTestUiaApi.LastLabeledByNewValue: OleVariant;
begin
  Result := fLastLabeledByNewValue;
end;

function TManagerTestUiaApi.LastLabeledByOldValue: OleVariant;
begin
  Result := fLastLabeledByOldValue;
end;

function TManagerTestUiaApi.LastPropertyChangedNewValue: OleVariant;
begin
  Result := fLastPropertyChangedNewValue;
end;

function TManagerTestUiaApi.LastPropertyChangedOldValue: OleVariant;
begin
  Result := fLastPropertyChangedOldValue;
end;

function TManagerTestUiaApi.LastPropertyChangedPropertyId: PROPERTYID;
begin
  Result := fLastPropertyChangedPropertyId;
end;

function TManagerTestUiaApi.LastPropertyChangedProvider: IRawElementProviderSimple;
begin
  Result := fLastPropertyChangedProvider;
end;

function TManagerTestUiaApi.LastStructureChangeProvider: IRawElementProviderSimple;
begin
  Result := fLastStructureChangeProvider;
end;

function TManagerTestUiaApi.LastStructureChangeType: StructureChangeType;
begin
  Result := fLastStructureChangeType;
end;

function TManagerTestUiaApi.LastWParam: WPARAM;
begin
  Result := fLastWParam;
end;

function TManagerTestUiaApi.NotificationCalls: Integer;
begin
  Result := fNotificationCalls;
end;

function TManagerTestUiaApi.PropertyChangedCalls: Integer;
begin
  Result := fPropertyChangedCalls;
end;

function TManagerTestUiaApi.ReturnedProvider: IRawElementProviderSimple;
begin
  Result := fReturnedProvider;
end;

procedure TManagerTestUiaApi.RecordFocusProviders(aProviders: TList<IRawElementProviderSimple>);
begin
  fRecordedFocusProviders := aProviders;
end;

function TManagerTestUiaApi.RaiseAutomationEvent(const aProvider: IRawElementProviderSimple;
  aEventId: EVENTID): HRESULT;
begin
  Inc(fEventCalls);
  fLastEventProvider := aProvider;
  fLastEventId := aEventId;
  if (fRecordedFocusProviders <> nil) and (aEventId = UIA_AutomationFocusChangedEventId) then
  begin
    fRecordedFocusProviders.Add(aProvider);
  end;
  if (fWatchedFocusProvider <> nil) and (aProvider = fWatchedFocusProvider) and
    (aEventId = UIA_AutomationFocusChangedEventId) then
  begin
    Inc(fWatchedFocusCalls);
  end;
  Result := S_OK;
end;

procedure TManagerTestUiaApi.WatchPropertyChanges(const aObserver:
  TProc<IRawElementProviderSimple, PROPERTYID, OleVariant, OleVariant>);
begin
  fPropertyObserver := aObserver;
end;

function TManagerTestUiaApi.RaiseAutomationPropertyChanged(const aProvider: IRawElementProviderSimple;
  aPropertyId: PROPERTYID; const aOldValue: OleVariant; const aNewValue: OleVariant): HRESULT;
begin
  Inc(fPropertyChangedCalls);
  if Assigned(fPropertyObserver) then
  begin
    fPropertyObserver(aProvider, aPropertyId, aOldValue, aNewValue);
  end;
  if aPropertyId = UIA_LabeledByPropertyId then
  begin
    Inc(fLabeledByPropertyChangedCalls);
    fLastLabeledByOldValue := aOldValue;
    fLastLabeledByNewValue := aNewValue;
  end;
  fLastPropertyChangedProvider := aProvider;
  fLastPropertyChangedPropertyId := aPropertyId;
  fLastPropertyChangedOldValue := aOldValue;
  fLastPropertyChangedNewValue := aNewValue;
  if Assigned(fIdleObserver) then
  begin
    fIdleObserver(cIdlePropertyCallout, 0, aProvider);
  end;
  Result := S_OK;
end;

function TManagerTestUiaApi.RaiseNotification(const aProvider: IRawElementProviderSimple;
  aNotificationKind: NotificationKind; aNotificationProcessing: NotificationProcessing; const aDisplayString: WideString;
  const aActivityId: WideString): HRESULT;
begin
  Inc(fNotificationCalls);
  fLastNotificationProcessing := aNotificationProcessing;
  fLastNotificationProvider := aProvider;
  fPreviousNotificationText := fLastNotificationText;
  fLastNotificationText := aDisplayString;
  if fRecordedNotificationTexts <> nil then
  begin
    fRecordedNotificationTexts.Add(aDisplayString);
  end;
  if (fWatchPoint = rpNotification) and Assigned(fOnActionMenuReentry) then
  begin
    fOnActionMenuReentry;
  end;
  Result := S_OK;
end;

function TManagerTestUiaApi.RaiseStructureChanged(const aProvider: IRawElementProviderSimple;
  aStructureChangeType: StructureChangeType; const aRuntimeId: TArray<Integer>): HRESULT;
begin
  Inc(fStructureChangedCalls);
  fLastStructureChangeProvider := aProvider;
  fLastStructureChangeType := aStructureChangeType;
  if Assigned(fIdleObserver) then
  begin
    fIdleObserver(cIdleStructureCallout, 0, aProvider);
  end;
  Result := S_OK;
end;

procedure TManagerTestUiaApi.ResetClientsAreListeningCalls;
begin
  fClientsAreListeningCalls := 0;
end;

function TManagerTestUiaApi.ReturnCalls: Integer;
begin
  Result := fReturnCalls;
end;

function TManagerTestUiaApi.StructureChangedCalls: Integer;
begin
  Result := fStructureChangedCalls;
end;

function TManagerTestUiaApi.ReturnRawElementProvider(aHwnd: HWND; aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple): LRESULT;
begin
  Inc(fReturnCalls);
  fLastHwnd := aHwnd;
  fLastLParam := aLParam;
  fLastWParam := aWParam;
  fReturnedProvider := aProvider;
  if (aHwnd <> 0) and (aHwnd = fActionMenuHwnd) then
  begin
    fActionMenuMapping := aProvider;
    if (fWatchPoint = rpProviderDisconnect) and (aProvider <> nil) then
    begin
      fActionMenuDisconnectTarget := aProvider;
    end;
    if Assigned(fOnActionMenuReentry) and (((fWatchPoint = rpUia) and (aProvider <> nil)) or
      ((fWatchPoint = rpMappingRelease) and (aProvider = nil))) then
    begin
      fOnActionMenuReentry;
    end;
  end;
  if (aProvider = nil) and Assigned(fCalloutObserver) then
  begin
    fCalloutObserver(cReentryCalloutMappingRelease, aHwnd, nil);
  end;
  Result := 2468;
end;

procedure TManagerTestUiaApi.SetClientsAreListening(aValue: Boolean);
begin
  fClientsAreListening := aValue;
end;

procedure TRadioNavigationTestHandler.SelectTargetRadio(aSender: TObject; var aKey: Word; aShift: TShiftState);
begin
  if (aKey = VK_DOWN) and (TargetRadio <> nil) then
  begin
    TargetRadio.Checked := True;
  end;
end;

procedure TRadioNavigationTestHandler.SelectTargetRadioGroupItem(aSender: TObject; var aKey: Word;
  aShift: TShiftState);
begin
  if (aKey = VK_DOWN) and (TargetRadioGroup <> nil) then
  begin
    TargetRadioGroup.ItemIndex := TargetItemIndex;
  end;
end;

function ScaleValue(aValue: Integer): Integer;
begin
  Result := MulDiv(aValue, Screen.PixelsPerInch, 96);
end;

procedure CreateManagerTmsGridFixture(out aForm: TForm; out aGrid: TAdvStringGrid);
begin
  aForm := TForm.Create(nil);
  aForm.SetBounds(ScaleValue(100), ScaleValue(100), ScaleValue(360), ScaleValue(220));

  aGrid := TAdvStringGrid.Create(aForm);
  aGrid.Name := 'ManagerAdvGrid';
  aGrid.Parent := aForm;
  aGrid.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(220), ScaleValue(90));
  aGrid.ColCount := 3;
  aGrid.RowCount := 3;
  aGrid.FixedCols := 1;
  aGrid.FixedRows := 1;
  aGrid.DefaultColWidth := ScaleValue(55);
  aGrid.DefaultRowHeight := ScaleValue(22);
  aGrid.Cells[1, 0] := 'Name';
  aGrid.Cells[1, 1] := '<b>Alice</b>';
  aForm.HandleNeeded;
  aGrid.HandleNeeded;
end;

function SimpleProvider(const aFragment: IRawElementProviderFragment): IRawElementProviderSimple;
begin
  Result := nil;
  Assert.IsTrue(Supports(aFragment, IRawElementProviderSimple, Result));
end;

function TAdditionalPanelAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  Result := TAccessibilityControlInfo.Include(aControl, 'Additional panel', aFallback.HelpText);
end;

function TFocusOwnedTabAdapter.CreateProvider(aControl: TControl; aRuntimeId: Integer;
  const aName, aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TTestVclControlProvider.Create(aControl, aRuntimeId, UIA_TabControlTypeId, aName, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

constructor TFocusTransitionProbe.Create(aTarget: TWinControl);
begin
  inherited Create;
  fTarget := aTarget;
end;

procedure TFocusTransitionProbe.CloseModal(aSender: TObject);
begin
  Inc(fModalResultCount);
  PostMessage((aSender as TForm).Handle, WM_CLOSE, 0, 0);
end;

procedure TFailingFocusGrid.SetFocus;
begin
  raise EInvalidOperation.Create('Hosted grid test focus failure');
end;

procedure TFocusTransitionProbe.RedirectFocus(aSender: TObject);
begin
  Inc(fRedirects);
  if fRedirects = 1 then
  begin
    fTarget.SetFocus;
  end;
end;

procedure RegisterAdditionalPanelAdapter(const aRegistry: IAccessibilityAdapterRegistry);
begin
  aRegistry.RegisterAdapter(TPanel, TAdditionalPanelAdapter.Create);
end;

function TmsRegistry: IAccessibilityAdapterRegistry;
begin
  Result := TAccessibilityAdapterRegistry.Compose([
    TAccessibilityVclAdapters.RegisterDefaultAdapters,
    TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters
  ]);
end;

function FragmentFromSimple(const aProvider: IRawElementProviderSimple): IRawElementProviderFragment;
begin
  Result := nil;
  Assert.IsTrue(Supports(aProvider, IRawElementProviderFragment, Result));
end;

function NavigateFragment(const aFragment: IRawElementProviderFragment; aDirection: NavigateDirection):
  IRawElementProviderFragment;
var
  lResult: HResult;
begin
  Result := nil;
  lResult := aFragment.Navigate(aDirection, Result);
  Assert.IsTrue(lResult = S_OK, 'Fragment navigation failed.');
end;

function FirstChildFragment(const aFragment: IRawElementProviderFragment): IRawElementProviderFragment;
begin
  Result := NavigateFragment(aFragment, NavigateDirection_FirstChild);
  Assert.IsNotNull(Result);
end;

function ProviderIntProperty(const aFragment: IRawElementProviderFragment; aPropertyId: PROPERTYID): Integer;
var
  lValue: OleVariant;
begin
  Assert.AreEqual(S_OK, SimpleProvider(aFragment).GetPropertyValue(aPropertyId, lValue));
  Result := Integer(lValue);
end;

function ProviderNativeWindowHandle(const aFragment: IRawElementProviderFragment): HWND;
var
  lNativeWindow: IAccessibilityProviderNativeWindow;
begin
  Assert.IsTrue(Supports(aFragment, IAccessibilityProviderNativeWindow, lNativeWindow));
  Result := lNativeWindow.NativeWindowHandle;
end;

function ProviderStringProperty(const aFragment: IRawElementProviderFragment; aPropertyId: PROPERTYID): string;
var
  lValue: OleVariant;
begin
  Assert.AreEqual(S_OK, SimpleProvider(aFragment).GetPropertyValue(aPropertyId, lValue));
  Result := string(lValue);
end;

function ElementProviderProperty(const aProvider: IRawElementProviderSimple;
  aPropertyId: PROPERTYID): IRawElementProviderSimple;
var
  lUnknown: IUnknown;
  lValue: OleVariant;
begin
  Result := nil;
  Assert.AreEqual(S_OK, aProvider.GetPropertyValue(aPropertyId, lValue));
  if VarType(lValue) <> varUnknown then
  begin
    Exit;
  end;

  lUnknown := IUnknown(lValue);
  Supports(lUnknown, IRawElementProviderSimple, Result);
end;

function ProviderPattern(const aFragment: IRawElementProviderFragment; aPatternId: PATTERNID): IUnknown;
begin
  Assert.AreEqual(S_OK, SimpleProvider(aFragment).GetPatternProvider(aPatternId, Result));
end;

function AccessibleFromLResult(aResult: LRESULT; aWParam: WPARAM): IAccessible;
begin
  Result := nil;
  Assert.IsTrue(aResult <> 0, 'MSAA WM_GETOBJECT did not return an object result.');
  Assert.AreEqual<HRESULT>(S_OK,
    ObjectFromLresult(aResult, IID_IAccessible, aWParam, Result));
  Assert.IsNotNull(Result);
end;

procedure AssertMsaaSnapshotMatches(const aExpected: TMsaaControlSnapshot;
  const aActual: TMsaaControlSnapshot; const aContext: string);
begin
  Assert.AreEqual<HRESULT>(aExpected.fDefaultActionResult, aActual.fDefaultActionResult,
    aContext + ' default-action result');
  Assert.AreEqual(aExpected.fDefaultAction, aActual.fDefaultAction, aContext + ' default action');
  Assert.AreEqual<HWND>(aExpected.fHwnd, aActual.fHwnd, aContext + ' HWND');
  Assert.AreEqual<HRESULT>(aExpected.fNameResult, aActual.fNameResult, aContext + ' name result');
  Assert.AreEqual(aExpected.fName, aActual.fName, aContext + ' name');
  Assert.AreEqual<HRESULT>(aExpected.fRoleResult, aActual.fRoleResult, aContext + ' role result');
  Assert.AreEqual(aExpected.fRole, aActual.fRole, aContext + ' role');
  Assert.AreEqual<HRESULT>(aExpected.fStateResult, aActual.fStateResult, aContext + ' state result');
  Assert.AreEqual(aExpected.fState, aActual.fState, aContext + ' state');
  Assert.AreEqual<HRESULT>(aExpected.fValueResult, aActual.fValueResult, aContext + ' value result');
  Assert.AreEqual(aExpected.fValue, aActual.fValue, aContext + ' value');
  Assert.AreEqual<HRESULT>(aExpected.fWindowResult, aActual.fWindowResult, aContext + ' window result');
end;

function CaptureNativeMsaaSnapshot(aControl: TWinControl): TMsaaControlSnapshot;
var
  lAccessible: IAccessible;
  lChild: OleVariant;
  lDefaultAction: WideString;
  lHwnd: THandle;
  lName: WideString;
  lRole: OleVariant;
  lState: OleVariant;
  lValue: WideString;
begin
  Result := Default(TMsaaControlSnapshot);
  Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(aControl.Handle, OBJID_CLIENT,
    IID_IAccessible, lAccessible));
  Assert.IsNotNull(lAccessible);
  lChild := CHILDID_SELF;
  Result.fDefaultActionResult := lAccessible.Get_accDefaultAction(lChild, lDefaultAction);
  Result.fDefaultAction := lDefaultAction;
  Result.fNameResult := lAccessible.Get_accName(lChild, lName);
  Result.fName := lName;
  Result.fRoleResult := lAccessible.Get_accRole(lChild, lRole);
  Result.fRole := VarToStr(lRole);
  Result.fStateResult := lAccessible.Get_accState(lChild, lState);
  Result.fState := VarToStr(lState);
  Result.fValueResult := lAccessible.Get_accValue(lChild, lValue);
  Result.fValue := lValue;
  Result.fWindowResult := WindowFromAccessibleObject(lAccessible, lHwnd);
  Result.fHwnd := lHwnd;
end;

function SameAccessibleIdentity(const aFirst: IAccessible; const aSecond: IAccessible): Boolean;
var
  lFirstIdentity: IUnknown;
  lSecondIdentity: IUnknown;
begin
  lFirstIdentity := aFirst as IUnknown;
  lSecondIdentity := aSecond as IUnknown;
  Result := Pointer(lFirstIdentity) = Pointer(lSecondIdentity);
end;

procedure AssertMsaaGetObjectRepresentations(aHwnd: HWND);
const
  cZeroExtended = LPARAM(OBJID_CLIENT);
  cSignExtended = LPARAM(Longint(OBJID_CLIENT));
var
  lResult: Winapi.Windows.LRESULT;
  lSignExtended: IAccessible;
  lZeroExtended: IAccessible;
begin
  lResult := SendMessage(aHwnd, WM_GETOBJECT, 0, cZeroExtended);
  Assert.IsTrue(lResult <> 0, 'Zero-extended OBJID_CLIENT must return an MSAA result.');
  lZeroExtended := AccessibleFromLResult(lResult, 0);

  lResult := SendMessage(aHwnd, WM_GETOBJECT, 0, cSignExtended);
  Assert.IsTrue(lResult <> 0, 'Sign-extended OBJID_CLIENT must return an MSAA result.');
  lSignExtended := AccessibleFromLResult(lResult, 0);
  // The results are separate marshal tokens for the same COM object.
  Assert.IsTrue(SameAccessibleIdentity(lZeroExtended, lSignExtended),
    'Both OBJID_CLIENT representations must return the same provider.');
end;

procedure AssertUiaGetObjectRepresentations(aHwnd: HWND; const aApi: IManagerTestUiaApi);
const
  cSignExtended = LPARAM(UiaRootObjectId);
  cZeroExtended = LPARAM(DWORD(UiaRootObjectId));
var
  lFirst: IRawElementProviderSimple;
begin
  Assert.AreEqual<LRESULT>(2468, SendMessage(aHwnd, WM_GETOBJECT, 0, cSignExtended),
    'Sign-extended UiaRootObjectId must return the framework UIA result.');
  Assert.AreEqual<HWND>(aHwnd, aApi.LastHwnd);
  Assert.AreEqual<LPARAM>(cSignExtended, aApi.LastLParam);
  lFirst := aApi.ReturnedProvider;
  Assert.IsTrue(lFirst <> nil);

  Assert.AreEqual<LRESULT>(2468, SendMessage(aHwnd, WM_GETOBJECT, 0, cZeroExtended),
    'Zero-extended UiaRootObjectId must return the framework UIA result.');
  Assert.AreEqual<HWND>(aHwnd, aApi.LastHwnd);
  Assert.AreEqual<LPARAM>(cZeroExtended, aApi.LastLParam);
  Assert.IsTrue(lFirst = aApi.ReturnedProvider, 'Both UiaRootObjectId representations must return the same provider.');
end;

function RepeatedMsaaAccessibleFromControl(aControl: TWinControl): IAccessible;
const
  cObjIdClient = LPARAM(OBJID_CLIENT);
var
  lFirst: IAccessible;
  lResult: Winapi.Windows.LRESULT;
begin
  lResult := SendMessage(aControl.Handle, WM_GETOBJECT, 0, cObjIdClient);
  lFirst := AccessibleFromLResult(lResult, 0);
  lResult := SendMessage(aControl.Handle, WM_GETOBJECT, 0, cObjIdClient);
  Result := AccessibleFromLResult(lResult, 0);
  Assert.IsTrue(SameAccessibleIdentity(lFirst, Result),
    'Repeated OBJID_CLIENT requests should reuse one MSAA wrapper per provider hook.');
end;

procedure CreateManagerMsaaPageControlFixture(out aForm: TForm; out aPageControl: TPageControl;
  out aTab: TTabSheet);
begin
  aForm := TForm.Create(nil);
  try
    aForm.SetBounds(100, 100, 420, 260);
    aPageControl := TPageControl.Create(aForm);
    aPageControl.Parent := aForm;
    aPageControl.SetBounds(12, 12, 360, 200);
    aTab := TTabSheet.Create(aForm);
    aTab.Caption := 'Orders';
    aTab.PageControl := aPageControl;
    aPageControl.HandleNeeded;
  except
    aForm.Free;
    raise;
  end;
end;

procedure AssertMsaaAccessibleDisconnected(const aAccessible: IAccessible);
var
  lName: WideString;
begin
  Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, aAccessible.Get_accName(CHILDID_SELF, lName));
  Assert.AreEqual('', string(lName));
end;

function AccessibleObjectFromPointAt(const aPoint: TPoint; out aChild: VARIANT): IAccessible;
begin
  Result := nil;
  aChild := Unassigned;
  Assert.AreEqual(S_OK, AccessibleObjectFromPoint(aPoint, Result, aChild));
  Assert.IsNotNull(Result);
end;

function WaitForAccessibleObjectFromPointAt(const aPoint: TPoint; const aExpectedName: string;
  aExpectedRole: Integer; out aChild: VARIANT): IAccessible;
const
  cTimeoutMs = 1000;
var
  lAccessible: IAccessible;
  lChild: VARIANT;
  lDeadline: UInt64;
  lHwnd: HWND;
  lName: WideString;
  lNameResult: HRESULT;
  lRole: OleVariant;
  lRoleResult: HRESULT;
begin
  Result := nil;
  aChild := Unassigned;
  lDeadline := GetTickCount64 + cTimeoutMs;
  repeat
    lAccessible := nil;
    lChild := Unassigned;
    lName := '';
    lNameResult := E_FAIL;
    lRole := Unassigned;
    lRoleResult := E_FAIL;
    if AccessibleObjectFromPoint(aPoint, lAccessible, lChild) = S_OK then
    begin
      if lAccessible <> nil then
      begin
        lNameResult := lAccessible.Get_accName(lChild, lName);
        lRoleResult := lAccessible.Get_accRole(lChild, lRole);
        if (lNameResult = S_OK) and SameText(string(lName), aExpectedName) and
          (lRoleResult = S_OK) and (Integer(lRole) = aExpectedRole) then
        begin
          aChild := lChild;
          Exit(lAccessible);
        end;
      end;
    end;

    Application.ProcessMessages;
  until GetTickCount64 >= lDeadline;

  lHwnd := WindowFromPoint(aPoint);
  Assert.Fail(Format(
    'Accessible object was not ready after %d ms: hwnd=%d nameResult=%d name="%s" roleResult=%d role=%s.',
    [cTimeoutMs, NativeUInt(lHwnd), lNameResult, string(lName), lRoleResult, VarToStr(lRole)]));
end;

function AccessibleHitTestAt(const aAccessible: IAccessible; const aPoint: TPoint): IAccessible;
var
  lHit: OleVariant;
  lHitDispatch: IDispatch;
begin
  lHit := Unassigned;
  Assert.AreEqual(S_OK, aAccessible.accHitTest(aPoint.X, aPoint.Y, lHit));
  Assert.AreEqual(varDispatch, VarType(lHit));

  lHitDispatch := IDispatch(TVarData(lHit).VDispatch);
  Result := nil;
  Assert.IsTrue(Supports(lHitDispatch, IAccessible, Result));
end;

function AccessibleName(const aAccessible: IAccessible): string;
var
  lName: WideString;
begin
  lName := '';
  Assert.AreEqual(S_OK, aAccessible.Get_accName(CHILDID_SELF, lName));
  Result := string(lName);
end;

function AccessibleRole(const aAccessible: IAccessible): Integer;
var
  lRole: OleVariant;
begin
  lRole := Unassigned;
  Assert.AreEqual(S_OK, aAccessible.Get_accRole(CHILDID_SELF, lRole));
  Result := Integer(lRole);
end;

function AccessibleState(const aAccessible: IAccessible): Integer;
var
  lState: OleVariant;
begin
  lState := Unassigned;
  Assert.AreEqual(S_OK, aAccessible.Get_accState(CHILDID_SELF, lState));
  Result := Integer(lState);
end;

function ManagerMsaaPageControlTab(const aAccessible: IAccessible; aPageControl: TPageControl;
  aTab: TTabSheet): IAccessible;
var
  lPoint: TPoint;
  lState: Integer;
  lTabRect: TRect;
begin
  lTabRect := aPageControl.TabRect(aTab.TabIndex);
  lPoint := aPageControl.ClientToScreen(lTabRect.CenterPoint);
  Result := AccessibleHitTestAt(aAccessible, lPoint);
  Assert.AreEqual('Orders', AccessibleName(Result));
  Assert.AreEqual(ROLE_SYSTEM_PAGETAB, AccessibleRole(Result));
  lState := AccessibleState(Result);
  Assert.IsTrue((lState and STATE_SYSTEM_SELECTABLE) <> 0);
  Assert.IsTrue((lState and STATE_SYSTEM_SELECTED) <> 0);
end;

function ControlScreenCenter(aControl: TControl): TPoint;
begin
  Result := aControl.ClientToScreen(Point(aControl.Width div 2, aControl.Height div 2));
end;

function MouseCoordinateWord(aValue: Integer): Word;
begin
  Result := Word(aValue and $FFFF);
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

procedure PopulateManagerListBox(aListBox: TSelectionReadProbeListBox; aSelectedCount: Integer);
const
  cItemCount = 600;
var
  i: Integer;
begin
  for i := 0 to Pred(cItemCount) do
  begin
    aListBox.Items.Add(Format('Client %.4d', [i]));
  end;
  for i := 0 to Pred(aSelectedCount) do
  begin
    aListBox.Selected[i] := True;
  end;
end;

procedure PrimeManagerListBoxSelection(const aListBoxFragment: IRawElementProviderFragment);
var
  lPattern: IUnknown;
  lSafeArray: PSafeArray;
  lSelection: ISelectionProvider;
begin
  lPattern := ProviderPattern(aListBoxFragment, UIA_SelectionPatternId);
  Assert.IsTrue(Supports(lPattern, ISelectionProvider, lSelection));
  lSafeArray := nil;
  Assert.AreEqual(S_OK, lSelection.GetSelection(lSafeArray));
  Assert.IsNotNull(lSafeArray);
  SafeArrayDestroy(lSafeArray);
end;

function CreateManagerListBoxFixture(aSelectedCount: Integer): TManagerListBoxFixture;
var
  lMessage: TMessage;
  lRoot: IRawElementProviderFragment;
begin
  Result := Default(TManagerListBoxFixture);
  ResetManager;
  Result.fApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(Result.fApi);
  Result.fForm := TForm.Create(nil);
  try
    Result.fListBox := TSelectionReadProbeListBox.Create(Result.fForm);
    Result.fListBox.Parent := Result.fForm;
    Result.fListBox.MultiSelect := True;
    Result.fListBox.SetBounds(16, 16, 280, 140);
    Result.fForm.HandleNeeded;
    Result.fListBox.HandleNeeded;
    PopulateManagerListBox(Result.fListBox, aSelectedCount);
    Result.fListBox.ItemIndex := 0;

    TAccessibilityManager.Install(Result.fForm);
    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 7;
    lMessage.LParam := UiaRootObjectId;
    Result.fForm.WindowProc(lMessage);
    Assert.IsNotNull(Result.fApi.ReturnedProvider);
    lRoot := FragmentFromSimple(Result.fApi.ReturnedProvider);
    Result.fListBoxFragment := FirstChildFragment(lRoot);
    PrimeManagerListBoxSelection(Result.fListBoxFragment);
    Result.fCurrent := FirstChildFragment(Result.fListBoxFragment);
  except
    Result.fForm.Free;
    Result.fForm := nil;
    ResetManager;
    raise;
  end;
end;

procedure NavigateManagerListBox(var aFixture: TManagerListBoxFixture; aCount: Integer;
  const aContext: string);
var
  i: Integer;
  lNext: IRawElementProviderFragment;
begin
  for i := 1 to aCount do
  begin
    lNext := NavigateFragment(aFixture.fCurrent, NavigateDirection_NextSibling);
    Assert.IsNotNull(lNext, Format('%s traversal failed at step %d.', [aContext, i]));
    aFixture.fCurrent := lNext;
  end;
end;

procedure AssertManagerListBoxReconcilesOnce(var aFixture: TManagerListBoxFixture;
  const aContext: string);
begin
  aFixture.fListBox.ResetBulkSelectionMessageCount;
  NavigateManagerListBox(aFixture, 1, aContext + ' reconciliation');
  Assert.IsTrue((aFixture.fListBox.BulkSelectionMessageCount > 0) and
    (aFixture.fListBox.BulkSelectionMessageCount <= 2),
    Format('%s must trigger exactly one bulk refresh.', [aContext]));

  aFixture.fListBox.ResetBulkSelectionMessageCount;
  NavigateManagerListBox(aFixture, 10, aContext + ' stable follow-up');
  Assert.AreEqual(0, aFixture.fListBox.BulkSelectionMessageCount,
    Format('%s must leave stable traversal clean.', [aContext]));
end;

procedure AssertManagerGridCellName(const aApi: IManagerTestUiaApi; aForm: TCustomForm;
  const aExpectedName: string);
var
  lCellProvider: IRawElementProviderSimple;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lMessage: TMessage;
  lPattern: IUnknown;
  lRootFragment: IRawElementProviderFragment;
begin
  aForm.HandleNeeded;

  lMessage := Default(TMessage);
  lMessage.Msg := WM_GETOBJECT;
  lMessage.LParam := UiaRootObjectId;
  aForm.WindowProc(lMessage);

  Assert.AreEqual<LRESULT>(2468, lMessage.Result);
  Assert.IsNotNull(aApi.ReturnedProvider);

  lRootFragment := FragmentFromSimple(aApi.ReturnedProvider);
  lGridFragment := FirstChildFragment(lRootFragment);
  Assert.AreEqual(UIA_DataGridControlTypeId, ProviderIntProperty(lGridFragment, UIA_ControlTypePropertyId));
  lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
  Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
  Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCellProvider));
  Assert.AreEqual(aExpectedName, ProviderStringProperty(FragmentFromSimple(lCellProvider), UIA_NamePropertyId));
end;

procedure AssertManagerGridCurrentCell(const aGridFragment: IRawElementProviderFragment;
  const aPoint: TPoint; const aExpectedName: string);
var
  lFocus: IRawElementProviderFragment;
  lGridRoot: IRawElementProviderFragmentRoot;
  lHit: IRawElementProviderFragment;
  lPattern: IUnknown;
  lSelectedProvider: IRawElementProviderSimple;
  lSelectedUnknown: IUnknown;
  lSelection: PSafeArray;
  lSelectionIndex: LongInt;
  lSelectionProvider: ISelectionProvider;
begin
  Assert.IsTrue(Supports(aGridFragment, IRawElementProviderFragmentRoot, lGridRoot));
  Assert.AreEqual(S_OK, lGridRoot.GetFocus(lFocus));
  Assert.IsNotNull(lFocus, 'Expected a focused grid item. Thread focus HWND is ' + UIntToStr(GetFocus));
  Assert.AreEqual(aExpectedName, ProviderStringProperty(lFocus, UIA_NamePropertyId));
  Assert.AreEqual(S_OK, lGridRoot.ElementProviderFromPoint(aPoint.X, aPoint.Y, lHit));
  Assert.AreEqual(aExpectedName, ProviderStringProperty(lHit, UIA_NamePropertyId));

  lPattern := ProviderPattern(aGridFragment, UIA_SelectionPatternId);
  Assert.IsTrue(Supports(lPattern, ISelectionProvider, lSelectionProvider));
  Assert.AreEqual(S_OK, lSelectionProvider.GetSelection(lSelection));
  try
    Assert.IsNotNull(lSelection);
    lSelectionIndex := 0;
    Assert.AreEqual(S_OK, SafeArrayGetElement(lSelection, lSelectionIndex, lSelectedUnknown));
    Assert.IsTrue(Supports(lSelectedUnknown, IRawElementProviderSimple, lSelectedProvider));
    Assert.AreEqual(aExpectedName,
      ProviderStringProperty(FragmentFromSimple(lSelectedProvider), UIA_NamePropertyId));
  finally
    if lSelection <> nil then
    begin
      SafeArrayDestroy(lSelection);
    end;
  end;
end;

function CountManagerGridChildren(const aGridFragment: IRawElementProviderFragment;
  const aName: string; out aNamedCount: Integer): Integer;
var
  lChild: IRawElementProviderFragment;
begin
  Result := 0;
  aNamedCount := 0;
  lChild := NavigateFragment(aGridFragment, NavigateDirection_FirstChild);
  while lChild <> nil do
  begin
    Inc(Result);
    if ProviderStringProperty(lChild, UIA_NamePropertyId) = aName then
    begin
      Inc(aNamedCount);
    end;
    lChild := NavigateFragment(lChild, NavigateDirection_NextSibling);
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallDiscoversFutureFormsAndChainsActiveFormChange;
var
  lCallsBefore: Integer;
  lForm: TForm;
  lOriginalActiveFormChange: TNotifyEvent;
  lProbe: TActiveFormChangeProbe;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lProbe := TActiveFormChangeProbe.Create;
  try
    lRecorder := TFormInstallRecorder.Create;
    TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
    Screen.OnActiveFormChange := lProbe.HandleActiveFormChange;

    TAccessibilityManager.Install(Application);
    lForm := TForm.Create(nil);
    try
      Assert.AreEqual(0, lRecorder.CountFor(lForm));

      lForm.Show;
      Application.ProcessMessages;
      lCallsBefore := lProbe.Calls;
      Screen.OnActiveFormChange(Screen);

      Assert.AreEqual(Succ(lCallsBefore), lProbe.Calls);
      Assert.AreEqual(1, lRecorder.CountFor(lForm));
    finally
      HideTestForm(lForm);
      lForm.Free;
    end;
  finally
    ResetManager;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationActiveFormChangeTouchesOnlyActiveFutureFormAtScale;
const
  cInactiveFormCount = 100;
var
  lActiveForm: TForm;
  lFirstActivationTicks: Int64;
  lForms: TObjectList<TForm>;
  lInactiveForms: TArray<TForm>;
  lOriginalActiveFormChange: TNotifyEvent;
  lProbe: TActiveFormChangeProbe;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lActiveForm := nil;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lProbe := TActiveFormChangeProbe.Create;
  lForms := TObjectList<TForm>.Create(True);
  try
    lRecorder := TFormInstallRecorder.Create;
    TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
    Screen.OnActiveFormChange := lProbe.HandleActiveFormChange;
    TAccessibilityManager.Install(Application);

    CreateT112FutureForms(lForms, cInactiveFormCount, lInactiveForms, lActiveForm);
    lFirstActivationTicks := ActivateT112Form(lActiveForm);
    Assert.AreSame(lActiveForm, Screen.ActiveCustomForm, 'The scaling fixture did not activate its target form.');

    MeasureT112ActiveFormChanges(cInactiveFormCount, lFirstActivationTicks);

    Assert.AreEqual(0, CountT112InstalledForms(lRecorder, lInactiveForms),
      'An active-form event installed inactive future forms.');
    Assert.AreEqual(1, lRecorder.CountFor(lActiveForm), 'The active future form was not installed exactly once.');
  finally
    ResetManager;
    HideTestForm(lActiveForm);
    lForms.Free;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallWithCustomRegistryDiscoversFutureTmsForms;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lOriginalActiveFormChange: TNotifyEvent;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  try
    TAccessibilityManager.Install(Application, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    CreateManagerTmsGridFixture(lForm, lGrid);
    try
      Assert.IsNotNull(lGrid);
      Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);

      lForm.Show;
      Application.ProcessMessages;
      Screen.OnActiveFormChange(Screen);

      Assert.IsTrue(TAccessibilityManagerInternals.InstalledFormCount >= 1);
      AssertManagerGridCellName(lApi, lForm, 'Alice');
    finally
      HideTestForm(lForm);
      lForm.Free;
    end;
  finally
    ResetManager;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallWithCustomRegistryScansCurrentTmsForms;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lOriginalActiveFormChange: TNotifyEvent;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  CreateManagerTmsGridFixture(lForm, lGrid);
  try
    Assert.IsNotNull(lGrid);

    TAccessibilityManager.Install(Application, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);

    Assert.IsTrue(TAccessibilityManagerInternals.InstalledFormCount >= 1);
    AssertManagerGridCellName(lApi, lForm, 'Alice');
  finally
    lForm.Free;
    ResetManager;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallComposesDefaultsAndAdditionalAdapterRegistrars;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridProvider: IRawElementProviderSimple;
  lLabel: TLabel;
  lLabelProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lPanel: TPanel;
  lPanelProvider: IRawElementProviderSimple;
  lRootProvider: IRawElementProviderSimple;
begin
  ResetManager;
  CreateManagerTmsGridFixture(lForm, lGrid);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Default label';
    lLabel.Parent := lForm;

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;

    TAccessibilityManager.Install(Application, [
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters,
      RegisterAdditionalPanelAdapter
    ]);

    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lLabelProvider));
    Assert.AreEqual('Default label', ProviderStringProperty(FragmentFromSimple(lLabelProvider), UIA_NamePropertyId));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lPanel, lPanelProvider));
    Assert.AreEqual('Additional panel',
      ProviderStringProperty(FragmentFromSimple(lPanelProvider), UIA_NamePropertyId));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider));
    Assert.AreEqual(UIA_DataGridControlTypeId,
      ProviderIntProperty(FragmentFromSimple(lGridProvider), UIA_ControlTypePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallWithSameAdapterRegistrarsIsIdempotent;
var
  lForm: TForm;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
  lForm := TForm.Create(nil);
  try
    TAccessibilityManager.Install(Application, [
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters,
      RegisterAdditionalPanelAdapter
    ]);
    TAccessibilityManager.Install(Application, [
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters,
      RegisterAdditionalPanelAdapter
    ]);
    Assert.AreEqual(1, lRecorder.CountFor(lForm));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.DemoEnableToggleInstallsUninstallsAndSyncsCurrentAndFutureForms;
var
  lFirstForm: TAccessibilityDemoMainForm;
  lFutureForm: TAccessibilityDemoMainForm;
  lOriginalActiveFormChange: TNotifyEvent;
  lRaised: Boolean;
  lSecondForm: TAccessibilityDemoMainForm;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lFirstForm := nil;
  lFutureForm := nil;
  lSecondForm := nil;
  try
    if DemoAccessibilityFrameworkEnabled then
    begin
      SetDemoAccessibilityFrameworkEnabled(False);
    end;

    lFirstForm := TAccessibilityDemoMainForm.Create(Application);
    lSecondForm := TAccessibilityDemoMainForm.Create(Application);

    Assert.IsFalse(DemoAccessibilityFrameworkEnabled);
    Assert.IsFalse(lFirstForm.chkAccessibilityEnabled.Checked);
    Assert.IsFalse(lSecondForm.chkAccessibilityEnabled.Checked);

    SetDemoAccessibilityFrameworkEnabled(True);

    Assert.IsTrue(DemoAccessibilityFrameworkEnabled);
    Assert.IsTrue(lFirstForm.chkAccessibilityEnabled.Checked);
    Assert.IsTrue(lSecondForm.chkAccessibilityEnabled.Checked);
    Assert.IsTrue(TAccessibilityManagerInternals.InstalledFormCount >= 2,
      'App-wide demo enable must install current demo forms.');

    lRaised := False;
    try
      TAccessibilityManager.Install(Application);
    except
      on EInvalidOperation do
      begin
        lRaised := True;
      end;
    end;
    Assert.IsTrue(lRaised, 'Demo enable must install the TMS app-wide registry, not the default registry.');

    lFirstForm.chkAccessibilityEnabled.Checked := False;
    lFirstForm.chkAccessibilityEnabledClick(lFirstForm.chkAccessibilityEnabled);

    Assert.IsFalse(DemoAccessibilityFrameworkEnabled);
    Assert.IsFalse(lFirstForm.chkAccessibilityEnabled.Checked);
    Assert.IsFalse(lSecondForm.chkAccessibilityEnabled.Checked);
    Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);

    lSecondForm.chkAccessibilityEnabled.Checked := True;
    lSecondForm.chkAccessibilityEnabledClick(lSecondForm.chkAccessibilityEnabled);

    Assert.IsTrue(DemoAccessibilityFrameworkEnabled);
    Assert.IsTrue(lFirstForm.chkAccessibilityEnabled.Checked);
    Assert.IsTrue(lSecondForm.chkAccessibilityEnabled.Checked);

    lFutureForm := TAccessibilityDemoMainForm.Create(Application);
    Assert.IsTrue(lFutureForm.chkAccessibilityEnabled.Checked);

    lFutureForm.Show;
    Application.ProcessMessages;
    Screen.OnActiveFormChange(Screen);

    Assert.IsTrue(TAccessibilityManagerInternals.InstalledFormCount >= 3,
      'App-wide demo enable must discover future demo forms.');
  finally
    if DemoAccessibilityFrameworkEnabled then
    begin
      SetDemoAccessibilityFrameworkEnabled(False);
    end;
    HideTestForm(lFutureForm);
    lFutureForm.Free;
    lSecondForm.Free;
    lFirstForm.Free;
    ResetManager;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationCustomRegistryRejectsDefaultFormInstall;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lOriginalActiveFormChange: TNotifyEvent;
  lRaised: Boolean;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  try
    TAccessibilityManager.Install(Application, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    CreateManagerTmsGridFixture(lForm, lGrid);
    try
      Assert.IsNotNull(lGrid);

      lRaised := False;
      try
        TAccessibilityManager.Install(lForm);
      except
        on EInvalidOperation do
        begin
          lRaised := True;
        end;
      end;

      Assert.IsTrue(lRaised, 'One-arg form install must not mix with active app-wide custom registry.');
      Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);
    finally
      HideTestForm(lForm);
      lForm.Free;
    end;
  finally
    ResetManager;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationRegistrySwitchRequiresUninstall;
var
  lFirstRegistry: IAccessibilityAdapterRegistry;
  lOriginalActiveFormChange: TNotifyEvent;
  lRaised: Boolean;
  lSecondRegistry: IAccessibilityAdapterRegistry;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lFirstRegistry := TmsRegistry;
  lSecondRegistry := TmsRegistry;
  try
    TAccessibilityManager.Install(Application, lFirstRegistry);
    TAccessibilityManager.Install(Application, lFirstRegistry);

    lRaised := False;
    try
      TAccessibilityManager.Install(Application, lSecondRegistry);
    except
      on EInvalidOperation do
      begin
        lRaised := True;
      end;
    end;

    Assert.IsTrue(lRaised, 'Changing the app-wide registry while installed must require Uninstall first.');

    TAccessibilityManager.Uninstall;
    TAccessibilityManager.Install(Application, lSecondRegistry);
  finally
    ResetManager;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationCustomRegistryRejectsInstalledDefaultFormWithoutPartialHook;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lOriginalActiveFormChange: TNotifyEvent;
  lProbe: TActiveFormChangeProbe;
  lRaised: Boolean;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lProbe := TActiveFormChangeProbe.Create;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  CreateManagerTmsGridFixture(lForm, lGrid);
  try
    Assert.IsNotNull(lGrid);
    Screen.OnActiveFormChange := lProbe.HandleActiveFormChange;
    TAccessibilityManager.Install(lForm);

    lRaised := False;
    try
      TAccessibilityManager.Install(Application, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    except
      on EInvalidOperation do
      begin
        lRaised := True;
      end;
    end;

    Assert.IsTrue(lRaised, 'Changing registry for an already installed form must fail.');

    Screen.OnActiveFormChange(Screen);
    Assert.AreEqual(1, lProbe.Calls);
    AssertManagerGridCellName(lApi, lForm, '<b>Alice</b>');
  finally
    lForm.Free;
    ResetManager;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.DefaultFormInstallLeavesTmsGridOnDefaultRegistry;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TAdvStringGrid;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  CreateManagerTmsGridFixture(lForm, lGrid);
  try
    Assert.IsNotNull(lGrid);

    TAccessibilityManager.Install(lForm);

    AssertManagerGridCellName(lApi, lForm, '<b>Alice</b>');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallScansCurrentFormsAndIsIdempotent;
var
  lFirst: TForm;
  lRecorder: IFormInstallRecorder;
  lSecond: TForm;
begin
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
  lFirst := TForm.Create(nil);
  try
    lSecond := TForm.Create(nil);
    try
      TAccessibilityManager.Install(Application);
      TAccessibilityManager.Install(Application);

      Assert.AreEqual(1, lRecorder.CountFor(lFirst));
      Assert.AreEqual(1, lRecorder.CountFor(lSecond));
    finally
      lSecond.Free;
    end;
  finally
    lFirst.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallAnnouncesActionBarSelectionAndUnhooksCleanly;
var
  lAction: TAction;
  lApi: IManagerTestUiaApi;
  lBarItem: TActionBarItem;
  lForm: TForm;
  lManager: TActionManager;
  lMenuBar: TActionMainMenuBar;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lManager := TActionManager.Create(lForm);
    lMenuBar := TActionMainMenuBar.Create(lForm);
    lMenuBar.Parent := lForm;
    lBarItem := lManager.ActionBars.Add;
    lBarItem.ActionBar := lMenuBar;
    lAction := TAction.Create(lForm);
    lAction.ActionList := lManager;
    lAction.Caption := '&File';
    lBarItem.Items.Add.Action := lAction;
    lMenuBar.RecreateControls;
    lMenuBar.HandleNeeded;

    TAccessibilityManager.Install(Application);
    Assert.IsNotNull(lMenuBar.ActionControls[0]);
    lMenuBar.ActionControls[0].Selected := True;

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('File', lApi.LastNotificationText);
    Assert.AreEqual(Integer(lForm.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
    lApi.LastNotificationProvider))));

    TAccessibilityManager.Uninstall;
    NotifyWinEvent(EVENT_OBJECT_FOCUS, lMenuBar.Handle, OBJID_CLIENT, 1);
    Assert.AreEqual(1, lApi.NotificationCalls, 'Uninstall left the action-menu WinEvent hook active.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ChainedActionMenuHookPassivatesAndForwards;
var
  lAccessible: IAccessible;
  lChild: OleVariant;
  lFixture: TActionMenuHookFixture;
  lHookTimer: WPARAM;
  lName: WideString;
  lNotificationCalls: Integer;
  lProvider: IAccessibilityProviderNode;
  lReturnCalls: Integer;
begin
  lFixture := TActionMenuHookFixture.Create;
  try
    lFixture.ChainHostHook;
    lFixture.ReadUiaProvider(lProvider);
    Assert.IsFalse(lProvider.IsDisconnected);
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lFixture.fMenuBar.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    lChild := CHILDID_SELF;
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(lChild, lName));
    Assert.AreEqual('File', string(lName));
    lNotificationCalls := lFixture.fApi.NotificationCalls;
    Assert.IsTrue(lNotificationCalls > 0, 'Selection must reach the notification recorder while installed.');
    Assert.AreEqual(0, lFixture.fWinEvents.CallCount, 'VCL owns the MSAA focus event.');
    lHookTimer := WPARAM(lFixture.fHookLifetime.Hook);
    lReturnCalls := lFixture.fApi.ReturnCalls;

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(lProvider.IsDisconnected, 'The retained hook must disconnect its provider immediately.');
    Assert.AreEqual(lReturnCalls + 1, lFixture.fApi.ReturnCalls, 'Uninstall must clear the UIA window mapping.');
    Assert.AreEqual<LPARAM>(0, lFixture.fApi.LastLParam);
    Assert.IsTrue(lFixture.fApi.ReturnedProvider = nil);
    Assert.IsNotNull(lFixture.fHookLifetime.Hook, 'The host still holds the framework WindowProc callback.');

    lFixture.fMenuBar.Perform(cActionMenuProbeMessage, 0, 0);
    Assert.AreEqual(1, lFixture.fMenuBar.fProbeCalls, 'The host chain must forward the message exactly once.');
    Assert.AreEqual<LRESULT>(cNativeActionMenuUiaResult, lFixture.fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId));
    Assert.AreEqual<LRESULT>(cNativeActionMenuMsaaResult, lFixture.fMenuBar.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
    Assert.AreEqual(lReturnCalls + 1, lFixture.fApi.ReturnCalls);

    lFixture.fMenuBar.ActionControls[1].Selected := True;
    lFixture.DispatchSelection(1);
    // A passive hook must forward a host timer even if its ID matches the hook address.
    lFixture.fMenuBar.fTimerProbeId := lHookTimer;
    Assert.AreEqual<LRESULT>(cNativeActionMenuTimerResult, lFixture.fMenuBar.Perform(WM_TIMER, lHookTimer, 0));
    Assert.AreEqual(lNotificationCalls, lFixture.fApi.NotificationCalls);
    Assert.AreEqual(0, lFixture.fWinEvents.CallCount);
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.TopActionMenuHookRestoresPreviousWindowProc;
var
  lFixture: TActionMenuHookFixture;
  lWindowProc: TWndMethod;
begin
  lFixture := TActionMenuHookFixture.Create;
  try
    TAccessibilityManager.Uninstall;
    Assert.IsNull(lFixture.fHookLifetime.Hook);
    lWindowProc := lFixture.fMenuBar.WindowProc;
    Assert.IsTrue((TMethod(lFixture.fOriginalWindowProc).Code = TMethod(lWindowProc).Code) and
      (TMethod(lFixture.fOriginalWindowProc).Data = TMethod(lWindowProc).Data));
    Assert.AreEqual<LRESULT>(cNativeActionMenuUiaResult, lFixture.fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId));
    Assert.AreEqual<LRESULT>(cNativeActionMenuMsaaResult, lFixture.fMenuBar.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.ChainedActionMenuHookIsFreedWithControl;
var
  lFixture: TActionMenuHookFixture;
begin
  lFixture := TActionMenuHookFixture.Create;
  try
    lFixture.ChainHostHook;
    TAccessibilityManager.Uninstall;
    Assert.IsNotNull(lFixture.fHookLifetime.Hook, 'The chained hook must live until the control is freed.');
    FreeAndNil(lFixture.fMenuBar);
    Assert.IsNull(lFixture.fHookLifetime.Hook, 'Control destruction must release the passive hook.');
    TAccessibilityManager.Uninstall;
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.ReinstallAddsFreshActionMenuHookAbovePassiveChain;
var
  lFixture: TActionMenuHookFixture;
  lHookBeforeReinstall: TComponent;
  lNewHook: TActionMenuHookLifetimeProbe;
  lNotificationCalls: Integer;
  lWindowProc: TWndMethod;
begin
  lFixture := TActionMenuHookFixture.Create;
  lNewHook := TActionMenuHookLifetimeProbe.Create(nil);
  try
    lFixture.ChainHostHook;
    TAccessibilityManager.Uninstall;
    lHookBeforeReinstall := lFixture.fHookLifetime.Hook;
    Assert.IsNotNull(lHookBeforeReinstall, 'Reinstall needs a live passive hook below the host hook.');
    lNotificationCalls := lFixture.fApi.NotificationCalls;
    TAccessibilityManager.Install(Application);
    lFixture.DispatchSelection(1);
    Assert.AreEqual(lNotificationCalls + 1, lFixture.fApi.NotificationCalls);
    Assert.AreEqual('Edit', lFixture.fApi.LastNotificationText);
    lNewHook.Watch(lFixture.fMenuBar.WindowProc);
    Assert.IsTrue(lHookBeforeReinstall <> lNewHook.Hook, 'Reinstall takes a fresh action-menu hook.');

    TAccessibilityManager.Uninstall;
    Assert.IsNull(lNewHook.Hook, 'The new top hook must be freed at the second uninstall.');
    Assert.IsNotNull(lFixture.fHookLifetime.Hook, 'The old host callback must still be live.');
    lFixture.fMenuBar.Perform(cActionMenuProbeMessage, 0, 0);
    Assert.AreEqual(1, lFixture.fMenuBar.fProbeCalls);

    lFixture.fMenuBar.WindowProc := lFixture.fHostHook.Prior;
    lFixture.fMenuBar.Perform(cActionMenuProbeMessage, 0, 0);
    Assert.AreEqual(2, lFixture.fMenuBar.fProbeCalls);
    Assert.IsNull(lFixture.fHookLifetime.Hook, 'The passive hook must detach after the host restores it to the top.');
    lWindowProc := lFixture.fMenuBar.WindowProc;
    // The prior procedure may be the separately retained VCL control hook.
    Assert.IsTrue((TMethod(lFixture.fPriorActionMenuWindowProc).Code = TMethod(lWindowProc).Code) and
      (TMethod(lFixture.fPriorActionMenuWindowProc).Data = TMethod(lWindowProc).Data),
      'The passive menu hook must restore the procedure it actually replaced.');
  finally
    lNewHook.Free;
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.ActionMenuHookSurvivesReentrantUninstallDuringForwarding;
var
  lFixture: TActionMenuHookFixture;
begin
  lFixture := TActionMenuHookFixture.Create;
  try
    lFixture.fMenuBar.fUninstallDuringProbe := lFixture.fHookLifetime;
    lFixture.fMenuBar.Perform(cActionMenuProbeMessage, 0, 0);
    Assert.AreEqual(1, lFixture.fMenuBar.fProbeCalls);
    Assert.IsTrue(lFixture.fMenuBar.fHookAliveAfterReentrantUninstall,
      'The hook must survive until the original WindowProc returns.');
    Assert.IsNull(lFixture.fHookLifetime.Hook, 'The top hook must be freed when its callback unwinds.');
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.FrameworkWindowHooksSurviveFinalization(aCovered, aUninstallFirst: Boolean);
var
  lClasses: TStringList;
  lEdit: TEdit;
  lFixture: TActionMenuHookFixture;
  lList: TListBox;
  lProbe: TWindowHookShutdownProbe;
  lProbes: TObjectList<TWindowHookShutdownProbe>;
begin
  lFixture := TActionMenuHookFixture.Create(False);
  lProbes := TObjectList<TWindowHookShutdownProbe>.Create(True);
  lClasses := TStringList.Create;
  try
    lClasses.Sorted := True;
    lClasses.Duplicates := dupIgnore;
    lEdit := TEdit.Create(lFixture.fForm);
    lEdit.Parent := lFixture.fForm;
    lEdit.Hint := 'Shutdown edit hint';
    lEdit.ShowHint := True;
    lList := TListBox.Create(lFixture.fForm);
    lList.Parent := lFixture.fForm;
    lProbes.Add(TWindowHookShutdownProbe.Create(lFixture.fMenuBar));
    lProbes.Add(TWindowHookShutdownProbe.Create(lEdit));
    lProbes.Add(TWindowHookShutdownProbe.Create(lList));
    lProbes.Add(TWindowHookShutdownProbe.Create(lFixture.fForm));

    lFixture.Install;
    for lProbe in lProbes do
    begin
      lProbe.WatchChain(lClasses);
      if aCovered then
      begin
        lProbe.AddHost;
      end;
    end;
    Assert.AreEqual(
      'TAccessibilityActionMenuWindowHook,TAccessibilityControlHook,TAccessibilityControlWindowHook,' +
      'TAccessibilityFormWindowHook,TAccessibilityHintControlHook', lClasses.CommaText,
      'The exercised chains must cover every framework WindowProc class.');

    if aUninstallFirst then
    begin
      TAccessibilityManager.Uninstall;
    end;
    // Manager state destruction uninstalls before Manager, Hints and Scanner release retained hooks.
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.ReleaseRetainedWindowHooks;
    for lProbe in lProbes do
    begin
      lProbe.CheckDispatch(aCovered);
    end;
    lFixture.fMenuBar := nil;
    FreeAndNil(lFixture.fForm);
    for lProbe in lProbes do
    begin
      lProbe.CheckReleased;
    end;
  finally
    if lFixture.fForm <> nil then
    begin
      for lProbe in lProbes do
      begin
        lProbe.GuardTeardown;
      end;
    end;
    lFixture.Free;
    lClasses.Free;
    lProbes.Free;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationEventsSurviveManagerFinalization;
var
  lExitCode: DWORD;
begin
  lExitCode := RunUiaChildProbe(cBareShutdownChild, 'VCL shutdown probe');
  Assert.AreEqual<DWORD>(0, lExitCode, 'Finalization must restore both original top-level VCL handlers.');
  lExitCode := RunUiaChildProbe(cChainedShutdownChild, 'VCL shutdown probe');
  Assert.IsFalse(lExitCode = cShutdownProbeReleasedBase + cShutdownProbeReleasedScreen + cShutdownProbeReleasedIdle,
    'Both application handlers would forward to a manager released by unit finalization.');
  Assert.IsFalse(lExitCode = cShutdownProbeReleasedBase + cShutdownProbeReleasedScreen,
    'Screen.OnActiveFormChange would forward to a manager released by unit finalization.');
  Assert.IsFalse(lExitCode = cShutdownProbeReleasedBase + cShutdownProbeReleasedIdle,
    'Application.OnIdle would forward to a manager released by unit finalization.');
  Assert.AreEqual<DWORD>(0, lExitCode, 'Application handlers must stay installed and callable during VCL shutdown.');
end;

procedure TAccessibilityManagerTests.PreFrameworkHandlersSurviveManagerFinalization;
var
  lExitCode: DWORD;
begin
  lExitCode := RunUiaChildProbe(cPreFrameworkShutdownChild, 'VCL shutdown probe');
  Assert.AreEqual<DWORD>(0, lExitCode, DescribePreFrameworkShutdownResult(lExitCode));
end;

procedure TAccessibilityManagerTests.NonForwardingActiveFormHandlerSurvivesFinalization;
var
  lExitCode: DWORD;
begin
  lExitCode := RunUiaChildProbe(cActiveFormDiscoveryShutdownChild, 'VCL shutdown probe');
  Assert.AreEqual<DWORD>(0, lExitCode, DescribePreFrameworkShutdownResult(lExitCode));
end;

procedure TAccessibilityManagerTests.PassiveScannerHookSurvivesNestedDispatch;
var
  lForm: TForm;
  lLifetime: TActionMenuHookLifetimeProbe;
  lNativeCalls: Integer;
  lNestedStarted: Boolean;
  lProbe: TWindowHookShutdownProbe;
  lReleasedAfterNested: Integer;
  lScan: IAccessibilityObservedFormScan;
begin
  lForm := TForm.Create(nil);
  lProbe := nil;
  try
    lProbe := TWindowHookShutdownProbe.Create(lForm);
    lScan := TAccessibilityScanner.ObserveForm(lForm);
    Assert.IsTrue(lScan <> nil, 'The observed scan must exist before the host covers its hook.');
    lLifetime := TActionMenuHookLifetimeProbe.Create(nil);
    lProbe.fHooks.Add(lLifetime);
    lLifetime.Watch(lForm.WindowProc);
    Assert.AreEqual('TAccessibilityControlHook', lLifetime.fHookClassName);
    lProbe.AddHost;

    lScan := nil;
    Assert.IsNotNull(lLifetime.Hook, 'The host must retain a callable Scanner hook after scan teardown.');
    lForm.WindowProc := lProbe.fHost.Prior;

    lNativeCalls := lProbe.fNative.Calls;
    lNestedStarted := False;
    lReleasedAfterNested := 0;
    lProbe.fNative.fBeforeForward :=
      procedure
      begin
        if not lNestedStarted then
        begin
          lNestedStarted := True;
          lForm.Perform(cActionMenuProbeMessage, 0, 0);
          lReleasedAfterNested := lLifetime.ReleaseCount;
        end;
      end;
    try
      lForm.Perform(cActionMenuProbeMessage, 0, 0);
    finally
      lProbe.fNative.fBeforeForward := nil;
      // Use the notification observed on the stack even if the outer unwind faults.
      Assert.AreEqual(0, lReleasedAfterNested, 'The Scanner hook was released before the outer dispatch returned.');
    end;
    Assert.AreEqual(lNativeCalls + 2, lProbe.fNative.Calls, 'Both dispatches must reach the pre-install procedure.');
    lProbe.CheckReleased;
    FreeAndNil(lForm);
    lProbe.CheckReleased;
  finally
    lScan := nil;
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.ActionMenuSelectionChecksClientsOnce;
var
  lFixture: TActionMenuSequenceFixture;
begin
  lFixture := TActionMenuSequenceFixture.Create(rpListener);
  try
    lFixture.CheckSingleListenerQuery;
  finally
    lFixture.Free;
  end;
end;

procedure RunActionMenuSequence(aPoint: TActionMenuReentryPoint; aInitiallyCovered: Boolean;
  const aOperations: array of TActionMenuReentryOperation; aFailures: TStrings);
var
  lFixture: TActionMenuSequenceFixture;
  lOperation: TActionMenuReentryOperation;
  lSequence: string;
begin
  lSequence := Format('%s covered=%s', [GetEnumName(TypeInfo(TActionMenuReentryPoint), Ord(aPoint)),
    BoolToStr(aInitiallyCovered, True)]);
  for lOperation in aOperations do
  begin
    lSequence := lSequence + ' ' + GetEnumName(TypeInfo(TActionMenuReentryOperation), Ord(lOperation));
  end;
  try
    lFixture := TActionMenuSequenceFixture.Create(aPoint);
    try
      lFixture.Run(aOperations, aInitiallyCovered);
    finally
      lFixture.Free;
    end;
  except
    on E: Exception do
    begin
      aFailures.Add(lSequence + ': ' + E.ClassName + ': ' + E.Message);
    end;
  end;
end;

procedure TAccessibilityManagerTests.ActionMenuReentrySequences(aPoint: TActionMenuReentryPoint);
var
  lFirst, lSecond: TActionMenuReentryOperation;
  lInitiallyCovered: Boolean;
  lFailures: TStringList;
  lCount: Integer;
begin
  lFailures := TStringList.Create;
  try
    lCount := 0;
    for lInitiallyCovered := False to True do
    begin
      for lFirst := Low(TActionMenuReentryOperation) to High(TActionMenuReentryOperation) do
      begin
        Inc(lCount);
        RunActionMenuSequence(aPoint, lInitiallyCovered, [lFirst], lFailures);
        for lSecond := Low(TActionMenuReentryOperation) to High(TActionMenuReentryOperation) do
        begin
          Inc(lCount);
          RunActionMenuSequence(aPoint, lInitiallyCovered, [lFirst, lSecond], lFailures);
        end;
      end;
    end;
    Assert.AreEqual(60, lCount, 'Every single operation and ordered pair runs in both chain states.');
    Assert.AreEqual(0, lFailures.Count, lFailures.Text);
  finally
    lFailures.Free;
  end;
end;

var
  gReentryMemoryManager: TMemoryManagerEx;
  gReentryRecorderActive: Boolean;
  gReentryBlocks: array[0..Pred(cReentryWatchCapacity)] of Pointer;
  gReentryFrees: array[0..Pred(cReentryWatchCapacity)] of Integer;
  gReentryRetired: array[0..Pred(cReentryWatchCapacity)] of Boolean;
  gReentryBlockCount: Integer;
  gReentryAdapterObserver: TProc;

function TReentryPanelAdapter.CreateInfo(aControl: TControl; const aFallback: TAccessibilityTextInfo):
  TAccessibilityControlInfo;
begin
  if Assigned(gReentryAdapterObserver) then
  begin
    gReentryAdapterObserver;
  end;
  Result := TAccessibilityControlInfo.Include(aControl, 'Reentry panel', aFallback.HelpText);
end;

procedure RegisterReentryPanelAdapter(const aRegistry: IAccessibilityAdapterRegistry);
begin
  aRegistry.RegisterAdapter(TReentryPanel, TReentryPanelAdapter.Create);
end;

procedure RetireReusedReentryBlock(aBlock: Pointer);
var
  i: Integer;
begin
  if aBlock = nil then
  begin
    Exit;
  end;

  // A freed watched block handed out again belongs to a new object; stop counting its frees.
  for i := 0 to Pred(gReentryBlockCount) do
  begin
    if (gReentryBlocks[i] = aBlock) and (gReentryFrees[i] > 0) then
    begin
      gReentryRetired[i] := True;
    end;
  end;
end;

function RecordReentryGetMem(aSize: NativeInt): Pointer;
begin
  Result := gReentryMemoryManager.GetMem(aSize);
  RetireReusedReentryBlock(Result);
end;

function RecordReentryAllocMem(aSize: NativeInt): Pointer;
begin
  Result := gReentryMemoryManager.AllocMem(aSize);
  RetireReusedReentryBlock(Result);
end;

function RecordReentryReallocMem(aBlock: Pointer; aSize: NativeInt): Pointer;
begin
  Result := gReentryMemoryManager.ReallocMem(aBlock, aSize);
  if Result <> aBlock then
  begin
    RetireReusedReentryBlock(Result);
  end;
end;

function RecordReentryFree(aBlock: Pointer): Integer;
var
  i: Integer;
begin
  for i := 0 to Pred(gReentryBlockCount) do
  begin
    if (gReentryBlocks[i] = aBlock) and not gReentryRetired[i] then
    begin
      Inc(gReentryFrees[i]);
    end;
  end;
  Result := gReentryMemoryManager.FreeMem(aBlock);
end;

procedure StartReentryFreeRecorder;
var
  lManager: TMemoryManagerEx;
begin
  Assert.IsFalse(gReentryRecorderActive, 'The FreeMem recorder must not be nested.');
  gReentryBlockCount := 0;
  GetMemoryManager(gReentryMemoryManager);
  lManager := gReentryMemoryManager;
  lManager.GetMem := RecordReentryGetMem;
  lManager.FreeMem := RecordReentryFree;
  lManager.ReallocMem := RecordReentryReallocMem;
  if Assigned(lManager.AllocMem) then
  begin
    lManager.AllocMem := RecordReentryAllocMem;
  end;
  SetMemoryManager(lManager);
  gReentryRecorderActive := True;
end;

procedure StopReentryFreeRecorder;
begin
  if gReentryRecorderActive then
  begin
    SetMemoryManager(gReentryMemoryManager);
    gReentryRecorderActive := False;
  end;
  gReentryBlockCount := 0;
end;

function WatchReentryBlock(aBlock: Pointer): Integer;
begin
  Result := -1;
  if (aBlock = nil) or (gReentryBlockCount >= cReentryWatchCapacity) then
  begin
    Exit;
  end;

  Result := gReentryBlockCount;
  gReentryBlocks[Result] := aBlock;
  gReentryFrees[Result] := 0;
  gReentryRetired[Result] := False;
  gReentryBlockCount := Result + 1;
end;

function ReentryFreeCount(aSlot: Integer): Integer;
begin
  if (aSlot < 0) or (aSlot >= gReentryBlockCount) then
  begin
    Exit(-1);
  end;
  Result := gReentryFrees[aSlot];
end;

function ReentryActionName(aAction: TInstallReentryAction): string;
begin
  Result := GetEnumName(TypeInfo(TInstallReentryAction), Ord(aAction));
end;

constructor TInstallReentryFixture.Create(aOuter: TInstallReentryOuter; aTrigger: Integer;
  aAction: TInstallReentryAction; aDelivery: TInstallReentryDelivery; aFailures: TStrings);
begin
  inherited Create(False);
  fOuter := aOuter;
  fTrigger := aTrigger;
  fAction := aAction;
  fDelivery := aDelivery;
  fFailures := aFailures;
  fCalloutClasses := TStringList.Create;
  fCalloutDispatchable := TList<Boolean>.Create;
  fEditChain := TList<TActionMenuHookLifetimeProbe>.Create;
  fMarkerFormHooks := TList<TActionMenuHookLifetimeProbe>.Create;
  fMarkerProbes := TList<TActionMenuHookLifetimeProbe>.Create;
  fProbes := TObjectList<TWindowHookShutdownProbe>.Create(True);
  fWatched := TObjectList<TActionMenuHookLifetimeProbe>.Create(True);
  fWatchSlots := TList<Integer>.Create;
  fSecondForms := TObjectList<TForm>.Create(True);
  fSequence := Format('outer=%s k=%d action=%s delivery=%s', [
    GetEnumName(TypeInfo(TInstallReentryOuter), Ord(aOuter)), aTrigger, ReentryActionName(aAction),
    GetEnumName(TypeInfo(TInstallReentryDelivery), Ord(aDelivery))]);

  fEdit := TEdit.Create(fForm);
  fEdit.Parent := fForm;
  fEdit.Hint := 'Reentry edit hint';
  fEdit.ShowHint := True;
  fEditLifetime := TActionMenuHookLifetimeProbe.Create(nil);
  fEditLifetime.Watch(fEdit);
  // Native probes sit below every framework hook; the edit probe also delivers dispatched reentry.
  fEditProbe := TWindowHookShutdownProbe.Create(fEdit);
  fProbes.Add(fEditProbe);
  fProbes.Add(TWindowHookShutdownProbe.Create(fMenuBar));
  fProbes.Add(TWindowHookShutdownProbe.Create(fForm));
  fForm.HandleNeeded;
  fEdit.HandleNeeded;
  fNativeResults := NativeResults;
  fOriginalActiveFormChange := Screen.OnActiveFormChange;
  fOriginalIdle := Application.OnIdle;
  fExpectedInstalledCount := -1;

  Install;
  fMenuHwnd := fMenuBar.Handle;
  fFormHwnd := fForm.Handle;
  fEditHwnd := fEdit.Handle;
  Assert.AreEqual<LRESULT>(2468, fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
    'The action bar must map its UIA provider before teardown.');
  fMenuProvider := fApi.ReturnedProvider;
  Assert.IsTrue(fMenuProvider <> nil, 'The action-bar provider must be known to classify its callouts.');
  Assert.AreEqual<LRESULT>(2468, fForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
    'The form must map its UIA provider before teardown.');
  fEdit.Perform(WM_GETOBJECT, 0, UiaRootObjectId);
  Assert.AreEqual(1, TAccessibilityManagerInternals.InstalledFormCount, 'Only the fixture form may be installed.');
  // The framework idle handler is a class method, so it stays callable after an uninstall restores OnIdle.
  fFrameworkIdle := Application.OnIdle;
  Assert.IsTrue(TMethod(fFrameworkIdle).Code <> TMethod(fOriginalIdle).Code, 'The install must hook OnIdle.');

  if aOuter in [TInstallReentryOuter.ioInstallApplication, TInstallReentryOuter.ioInstallForm] then
  begin
    // The outer call is an install: start uninstalled, with a panel whose adapter calls out during the install.
    fPanel := TReentryPanel.Create(fForm);
    fPanel.Parent := fForm;
    fPanel.Caption := 'Reentry panel';
    fRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
      RegisterReentryPanelAdapter]);
    TAccessibilityManager.Uninstall;
    Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount,
      'An outer install must start uninstalled.');
  end else if aOuter = TInstallReentryOuter.ioInstallFormWithApplication then
  begin
    // The outer call installs a second form while the application is installed with the same registry. That
    // form is created after the application install and never activated, so it has no marker yet.
    fRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
      RegisterReentryPanelAdapter]);
    TAccessibilityManager.Uninstall;
    TAccessibilityManager.Install(Application, fRegistry);
    fOuterForm := TForm.Create(nil);
    fPanel := TReentryPanel.Create(fOuterForm);
    fPanel.Parent := fOuterForm;
    fPanel.Caption := 'Reentry panel';
    fOuterForm.HandleNeeded;
    Assert.AreEqual(1, TAccessibilityManagerInternals.InstalledFormCount,
      'Only the fixture form may be installed before the outer form install.');
  end;
end;

destructor TInstallReentryFixture.Destroy;
begin
  if fApi <> nil then
  begin
    fApi.SetCalloutObserver(nil);
  end;
  gReentryAdapterObserver := nil;
  try
    inherited Destroy;
  finally
    // The manager is uninstalled, so these forms carry no framework objects any more.
    FreeAndNil(fOuterForm);
    fSecondForms.Free;
    // The controls are gone, so no WindowProc still refers to the native probes.
    fProbes.Free;
    fEditChain.Free;
    fMarkerFormHooks.Free;
    fMarkerProbes.Free;
    fWatched.Free;
    fWatchSlots.Free;
    fEditLifetime.Free;
    fCalloutDispatchable.Free;
    fCalloutClasses.Free;
  end;
end;

function TInstallReentryFixture.NativeResults: TArray<LRESULT>;
begin
  Result := [fForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId), fForm.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)),
    fEdit.Perform(WM_GETOBJECT, 0, UiaRootObjectId), fEdit.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)),
    fMenuBar.Perform(WM_GETOBJECT, 0, UiaRootObjectId), fMenuBar.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT))];
end;

procedure TInstallReentryFixture.Fail(const aText: string);
begin
  fFailures.Add(fSequence + ': ' + aText);
end;

function TInstallReentryFixture.FindWatched(aComponent: TComponent): TActionMenuHookLifetimeProbe;
var
  lProbe: TActionMenuHookLifetimeProbe;
begin
  for lProbe in fWatched do
  begin
    if lProbe.Hook = aComponent then
    begin
      Exit(lProbe);
    end;
  end;
  Result := nil;
end;

procedure TInstallReentryFixture.AddWatch(aComponent: TComponent);
var
  lProbe: TActionMenuHookLifetimeProbe;
begin
  if FindWatched(aComponent) <> nil then
  begin
    Exit;
  end;

  lProbe := TActionMenuHookLifetimeProbe.Create(nil);
  fWatched.Add(lProbe);
  lProbe.Watch(aComponent);
  fWatchSlots.Add(WatchReentryBlock(aComponent));
end;

function TInstallReentryFixture.Watch(aComponent: TComponent): TActionMenuHookLifetimeProbe;
begin
  AddWatch(aComponent);
  Result := FindWatched(aComponent);
end;

procedure TInstallReentryFixture.WatchChainOf(aProbe: TWindowHookShutdownProbe;
  aChain: TList<TActionMenuHookLifetimeProbe>);
var
  lComponent: TComponent;
  lContext: TRttiContext;
  lField: TRttiField;
  lProc: TWndMethod;
  lSteps: Integer;
  lWatched: TActionMenuHookLifetimeProbe;
begin
  lContext := TRttiContext.Create;
  try
    lProc := aProbe.fControl.WindowProc;
    lSteps := 0;
    while (TMethod(lProc).Data <> Pointer(aProbe.fNative)) and (lSteps < 16) do
    begin
      Inc(lSteps);
      if not (TObject(TMethod(lProc).Data) is TComponent) then
      begin
        Fail(aProbe.fControl.ClassName + ' WindowProc chain contains an unknown object.');
        Exit;
      end;
      lComponent := TComponent(TMethod(lProc).Data);
      lField := lContext.GetType(lComponent.ClassType).GetField('fOriginalWindowProc');
      if lField = nil then
      begin
        Fail(lComponent.ClassName + ' does not expose its predecessor.');
        Exit;
      end;
      lWatched := Watch(lComponent);
      if (aChain <> nil) and (aChain.IndexOf(lWatched) < 0) then
      begin
        aChain.Add(lWatched);
      end;
      lField.GetValue(lComponent).ExtractRawData(@@lProc);
    end;
  finally
    lContext.Free;
  end;
end;

procedure TInstallReentryFixture.WatchFrameworkObjects;
var
  i: Integer;
  lChildHook: TComponent;
  lFormHook: TComponent;
  lFormHookProbe: TActionMenuHookLifetimeProbe;
  lNewMarker: TActionMenuHookLifetimeProbe;
  lProbe: TActionMenuHookLifetimeProbe;
  lShowHint: TShowHintEvent;
begin
  if fForm = nil then
  begin
    Exit;
  end;

  lNewMarker := nil;
  for i := 0 to Pred(fForm.ComponentCount) do
  begin
    if fForm.Components[i].ClassNameIs('TAccessibilityInstalledFormMarker') then
    begin
      if FindWatched(fForm.Components[i]) = nil then
      begin
        lNewMarker := Watch(fForm.Components[i]);
      end;
      lProbe := Watch(fForm.Components[i]);
      if fMarker = nil then
      begin
        fMarker := lProbe;
      end;
    end;
  end;

  lFormHookProbe := nil;
  TAccessibilityManagerInternals.ReadInstalledWindowHooks(fForm, fEdit, lFormHook, lChildHook);
  if lFormHook <> nil then
  begin
    lFormHookProbe := Watch(lFormHook);
    if fFormHook = nil then
    begin
      fFormHook := lFormHookProbe;
    end;
  end;
  if lNewMarker <> nil then
  begin
    // The form hook read here belongs to the marker that is on the form now.
    fMarkerProbes.Add(lNewMarker);
    fMarkerFormHooks.Add(lFormHookProbe);
  end;
  if lChildHook <> nil then
  begin
    lProbe := Watch(lChildHook);
    if fEditControlHook = nil then
    begin
      fEditControlHook := lProbe;
    end;
  end;
  if fMenuBar <> nil then
  begin
    TAccessibilityManagerInternals.ReadInstalledWindowHooks(fForm, fMenuBar, lFormHook, lChildHook);
    if lChildHook <> nil then
    begin
      lProbe := Watch(lChildHook);
      if fMenuControlHook = nil then
      begin
        fMenuControlHook := lProbe;
      end;
    end;
  end;
  if (fActionHook = nil) and (fHookLifetime.Hook <> nil) then
  begin
    fActionHook := Watch(fHookLifetime.Hook);
  end;

  lShowHint := Application.OnShowHint;
  if Assigned(lShowHint) and (TObject(TMethod(lShowHint).Data) is TComponent) and
    TObject(TMethod(lShowHint).Data).ClassNameIs('TAccessibilityHintController') then
  begin
    AddWatch(TComponent(TMethod(lShowHint).Data));
  end;
  // A form-level install creates a controller that is not on Application.OnShowHint.
  if TAccessibilityManagerInternals.ReadHintController <> nil then
  begin
    AddWatch(TAccessibilityManagerInternals.ReadHintController);
  end;

  WatchChainOf(fEditProbe, fEditChain);
  for i := 1 to Pred(fProbes.Count) do
  begin
    WatchChainOf(fProbes[i], nil);
  end;
  if fOuterForm <> nil then
  begin
    WatchMarkersOn(fOuterForm);
  end;
end;

procedure TInstallReentryFixture.WatchMarkersOn(aForm: TCustomForm);
var
  i: Integer;
  lChildHook: TComponent;
  lFormHook: TComponent;
  lFormHookProbe: TActionMenuHookLifetimeProbe;
begin
  for i := 0 to Pred(aForm.ComponentCount) do
  begin
    if aForm.Components[i].ClassNameIs('TAccessibilityInstalledFormMarker') and
      (FindWatched(aForm.Components[i]) = nil) then
    begin
      fMarkerProbes.Add(Watch(aForm.Components[i]));
      lFormHookProbe := nil;
      TAccessibilityManagerInternals.ReadInstalledWindowHooks(aForm, nil, lFormHook, lChildHook);
      if lFormHook <> nil then
      begin
        lFormHookProbe := Watch(lFormHook);
      end;
      fMarkerFormHooks.Add(lFormHookProbe);
    end;
  end;
  // A marker read while its form is still being built has no hook yet; watch the hook once it exists.
  TAccessibilityManagerInternals.ReadInstalledWindowHooks(aForm, nil, lFormHook, lChildHook);
  if lFormHook <> nil then
  begin
    AddWatch(lFormHook);
  end;
end;

function TInstallReentryFixture.EditDispatchable: Boolean;
begin
  Result := fEditLifetime.Hook <> nil;
end;

function TInstallReentryFixture.ClassifyCallout(const aKind: string; aHwnd: HWND;
  const aProvider: IRawElementProviderSimple): string;
begin
  if aKind = cReentryCalloutAdapter then
  begin
    Exit(cReentryCalloutAdapter);
  end;

  if aKind = cReentryCalloutMappingRelease then
  begin
    if aHwnd = fMenuHwnd then
    begin
      Exit('ActionMenuMappingRelease');
    end;
    if aHwnd = fFormHwnd then
    begin
      Exit('FormMappingRelease');
    end;
    Exit('ControlMappingRelease');
  end;

  if (fMenuProvider <> nil) and (aProvider = fMenuProvider) then
  begin
    Exit('ActionMenuDisconnect');
  end;
  Result := 'FormProviderDisconnect';
end;

procedure TInstallReentryFixture.CollectOuterFrame(const aClass: string; aHwnd: HWND;
  aFrame: TList<TActionMenuHookLifetimeProbe>);
var
  i: Integer;
  lCandidates: TArray<TActionMenuHookLifetimeProbe>;
  lProbe: TActionMenuHookLifetimeProbe;
begin
  // The objects whose methods are on the stack when this callout class runs.
  if aClass.StartsWith('ActionMenu') then
  begin
    lCandidates := [fActionHook];
  end else if aClass = cReentryCalloutAdapter then
  begin
    // An install callout runs inside the install of the form's newest marker.
    lCandidates := fMarkerProbes.ToArray;
  end else if fRepeatNested and (aClass = 'FormProviderDisconnect') then
  begin
    // Repeated installs replace the marker: the one being destroyed and its form hook are on the stack.
    lCandidates := nil;
    for i := 0 to Pred(fMarkerProbes.Count) do
    begin
      if (fMarkerProbes[i].Hook <> nil) and (csDestroying in fMarkerProbes[i].Hook.ComponentState) then
      begin
        lCandidates := lCandidates + [fMarkerProbes[i], fMarkerFormHooks[i]];
      end;
    end;
    if lCandidates = nil then
    begin
      Fail('a provider-disconnect callout ran while no watched marker was being destroyed');
    end;
  end else if aClass = 'FormProviderDisconnect' then
  begin
    if fOuter = TInstallReentryOuter.ioUninstall then
    begin
      lCandidates := [fFormHook, fMarker];
    end else begin
      lCandidates := [fFormHook];
    end;
  end else if aClass = 'FormMappingRelease' then
  begin
    lCandidates := [fFormHook];
  end else if aHwnd = fEditHwnd then
  begin
    lCandidates := [fEditControlHook];
  end else begin
    lCandidates := nil;
  end;

  for lProbe in lCandidates do
  begin
    if (lProbe <> nil) and (lProbe.ReleaseCount = 0) then
    begin
      aFrame.Add(lProbe);
    end;
  end;
end;

procedure TInstallReentryFixture.CheckFrame(aFrame: TList<TActionMenuHookLifetimeProbe>; const aWhere: string);
var
  lFrees: Integer;
  lProbe: TActionMenuHookLifetimeProbe;
begin
  for lProbe in aFrame do
  begin
    lFrees := ReentryFreeCount(fWatchSlots[fWatched.IndexOf(lProbe)]);
    if (lProbe.ReleaseCount <> 0) or (lFrees <> 0) then
    begin
      Fail(Format('M1 %s was released while its %s frame was on the stack (releases=%d, frees=%d)',
        [lProbe.fHookClassName, aWhere, lProbe.ReleaseCount, lFrees]));
    end;
  end;
end;

procedure TInstallReentryFixture.CheckRepeatedOuter;
var
  lProbe: TActionMenuHookLifetimeProbe;
begin
  fOuterMarkerReleases := 0;
  for lProbe in fMarkerProbes do
  begin
    fOuterMarkerReleases := fOuterMarkerReleases + lProbe.ReleaseCount;
  end;

  if fNestedRuns < 2 then
  begin
    Fail(Format('the install on every disconnect ran %d times; it must repeat', [fNestedRuns]));
  end;
  // The running uninstall rejects every nested install, so it releases only the marker that was there at the start.
  if fOuterMarkerReleases <> 1 then
  begin
    Fail(Format('the uninstall released %d markers; a rejected nested install must not add one',
      [fOuterMarkerReleases]));
  end;
  if fOuterMarkerReleases > fRepeatBound then
  begin
    Fail(Format('the uninstall released %d markers; the bound is %d', [fOuterMarkerReleases, fRepeatBound]));
  end;
  if TAccessibilityManagerInternals.InstalledFormCount <> 0 then
  begin
    Fail(Format('%d forms are installed after the uninstall', [TAccessibilityManagerInternals.InstalledFormCount]));
  end;
end;

function TInstallReentryFixture.FormComponents: TArray<TComponent>;
var
  i: Integer;
begin
  Result := nil;
  if fForm <> nil then
  begin
    for i := 0 to Pred(fForm.ComponentCount) do
    begin
      Result := Result + [fForm.Components[i]];
    end;
  end;
  if fOuterForm <> nil then
  begin
    for i := 0 to Pred(fOuterForm.ComponentCount) do
    begin
      Result := Result + [fOuterForm.Components[i]];
    end;
  end;
end;

procedure TInstallReentryFixture.ActivateSecondForm;
var
  lProvider: IRawElementProviderSimple;
  lSecond: TForm;
begin
  // VCL moves the activated form to the front of Screen.Forms and fires OnActiveFormChange synchronously.
  lSecond := TForm.Create(nil);
  fSecondForms.Add(lSecond);
  lSecond.Caption := 'Form activated during the outer call';
  if not lSecond.SetFocusedControl(lSecond) then
  begin
    Fail('the second form could not be activated');
  end;
  if Screen.ActiveCustomForm <> lSecond then
  begin
    Fail('the second form is not the active form after its activation');
  end;
  if TAccessibilityManagerInternals.TryGetInstalledFormProvider(lSecond, lProvider) then
  begin
    Fail('the activated form was installed while the outer call was on the stack');
  end;
end;

procedure TInstallReentryFixture.CreateSecondForm;
var
  lProvider: IRawElementProviderSimple;
  lSecond: TForm;
begin
  // VCL appends a new form to Screen.Forms; it is never activated, so only an application scan installs it.
  lSecond := TForm.Create(nil);
  fSecondForms.Add(lSecond);
  lSecond.Caption := 'Form created during the outer call';
  if TAccessibilityManagerInternals.TryGetInstalledFormProvider(lSecond, lProvider) then
  begin
    Fail('the created form was installed while the outer call was on the stack');
  end;
end;

procedure TInstallReentryFixture.RunIdleDuringOperation;
var
  lBefore: Integer;
  lDone: Boolean;
begin
  // Give the runtime-property sync something to publish if it ran: a changed help text on an installed control.
  fEdit.Hint := fEdit.Hint + ' (changed during the outer call)';
  lBefore := fApi.PropertyChangedCalls;
  lDone := True;
  fFrameworkIdle(Application, lDone);
  if fApi.PropertyChangedCalls <> lBefore then
  begin
    Fail(Format('the framework idle handler synchronized runtime properties during the outer call (%d events)',
      [fApi.PropertyChangedCalls - lBefore]));
  end;
end;

procedure TInstallReentryFixture.AdapterCallout;
begin
  Callout(cReentryCalloutAdapter, 0, nil);
  if fRaiseAfterNested and fTriggered and not fRaised then
  begin
    // Fail the install body after the nested call, from inside the adapter callout.
    fRaised := True;
    raise EReentryAdapterFailure.Create(cReentryAdapterFailureMessage);
  end;
end;

function TInstallReentryFixture.WatchedReleases: Integer;
var
  lProbe: TActionMenuHookLifetimeProbe;
begin
  Result := 0;
  for lProbe in fWatched do
  begin
    Result := Result + lProbe.ReleaseCount;
  end;
end;

procedure TInstallReentryFixture.InstallNested;
begin
  // Only a running uninstall may reject the install, and only with the serialization message.
  try
    if fAction = TInstallReentryAction.naInstallApplication then
    begin
      TAccessibilityManager.Install(Application);
    end else if fForm <> nil then
    begin
      TAccessibilityManager.Install(fForm);
    end;
  except
    on E: EInvalidOperation do
    begin
      if (fOuter <> TInstallReentryOuter.ioUninstall) or (E.Message <> cInstallDuringOperationMessage) then
      begin
        raise;
      end;
    end;
  end;
end;

procedure TInstallReentryFixture.RunSerializedAction;
var
  lAfter: TArray<TComponent>;
  lAppBefore: Boolean;
  lBefore: TArray<TComponent>;
  lCountBefore: Integer;
  lError: string;
  lErrorClass: string;
  lIdentical: Boolean;
  lReleasesBefore: Integer;
begin
  lBefore := FormComponents;
  lCountBefore := TAccessibilityManagerInternals.InstalledFormCount;
  lAppBefore := TAccessibilityManagerInternals.ApplicationInstalled;
  lReleasesBefore := WatchedReleases;
  lErrorClass := '';
  lError := '';
  try
    case fAction of
      TInstallReentryAction.naUninstall:
        TAccessibilityManager.Uninstall;
      TInstallReentryAction.naInstallApplication:
        TAccessibilityManager.Install(Application);
      TInstallReentryAction.naInstallForm:
        TAccessibilityManager.Install(fForm);
      TInstallReentryAction.naReinstall:
        begin
          TAccessibilityManager.Uninstall;
          TAccessibilityManager.Install(Application);
        end;
      TInstallReentryAction.naActivateForm:
        ActivateSecondForm;
      TInstallReentryAction.naIdle:
        RunIdleDuringOperation;
      TInstallReentryAction.naCreateForm:
        CreateSecondForm;
    end;
  except
    on E: Exception do
    begin
      lErrorClass := E.ClassName;
      lError := E.Message;
    end;
  end;

  if fAction in [TInstallReentryAction.naInstallApplication, TInstallReentryAction.naInstallForm,
    TInstallReentryAction.naReinstall] then
  begin
    if (lErrorClass <> EInvalidOperation.ClassName) or (lError <> cInstallDuringOperationMessage) then
    begin
      Fail(Format('the nested install must raise EInvalidOperation with the serialization message; got "%s" "%s"',
        [lErrorClass, lError]));
    end;
  end else if lErrorClass <> '' then
  begin
    Fail(Format('nested %s raised %s: %s', [ReentryActionName(fAction), lErrorClass, lError]));
  end;

  // I1: a nested request changes nothing except the deferred-uninstall flag.
  lAfter := FormComponents;
  lIdentical := Length(lAfter) = Length(lBefore);
  for var i := 0 to Pred(Length(lAfter)) do
  begin
    lIdentical := lIdentical and (lAfter[i] = lBefore[i]);
  end;
  if not lIdentical then
  begin
    Fail(Format('the nested call changed the form components (%d before, %d after)',
      [Length(lBefore), Length(lAfter)]));
  end;
  if TAccessibilityManagerInternals.InstalledFormCount <> lCountBefore then
  begin
    Fail(Format('the nested call changed the installed form count from %d to %d',
      [lCountBefore, TAccessibilityManagerInternals.InstalledFormCount]));
  end;
  if TAccessibilityManagerInternals.ApplicationInstalled <> lAppBefore then
  begin
    Fail(Format('the nested call changed ApplicationInstalled from %s to %s',
      [BoolToStr(lAppBefore, True), BoolToStr(TAccessibilityManagerInternals.ApplicationInstalled, True)]));
  end;
  if WatchedReleases <> lReleasesBefore then
  begin
    Fail(Format('the nested call released %d framework objects', [WatchedReleases - lReleasesBefore]));
  end;
end;

procedure TInstallReentryFixture.CheckSerializationEndState;
var
  i: Integer;
  lExpectedCount: Integer;
  lNative: TArray<LRESULT>;
  lProvider: IRawElementProviderSimple;
  lUninstalled: Boolean;
begin
  // Section 2: an outer uninstall always ends uninstalled; an outer install ends uninstalled only when a nested
  // Uninstall was deferred, otherwise installed as requested.
  lUninstalled := (fOuter = TInstallReentryOuter.ioUninstall) or ((fTrigger > 0) and
    (fAction in [TInstallReentryAction.naUninstall, TInstallReentryAction.naReinstall]));
  if lUninstalled then
  begin
    if TAccessibilityManagerInternals.ApplicationInstalled then
    begin
      Fail('ApplicationInstalled is True after the outer call; it must end uninstalled');
    end;
    if TAccessibilityManagerInternals.InstalledFormCount <> 0 then
    begin
      Fail(Format('%d forms are still installed', [TAccessibilityManagerInternals.InstalledFormCount]));
    end;
    if TAccessibilityManagerInternals.ReadHintController <> nil then
    begin
      Fail('the hint controller is still installed');
    end;
    if (TMethod(Screen.OnActiveFormChange).Code <> TMethod(fOriginalActiveFormChange).Code) or
      (TMethod(Screen.OnActiveFormChange).Data <> TMethod(fOriginalActiveFormChange).Data) then
    begin
      Fail('Screen.OnActiveFormChange is not the original handler');
    end;
    if (TMethod(Application.OnIdle).Code <> TMethod(fOriginalIdle).Code) or
      (TMethod(Application.OnIdle).Data <> TMethod(fOriginalIdle).Data) then
    begin
      Fail('Application.OnIdle is not the original handler');
    end;
    lNative := NativeResults;
    for i := 0 to High(lNative) do
    begin
      if lNative[i] <> fNativeResults[i] then
      begin
        Fail(Format('WM_GETOBJECT route %d returned %d instead of the native %d', [i, lNative[i],
          fNativeResults[i]]));
      end;
    end;
    Exit;
  end;

  if TAccessibilityManagerInternals.ApplicationInstalled <> (fOuter in [TInstallReentryOuter.ioInstallApplication,
    TInstallReentryOuter.ioInstallFormWithApplication]) then
  begin
    Fail(Format('ApplicationInstalled is %s after the outer install',
      [BoolToStr(TAccessibilityManagerInternals.ApplicationInstalled, True)]));
  end;
  if fOuter = TInstallReentryOuter.ioInstallForm then
  begin
    lExpectedCount := 1;
  end else begin
    lExpectedCount := fExpectedInstalledCount;
    if (lExpectedCount >= 0) and (fTrigger > 0) and (fAction = TInstallReentryAction.naActivateForm) then
    begin
      // The application install must still install the form that became active during its callout.
      Inc(lExpectedCount);
    end;
    if (lExpectedCount >= 0) and (fTrigger > 0) and (fAction = TInstallReentryAction.naCreateForm) and
      (fOuter = TInstallReentryOuter.ioInstallApplication) then
    begin
      // Only the application scan installs a form that was created but never activated.
      Inc(lExpectedCount);
    end;
  end;
  if (lExpectedCount >= 0) and (TAccessibilityManagerInternals.InstalledFormCount <> lExpectedCount) then
  begin
    Fail(Format('%d forms are installed after the outer install; expected %d',
      [TAccessibilityManagerInternals.InstalledFormCount, lExpectedCount]));
  end;
  if TAccessibilityManagerInternals.ReadHintController = nil then
  begin
    Fail('the outer install left no hint controller');
  end;
  if (fTrigger > 0) and (fAction = TInstallReentryAction.naActivateForm) and (fSecondForms.Count > 0) and
    (TAccessibilityManagerInternals.TryGetInstalledFormProvider(fSecondForms.Last, lProvider) <>
    (fOuter <> TInstallReentryOuter.ioInstallForm)) then
  begin
    Fail('the form activated during the outer install has the wrong installed state');
  end;
  if (fTrigger > 0) and (fAction = TInstallReentryAction.naCreateForm) and (fSecondForms.Count > 0) and
    (TAccessibilityManagerInternals.TryGetInstalledFormProvider(fSecondForms.Last, lProvider) <>
    (fOuter = TInstallReentryOuter.ioInstallApplication)) then
  begin
    Fail('the form created during the outer install has the wrong installed state');
  end;
  if (fOuterForm <> nil) and not TAccessibilityManagerInternals.TryGetInstalledFormProvider(fOuterForm, lProvider) then
  begin
    Fail('the outer form has no framework provider after its install');
  end;
  if not TAccessibilityManagerInternals.TryGetInstalledFormProvider(fForm, lProvider) then
  begin
    Fail('the fixture form has no framework provider after the outer install');
  end else if fForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId) <> 2468 then
  begin
    Fail('WM_GETOBJECT on the form did not return the framework result after the outer install');
  end else if fApi.ReturnedProvider <> lProvider then
  begin
    Fail('WM_GETOBJECT on the form returned a provider other than the installed one');
  end;
end;

procedure TInstallReentryFixture.RunNestedAction;
begin
  if fSerialization then
  begin
    RunSerializedAction;
  end else begin
    case fAction of
      TInstallReentryAction.naUninstall:
        TAccessibilityManager.Uninstall;
      TInstallReentryAction.naInstallApplication, TInstallReentryAction.naInstallForm:
        InstallNested;
      TInstallReentryAction.naDestroyForm:
        begin
          fMenuBar := nil;
          FreeAndNil(fForm);
        end;
    else
      Fail('the teardown sequences do not use the nested action ' + ReentryActionName(fAction));
    end;
  end;
  // Objects created by a nested install must also be released exactly once.
  WatchFrameworkObjects;
end;

procedure TInstallReentryFixture.DeliverNested(const aClass: string; aHwnd: HWND);
var
  lFrame: TList<TActionMenuHookLifetimeProbe>;
  lNative: TWindowProcProbe;
  lRan: Boolean;
begin
  lFrame := TList<TActionMenuHookLifetimeProbe>.Create;
  try
    if fSerialization then
    begin
      // An outer install creates objects after the start of the run; watch them before the nested call.
      WatchFrameworkObjects;
    end;
    CollectOuterFrame(aClass, aHwnd, lFrame);
    fInNested := True;
    try
      try
        if fDelivery = TInstallReentryDelivery.rdDirect then
        begin
          RunNestedAction;
        end else if not EditDispatchable then
        begin
          Fail('dispatched delivery has no live control at ' + aClass);
        end else begin
          // The message passes every framework hook on the edit before the native probe runs the action.
          lNative := fEditProbe.fNative;
          lRan := False;
          lNative.fBeforeForward :=
            procedure
            var
              lEditFrame: TList<TActionMenuHookLifetimeProbe>;
              lProbe: TActionMenuHookLifetimeProbe;
            begin
              if lRan then
              begin
                Exit;
              end;
              lRan := True;
              lEditFrame := TList<TActionMenuHookLifetimeProbe>.Create;
              try
                for lProbe in fEditChain do
                begin
                  // A Scanner hook only forwards active messages and touches nothing after its predecessor returns.
                  if (lProbe.Hook <> nil) and (lProbe.fHookClassName <> 'TAccessibilityControlHook') then
                  begin
                    lEditFrame.Add(lProbe);
                  end;
                end;
                try
                  RunNestedAction;
                finally
                  CheckFrame(lEditFrame, 'edit dispatch');
                end;
                if fEditLifetime.Hook = nil then
                begin
                  // The edit is gone; do not forward to its released procedure.
                  lNative.fPrior := nil;
                end;
              finally
                lEditFrame.Free;
              end;
            end;
          try
            fEdit.Perform(cActionMenuProbeMessage, 0, 0);
          finally
            lNative.fBeforeForward := nil;
          end;
          if not lRan then
          begin
            Fail('dispatched delivery did not reach the native procedure at ' + aClass);
          end;
        end;
      except
        on E: Exception do
        begin
          Fail(Format('nested %s raised %s: %s', [ReentryActionName(fAction), E.ClassName, E.Message]));
        end;
      end;
    finally
      fInNested := False;
      CheckFrame(lFrame, aClass);
    end;
  finally
    lFrame.Free;
  end;
end;

procedure TInstallReentryFixture.Callout(const aKind: string; aHwnd: HWND;
  const aProvider: IRawElementProviderSimple);
var
  lClass: string;
  lRouteResult: LRESULT;
begin
  if (not fRecording) or fInNested then
  begin
    Exit;
  end;

  Inc(fCalloutIndex);
  lClass := ClassifyCallout(aKind, aHwnd, aProvider);
  fCalloutClasses.Add(lClass);
  fCalloutDispatchable.Add(EditDispatchable);
  if fRepeatNested then
  begin
    if lClass <> 'FormProviderDisconnect' then
    begin
      Exit;
    end;
    fTriggered := True;
    fTriggerClass := lClass;
    if fMarkerProbes.Count > (fRepeatBound + cReentryRepeatGuardMargin) then
    begin
      // Stop re-installing so that an unbounded removal loop fails here instead of hanging the runner.
      if not fRepeatGuardHit then
      begin
        fRepeatGuardHit := True;
        Fail(Format('the uninstall was still releasing markers after %d were created; the bound is %d releases',
          [fMarkerProbes.Count, fRepeatBound]));
      end;
      Exit;
    end;
    Inc(fNestedRuns);
    DeliverNested(lClass, aHwnd);
    Exit;
  end;

  if (fCalloutIndex = fTrigger) and not fTriggered then
  begin
    fTriggered := True;
    fTriggerClass := lClass;
    fSequence := fSequence + ' class=' + lClass;
    if (lClass = 'FormProviderDisconnect') and (fOuter = TInstallReentryOuter.ioUninstall) and (fForm <> nil) then
    begin
      // A synchronous client can query the form from inside the callout.
      lRouteResult := fForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId);
      if lRouteResult <> fNativeResults[0] then
      begin
        Fail(Format('WM_GETOBJECT returned %d, the provider being disconnected, instead of the native %d',
          [lRouteResult, fNativeResults[0]]));
      end;
    end;
    DeliverNested(lClass, aHwnd);
  end;
end;

procedure TInstallReentryFixture.Run;
var
  i: Integer;
  lFrees: Integer;
  lNative: TArray<LRESULT>;
begin
  StartReentryFreeRecorder;
  try
    if fRepeatNested then
    begin
      fRepeatBound := TAccessibilityManagerInternals.InstalledFormCount +
        (cReentryNestedInstallRounds * Screen.CustomFormCount);
    end;
    WatchFrameworkObjects;
    fApi.SetCalloutObserver(Callout);
    gReentryAdapterObserver := AdapterCallout;
    fRecording := True;
    try
      try
        case fOuter of
          TInstallReentryOuter.ioUninstall:
            TAccessibilityManager.Uninstall;
          TInstallReentryOuter.ioDestroyForm:
            begin
              fMenuBar := nil;
              FreeAndNil(fForm);
            end;
          TInstallReentryOuter.ioInstallApplication:
            TAccessibilityManager.Install(Application, fRegistry);
          TInstallReentryOuter.ioInstallForm:
            TAccessibilityManager.Install(fForm, fRegistry);
          TInstallReentryOuter.ioInstallFormWithApplication:
            TAccessibilityManager.Install(fOuterForm, fRegistry);
        end;
      except
        on E: Exception do
        begin
          fOuterError := E.ClassName + ': ' + E.Message;
          if not fRaiseAfterNested then
          begin
            Fail('outer call raised ' + fOuterError);
          end;
        end;
      end;
    finally
      fRecording := False;
      gReentryAdapterObserver := nil;
      fApi.SetCalloutObserver(nil);
    end;

    if (fTrigger > 0) and not fTriggered then
    begin
      Fail('the requested callout was not reached');
    end;

    if fRepeatNested then
    begin
      CheckRepeatedOuter;
    end;

    if fSerialization then
    begin
      // Objects created by the outer install must also be released exactly once.
      WatchFrameworkObjects;
      fInstalledAfterOuter := TAccessibilityManagerInternals.InstalledFormCount;
      CheckSerializationEndState;
    end;

    // Teardown-only sequences must end uninstalled; the serialization table checks its own end states.
    if (not fRepeatNested) and (not fSerialization) and
      ((fTrigger = 0) or (fAction in [TInstallReentryAction.naUninstall, TInstallReentryAction.naDestroyForm])) then
    begin
      if TAccessibilityManagerInternals.InstalledFormCount <> 0 then
      begin
        Fail(Format('%d forms are still installed', [TAccessibilityManagerInternals.InstalledFormCount]));
      end;
      if (fForm <> nil) and (fOuter = TInstallReentryOuter.ioUninstall) then
      begin
        lNative := NativeResults;
        for i := 0 to High(lNative) do
        begin
          if lNative[i] <> fNativeResults[i] then
          begin
            Fail(Format('WM_GETOBJECT route %d returned %d instead of the native %d', [i, lNative[i],
              fNativeResults[i]]));
          end;
        end;
      end;
    end;

    try
      TAccessibilityManager.Uninstall;
      if fRepeatNested and (TAccessibilityManagerInternals.InstalledFormCount <> 0) then
      begin
        Fail(Format('a plain Uninstall after the bounded one left %d forms installed',
          [TAccessibilityManagerInternals.InstalledFormCount]));
      end;
      fMenuBar := nil;
      FreeAndNil(fForm);
    except
      on E: Exception do
      begin
        Fail(Format('final teardown raised %s: %s', [E.ClassName, E.Message]));
      end;
    end;

    for i := 0 to Pred(fWatched.Count) do
    begin
      lFrees := ReentryFreeCount(fWatchSlots[i]);
      if (fWatched[i].ReleaseCount <> 1) or (lFrees <> 1) then
      begin
        Fail(Format('M2 %s must be released and freed exactly once (releases=%d, frees=%d)',
          [fWatched[i].fHookClassName, fWatched[i].ReleaseCount, lFrees]));
      end;
    end;
  finally
    StopReentryFreeRecorder;
  end;
end;

procedure TAccessibilityManagerTests.InstallReentryDuringTeardownIsMemorySafe(aOuter: TInstallReentryOuter);
var
  k: Integer;
  lAction: TInstallReentryAction;
  lActions: TArray<TInstallReentryAction>;
  lCalloutClasses: TStringList;
  lCases: Integer;
  lDelivery: TInstallReentryDelivery;
  lDispatchable: TArray<Boolean>;
  lExpectedCases: Integer;
  lFailures: TStringList;
  lFixture: TInstallReentryFixture;
  lRequired: string;
  lRequiredClasses: TArray<string>;
begin
  lFailures := TStringList.Create;
  lCalloutClasses := TStringList.Create;
  try
    // Dry run: record the callouts of an undisturbed teardown; it must already release everything once.
    lFixture := TInstallReentryFixture.Create(aOuter, 0, TInstallReentryAction.naUninstall,
      TInstallReentryDelivery.rdDirect, lFailures);
    try
      lFixture.Run;
      lCalloutClasses.Assign(lFixture.CalloutClasses);
      lDispatchable := lFixture.CalloutDispatchable.ToArray;
    finally
      lFixture.Free;
    end;
    Assert.AreEqual(0, lFailures.Count, 'Undisturbed teardown: ' + lFailures.Text);
    lRequiredClasses := ['ActionMenuMappingRelease', 'ActionMenuDisconnect', 'FormProviderDisconnect'];
    for lRequired in lRequiredClasses do
    begin
      Assert.IsTrue(lCalloutClasses.IndexOf(lRequired) >= 0,
        'The teardown must make a ' + lRequired + ' callout: ' + lCalloutClasses.CommaText);
    end;
    if aOuter = TInstallReentryOuter.ioUninstall then
    begin
      lActions := [TInstallReentryAction.naUninstall, TInstallReentryAction.naInstallApplication,
        TInstallReentryAction.naInstallForm, TInstallReentryAction.naDestroyForm];
    end else begin
      // Install(Form) on the form being destroyed is out of scope; it is no longer reachable through the fixture.
      Assert.IsTrue(lCalloutClasses.IndexOf('FormMappingRelease') >= 0,
        'Form destruction must release the form UIA mapping: ' + lCalloutClasses.CommaText);
      lActions := [TInstallReentryAction.naUninstall, TInstallReentryAction.naInstallApplication];
    end;

    lExpectedCases := 0;
    for k := 0 to Pred(lCalloutClasses.Count) do
    begin
      lExpectedCases := lExpectedCases + Length(lActions) * (1 + Ord(lDispatchable[k]));
    end;

    lCases := 0;
    for k := 1 to lCalloutClasses.Count do
    begin
      for lAction in lActions do
      begin
        for lDelivery := Low(TInstallReentryDelivery) to High(TInstallReentryDelivery) do
        begin
          if (lDelivery = TInstallReentryDelivery.rdDispatched) and not lDispatchable[Pred(k)] then
          begin
            // No live control can carry a dispatched message at this callout.
            Continue;
          end;
          Inc(lCases);
          try
            lFixture := TInstallReentryFixture.Create(aOuter, k, lAction, lDelivery, lFailures);
            try
              lFixture.Run;
              if lFixture.fTriggerClass <> lCalloutClasses[Pred(k)] then
              begin
                lFixture.Fail('callout class differs from the dry run: ' + lCalloutClasses[Pred(k)]);
              end;
            finally
              lFixture.Free;
            end;
          except
            on E: Exception do
            begin
              lFailures.Add(Format('outer=%d k=%d action=%s delivery=%d: %s: %s', [Ord(aOuter), k,
                ReentryActionName(lAction), Ord(lDelivery), E.ClassName, E.Message]));
            end;
          end;
        end;
      end;
    end;

    System.Writeln(Format('INSTALL_REENTRY outer=%s callouts=%d [%s] cases=%d failures=%d',
      [GetEnumName(TypeInfo(TInstallReentryOuter), Ord(aOuter)), lCalloutClasses.Count, lCalloutClasses.CommaText,
      lCases, lFailures.Count]));
    Assert.AreEqual(lExpectedCases, lCases, 'Every callout, nested action and delivery must run.');
    Assert.AreEqual(0, lFailures.Count, lFailures.Text);
  finally
    lCalloutClasses.Free;
    lFailures.Free;
  end;
end;

procedure TAccessibilityManagerTests.InstallOnEveryDisconnectDuringUninstallTerminates;
var
  lDelivery: TInstallReentryDelivery;
  lFailures: TStringList;
  lFixture: TInstallReentryFixture;
begin
  lFailures := TStringList.Create;
  try
    for lDelivery := Low(TInstallReentryDelivery) to High(TInstallReentryDelivery) do
    begin
      try
        lFixture := TInstallReentryFixture.Create(TInstallReentryOuter.ioUninstall, 0,
          TInstallReentryAction.naInstallForm, lDelivery, lFailures);
        try
          // An application handler that installs the form again on every provider-disconnect callout.
          lFixture.fRepeatNested := True;
          lFixture.fSequence := lFixture.fSequence + ' repeat=every-disconnect';
          lFixture.Run;
          System.Writeln(Format('INSTALL_REENTRY_REPEAT delivery=%s nested=%d marker_releases=%d bound=%d guard_hit=%s',
            [GetEnumName(TypeInfo(TInstallReentryDelivery), Ord(lDelivery)), lFixture.fNestedRuns,
            lFixture.fOuterMarkerReleases, lFixture.fRepeatBound, BoolToStr(lFixture.fRepeatGuardHit, True)]));
        finally
          lFixture.Free;
        end;
      except
        on E: Exception do
        begin
          lFailures.Add(Format('repeat delivery=%d: %s: %s', [Ord(lDelivery), E.ClassName, E.Message]));
        end;
      end;
    end;
    Assert.AreEqual(0, lFailures.Count, lFailures.Text);
  finally
    lFailures.Free;
  end;
end;

type
  TReentrantShowHintHandler = class
  private
    fCalls: Integer;
    fController: TActionMenuHookLifetimeProbe;
    fControllerReleasesInside: Integer;
    fNewController: Pointer;
    fReenter: Boolean;
  public
    procedure ShowHint(var aHintStr: string; var aCanShow: Boolean; var aHintInfo: Vcl.Controls.THintInfo);
  end;

procedure TReentrantShowHintHandler.ShowHint(var aHintStr: string; var aCanShow: Boolean;
  var aHintInfo: Vcl.Controls.THintInfo);
begin
  Inc(fCalls);
  if fReenter then
  begin
    fReenter := False;
    TAccessibilityManager.Uninstall;
    TAccessibilityManager.Install(Application);
    fControllerReleasesInside := fController.ReleaseCount;
    fNewController := TMethod(Application.OnShowHint).Data;
  end;
end;

procedure TAccessibilityManagerTests.HintDispatchUninstallReleasesControllerOnce;
var
  lCanShow: Boolean;
  lController: TComponent;
  lFixture: TActionMenuHookFixture;
  lHandler: TReentrantShowHintHandler;
  lHintInfo: Vcl.Controls.THintInfo;
  lHintStr: string;
  lPrevious: TShowHintEvent;
  lSlot: Integer;
begin
  lPrevious := Application.OnShowHint;
  lHandler := TReentrantShowHintHandler.Create;
  lHandler.fController := TActionMenuHookLifetimeProbe.Create(nil);
  lFixture := nil;
  try
    Application.OnShowHint := lHandler.ShowHint;
    lFixture := TActionMenuHookFixture.Create;
    lController := TComponent(TMethod(Application.OnShowHint).Data);
    Assert.AreEqual('TAccessibilityHintController', TObject(lController).ClassName,
      'The framework hint controller must sit on top of the application handler.');
    StartReentryFreeRecorder;
    try
      lHandler.fController.Watch(lController);
      lSlot := WatchReentryBlock(lController);
      lHandler.fReenter := True;
      lHintStr := 'Reentrant hint';
      lCanShow := False;
      lHintInfo := Default(Vcl.Controls.THintInfo);
      Application.OnShowHint(lHintStr, lCanShow, lHintInfo);

      Assert.AreEqual('Reentrant hint', lHintStr, 'The dispatch must keep the hint text.');
      Assert.IsFalse(lCanShow, 'The dispatch must not show a suppressed hint.');
      Assert.IsNull(lHintInfo.HintControl, 'The dispatch must not invent a hint control.');
      Assert.AreEqual(1, lHandler.fCalls, 'The application handler must run once.');
      Assert.AreEqual(0, lHandler.fControllerReleasesInside,
        'The controller was released while its dispatch was on the stack.');
      Assert.AreEqual(1, lHandler.fController.ReleaseCount, 'The old controller must be released once.');
      Assert.AreEqual(1, ReentryFreeCount(lSlot), 'The old controller must be freed once.');
      Assert.IsTrue(lHandler.fNewController <> nil, 'The nested install must create a controller.');
      Assert.IsTrue(TMethod(Application.OnShowHint).Data = lHandler.fNewController,
        'The new controller must stay on top of the application handler.');
      Assert.AreEqual('TAccessibilityHintController', TObject(lHandler.fNewController).ClassName);

      Application.OnShowHint(lHintStr, lCanShow, lHintInfo);
      Assert.AreEqual(2, lHandler.fCalls, 'The new controller must forward to the application handler.');
      TAccessibilityManager.Uninstall;
      Assert.IsTrue(TMethod(Application.OnShowHint).Data = Pointer(lHandler),
        'Uninstall must restore the application handler.');
    finally
      StopReentryFreeRecorder;
    end;
  finally
    // Uninstall through the fixture while the controller chain is intact, so a failed assertion cannot leave a
    // retained controller behind; restore the application handler afterwards.
    try
      lFixture.Free;
    finally
      Application.OnShowHint := lPrevious;
      lHandler.fController.Free;
      lHandler.Free;
    end;
  end;
end;

procedure TAccessibilityManagerTests.NestedManagerCallsFollowSerializationTable(aOuter: TInstallReentryOuter;
  aExpectedCases: Integer);
var
  k: Integer;
  lAction: TInstallReentryAction;
  lActions: TArray<TInstallReentryAction>;
  lCalloutClasses: TStringList;
  lCases: Integer;
  lDelivery: TInstallReentryDelivery;
  lDispatchable: TArray<Boolean>;
  lExpectedCases: Integer;
  lFailures: TStringList;
  lFixture: TInstallReentryFixture;
  lInstalledCount: Integer;
  lRequired: string;
  lRequiredClasses: TArray<string>;
begin
  lFailures := TStringList.Create;
  lCalloutClasses := TStringList.Create;
  try
    // Dry run: record the callouts of an undisturbed outer call and the state it leaves.
    lFixture := TInstallReentryFixture.Create(aOuter, 0, TInstallReentryAction.naUninstall,
      TInstallReentryDelivery.rdDirect, lFailures);
    try
      lFixture.fSerialization := True;
      lFixture.fSequence := lFixture.fSequence + ' serialization';
      lFixture.Run;
      lCalloutClasses.Assign(lFixture.CalloutClasses);
      lDispatchable := lFixture.CalloutDispatchable.ToArray;
      lInstalledCount := lFixture.fInstalledAfterOuter;
    finally
      lFixture.Free;
    end;
    Assert.AreEqual(0, lFailures.Count, 'Undisturbed outer call: ' + lFailures.Text);
    if aOuter = TInstallReentryOuter.ioUninstall then
    begin
      lRequiredClasses := ['ActionMenuMappingRelease', 'ActionMenuDisconnect', 'FormProviderDisconnect'];
    end else begin
      lRequiredClasses := [cReentryCalloutAdapter];
      Assert.IsTrue(lInstalledCount >= 1, 'The undisturbed install must install the fixture form.');
    end;
    for lRequired in lRequiredClasses do
    begin
      Assert.IsTrue(lCalloutClasses.IndexOf(lRequired) >= 0,
        'The outer call must make a ' + lRequired + ' callout: ' + lCalloutClasses.CommaText);
    end;

    lActions := [TInstallReentryAction.naUninstall, TInstallReentryAction.naInstallApplication,
      TInstallReentryAction.naInstallForm, TInstallReentryAction.naReinstall,
      TInstallReentryAction.naActivateForm, TInstallReentryAction.naIdle, TInstallReentryAction.naCreateForm];
    lExpectedCases := 0;
    for k := 0 to Pred(lCalloutClasses.Count) do
    begin
      lExpectedCases := lExpectedCases + Length(lActions) * (1 + Ord(lDispatchable[k]));
    end;

    lCases := 0;
    for k := 1 to lCalloutClasses.Count do
    begin
      for lAction in lActions do
      begin
        for lDelivery := Low(TInstallReentryDelivery) to High(TInstallReentryDelivery) do
        begin
          if (lDelivery = TInstallReentryDelivery.rdDispatched) and not lDispatchable[Pred(k)] then
          begin
            // No live control can carry a dispatched message at this callout.
            Continue;
          end;
          Inc(lCases);
          try
            lFixture := TInstallReentryFixture.Create(aOuter, k, lAction, lDelivery, lFailures);
            try
              lFixture.fSerialization := True;
              lFixture.fExpectedInstalledCount := lInstalledCount;
              lFixture.Run;
              if lFixture.fTriggerClass <> lCalloutClasses[Pred(k)] then
              begin
                lFixture.Fail('callout class differs from the dry run: ' + lCalloutClasses[Pred(k)]);
              end;
            finally
              lFixture.Free;
            end;
          except
            on E: Exception do
            begin
              lFailures.Add(Format('outer=%d k=%d action=%s delivery=%d: %s: %s', [Ord(aOuter), k,
                ReentryActionName(lAction), Ord(lDelivery), E.ClassName, E.Message]));
            end;
          end;
        end;
      end;
    end;

    System.Writeln(Format('SERIALIZATION outer=%s callouts=%d [%s] cases=%d failures=%d',
      [GetEnumName(TypeInfo(TInstallReentryOuter), Ord(aOuter)), lCalloutClasses.Count, lCalloutClasses.CommaText,
      lCases, lFailures.Count]));
    Assert.AreEqual(lExpectedCases, lCases, 'Every callout, nested action and delivery must run.');
    Assert.AreEqual(aExpectedCases, lCases, 'The outer call must generate the recorded number of cases.');
    Assert.AreEqual(0, lFailures.Count, lFailures.Text);
  finally
    lCalloutClasses.Free;
    lFailures.Free;
  end;
end;

procedure TAccessibilityManagerTests.DeferredUninstallRunsWhenInstallBodyRaises(aOuter: TInstallReentryOuter);
var
  lFailures: TStringList;
  lFixture: TInstallReentryFixture;
  lOuterError: string;
begin
  lFailures := TStringList.Create;
  try
    // The first adapter callout calls Uninstall, then the adapter raises, so the install body fails.
    lFixture := TInstallReentryFixture.Create(aOuter, 1, TInstallReentryAction.naUninstall,
      TInstallReentryDelivery.rdDirect, lFailures);
    try
      lFixture.fSerialization := True;
      lFixture.fRaiseAfterNested := True;
      lFixture.fSequence := lFixture.fSequence + ' raise-after-nested';
      lFixture.Run;
      lOuterError := lFixture.fOuterError;
      if not lFixture.fRaised then
      begin
        lFixture.Fail('the adapter did not raise');
      end;
    finally
      lFixture.Free;
    end;
    Assert.AreEqual(EReentryAdapterFailure.ClassName + ': ' + cReentryAdapterFailureMessage, lOuterError,
      'The outer install must re-raise the adapter exception.');
    // Run checked the fully uninstalled end state and that every framework object was released exactly once.
    Assert.AreEqual(0, lFailures.Count, lFailures.Text);
  finally
    lFailures.Free;
  end;
end;

function CreateReentryPanelForm(const aCaption: string): TForm;
var
  lPanel: TReentryPanel;
begin
  Result := TForm.Create(nil);
  Result.Caption := aCaption;
  lPanel := TReentryPanel.Create(Result);
  lPanel.Parent := Result;
end;

procedure TAccessibilityManagerTests.HaltDuringInstallCalloutExitsCleanly;
var
  lExitCode: DWORD;
  lForm: TForm;
  lPanel: TReentryPanel;
  lRegistry: IAccessibilityAdapterRegistry;
begin
  if ParamStr(1) = cHaltDuringInstallChild then
  begin
    SignalUiaChildProbeReady;
    // Halt runs unit finalization while Install(Application) is on the stack and never returns into it. Application
    // owns the form, so Vcl.Forms finalization destroys it and its marker after the Manager unit has finalized.
    lForm := TForm.Create(Application);
    lForm.Caption := 'Halt during install';
    lPanel := TReentryPanel.Create(lForm);
    lPanel.Parent := lForm;
    lRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
      RegisterReentryPanelAdapter]);
    gReentryAdapterObserver :=
      procedure
      begin
        Halt(cHaltDuringInstallExitCode);
      end;
    TAccessibilityManager.Install(Application, lRegistry);
    Exit;
  end;

  lExitCode := RunUiaChildProbe(cHaltDuringInstallChild, 'VCL shutdown probe');
  Assert.AreEqual<DWORD>(cHaltDuringInstallExitCode, lExitCode,
    'Halt from an install callout must exit with its own code, without a runtime error during finalization.');
end;

procedure TAccessibilityManagerTests.ApplicationScanInstallsFormShiftedByDestroyedForm;
var
  lApi: IManagerTestUiaApi;
  lCallouts: Integer;
  lFirst: TForm;
  lFirstInstalledAtCallout: Boolean;
  lLast: TForm;
  lPanelForm: TForm;
  lProvider: IRawElementProviderSimple;
  lRegistry: IAccessibilityAdapterRegistry;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
    RegisterReentryPanelAdapter]);
  // VCL appends forms to Screen.Forms in creation order: the scan reaches lFirst, then lPanelForm, then lLast.
  lFirst := TForm.Create(nil);
  lPanelForm := CreateReentryPanelForm('Scan reentry form');
  lLast := TForm.Create(nil);
  try
    lCallouts := 0;
    lFirstInstalledAtCallout := False;
    gReentryAdapterObserver :=
      procedure
      var
        lFirstProvider: IRawElementProviderSimple;
      begin
        Inc(lCallouts);
        if lCallouts = 1 then
        begin
          // Destroying an already scanned form shifts lLast onto the index the scan has just installed.
          lFirstInstalledAtCallout := TAccessibilityManagerInternals.TryGetInstalledFormProvider(lFirst,
            lFirstProvider);
          FreeAndNil(lFirst);
        end;
      end;
    TAccessibilityManager.Install(Application, lRegistry);
    gReentryAdapterObserver := nil;

    Assert.IsTrue(lCallouts > 0, 'The panel form install must call out.');
    Assert.IsTrue(lFirstInstalledAtCallout, 'The destroyed form must have been scanned before the callout.');
    Assert.IsNull(lFirst, 'The callout must have destroyed the first form.');
    Assert.IsTrue(TAccessibilityManagerInternals.ApplicationInstalled, 'The application must end installed.');
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lPanelForm, lProvider),
      'The form whose install called out must be installed.');
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lLast, lProvider),
      'The form shifted by the destruction must be installed by a later scan pass.');
  finally
    gReentryAdapterObserver := nil;
    TAccessibilityManager.Uninstall;
    lFirst.Free;
    lPanelForm.Free;
    lLast.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationScanTerminatesWhenCalloutsKeepCreatingForms;
const
  // Above the 30 forms the four bounded scan passes create (2 + 4 + 8 + 16), so reaching it means only this cap
  // stopped the scan. It stays low because every form owns a window in the test desktop's limited heap.
  cCreateCap = 100;
var
  i: Integer;
  lApi: IManagerTestUiaApi;
  lCalls: Integer;
  lCreated: TObjectList<TForm>;
  lFirstUninstalled: Integer;
  lProvider: IRawElementProviderSimple;
  lRegistry: IAccessibilityAdapterRegistry;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lRegistry := TAccessibilityAdapterRegistry.Compose([TAccessibilityVclAdapters.RegisterDefaultAdapters,
    RegisterReentryPanelAdapter]);
  lCreated := TObjectList<TForm>.Create(True);
  try
    lCreated.Add(CreateReentryPanelForm('Creating form 0'));
    lCalls := 0;
    // Every adapter callout creates another form whose install calls out again.
    gReentryAdapterObserver :=
      procedure
      begin
        Inc(lCalls);
        if lCreated.Count < cCreateCap then
        begin
          lCreated.Add(CreateReentryPanelForm('Creating form ' + IntToStr(lCreated.Count)));
        end;
      end;
    TAccessibilityManager.Install(Application, lRegistry);
    gReentryAdapterObserver := nil;

    // Defined end state: forms are installed in creation order; those created during the last bounded pass are
    // left uninstalled until they become active or a later install scans them.
    lFirstUninstalled := -1;
    for i := 0 to Pred(lCreated.Count) do
    begin
      if TAccessibilityManagerInternals.TryGetInstalledFormProvider(lCreated[i], lProvider) then
      begin
        Assert.AreEqual(-1, lFirstUninstalled, Format('Form %d is installed after the uninstalled form %d.',
          [i, lFirstUninstalled]));
      end else if lFirstUninstalled < 0 then
      begin
        lFirstUninstalled := i;
      end;
    end;
    System.Writeln(Format('SCAN_CREATING calls=%d created=%d first_uninstalled=%d', [lCalls, lCreated.Count,
      lFirstUninstalled]));
    Assert.IsTrue(lCreated.Count < cCreateCap, Format('The scan only stopped at the test cap (%d forms, %d calls).',
      [lCreated.Count, lCalls]));
    Assert.IsTrue(TAccessibilityManagerInternals.ApplicationInstalled, 'The application must end installed.');
    Assert.IsTrue(lFirstUninstalled > 0, 'The first form must be installed and the last pass must leave forms.');
    // Each panel form makes one adapter callout (single-scan install), so the four bounded passes install
    // 1 + 1 + 1 + 1 forms and the form created by the last pass stays uninstalled.
    Assert.AreEqual(4, lCalls, 'Adapter callouts');
    Assert.AreEqual(5, Integer(lCreated.Count), 'Forms created, including the first');
    Assert.AreEqual(4, lFirstUninstalled, 'Forms installed before the first uninstalled one');
  finally
    gReentryAdapterObserver := nil;
    TAccessibilityManager.Uninstall;
    lCreated.Free;
    ResetManager;
  end;
end;

type
  TActionPopupFocusProbe = class(TCustomActionPopupMenu)
  public
    destructor Destroy; override;
    procedure StartMenu;
  end;

destructor TActionPopupFocusProbe.Destroy;
begin
  if PopupStack <> nil then
  begin
    InMenuLoop := False;
    DoneMenuLoop;
  end;
  inherited Destroy;
end;

procedure TActionPopupFocusProbe.StartMenu;
begin
  RootMenu := Self;
  AutoFocus := False;
  InitMenuLoop;
end;

function CreateActionPopup(aForm: TForm; const aCaptions: array of string;
  aContextBar: Boolean = False; aShow: Boolean = False): TActionPopupFocusProbe;
var
  lAction: TAction;
  lBarItem: TActionBarItem;
  lCaption: string;
  lFileAction: TAction;
  lFileItem: TActionClientItem;
  lManager: TActionManager;
  lMenuBar: TActionMainMenuBar;
  lItems: TActionClients;
begin
  aForm.HandleNeeded;
  lManager := TActionManager.Create(aForm);
  lMenuBar := TActionMainMenuBar.Create(aForm);
  lMenuBar.Parent := aForm;
  lBarItem := lManager.ActionBars.Add;
  lBarItem.ActionBar := lMenuBar;
  lFileAction := TAction.Create(aForm);
  lFileAction.ActionList := lManager;
  lFileAction.Caption := '&File';
  lFileItem := lBarItem.Items.Add;
  lFileItem.Action := lFileAction;
  lItems := lFileItem.Items;
  if aContextBar then
  begin
    lItems.Add.Caption := 'Ordinary menu item';
    lItems := lFileItem.ContextItems;
  end;
  for lCaption in aCaptions do
  begin
    lAction := TAction.Create(aForm);
    lAction.ActionList := lManager;
    lAction.Caption := lCaption;
    lItems.Add.Action := lAction;
  end;
  lMenuBar.RecreateControls;
  Result := TActionPopupFocusProbe.Create(lMenuBar);
  if aShow then
  begin
    aForm.Show;
  end;
  Result.Parent := lMenuBar;
  Result.ContextBar := aContextBar;
  Result.ActionClient := lFileItem;
  Result.HandleNeeded;
  Result.Visible := aShow;
  Result.StartMenu;
end;

procedure TAccessibilityManagerTests.ApplicationInstallPublishesActionPopupSelectionThroughMsaa;
var
  lAccessible: IAccessible;
  lApi: IManagerTestUiaApi;
  lChild: OleVariant;
  lForm: TForm;
  lName: WideString;
  lPopup: TCustomActionPopupMenu;
  lRole: OleVariant;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lPopup := CreateActionPopup(lForm, ['&Open']);

    TAccessibilityManager.Install(Application);
    Assert.IsNotNull(lPopup.ActionControls[0]);
    lPopup.ActionControls[0].Selected := True;

    TThread.Sleep(100);
    Application.ProcessMessages;
    Assert.AreEqual(0, lWinEvents.Calls, 'The popup must not publish a second focus event.');
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lPopup.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    Assert.IsNotNull(lAccessible);
    lChild := CHILDID_SELF;
    Assert.AreEqual(S_OK, lAccessible.Get_accName(lChild, lName));
    Assert.AreEqual('Open', string(lName));
    Assert.AreEqual(S_OK, lAccessible.Get_accRole(lChild, lRole));
    Assert.AreEqual(ROLE_SYSTEM_MENUITEM, Integer(lRole));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

threadvar
  gActionPopupFocusHwnd: HWND;
  gActionPopupFocusIds: TList<Integer>;

procedure RecordActionPopupFocus(aHook: THandle; aEvent: DWORD; aHwnd: HWND; aObjectId, aChildId: Longint;
  aEventThread, aEventTime: DWORD); stdcall;
begin
  if (aHwnd = gActionPopupFocusHwnd) and (aObjectId = Longint(OBJID_CLIENT)) then
  begin
    gActionPopupFocusIds.Add(aChildId);
  end;
end;

procedure TAccessibilityManagerTests.ActionPopupMsaaQueriesUseVclChildIds;
var
  lAccessible: IAccessible;
  lChildCount: Integer;
  lForm: TForm;
  lName: WideString;
  lPopup: TCustomActionPopupMenu;
  lRole: OleVariant;
  lState: OleVariant;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lPopup := CreateActionPopup(lForm, ['&Open', '&Save', 'E&xit'], False, True);
    Assert.IsTrue(TakeForegroundForFixture(lForm.Handle), 'The popup owner must own the foreground.');
    Winapi.Windows.SetFocus(lForm.Handle);
    Assert.AreEqual<HWND>(lForm.Handle, GetActiveWindow, 'The popup owner must be active on this thread.');
    Assert.IsTrue(lPopup.Visible and lPopup.InMenuLoop, 'The popup must be open.');
    Assert.IsTrue((lPopup.PopupStack <> nil) and (lPopup.PopupStack.Peek = lPopup),
      'The popup must be the current menu.');
    lPopup.ActionControls[2].Enabled := False;
    TAccessibilityManager.Install(Application);
    lPopup.ActionControls[0].Selected := True;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lPopup.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));

    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(1, lName));
    Assert.AreEqual('Open', string(lName));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accChildCount(lChildCount));
    Assert.AreEqual(3, lChildCount);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accRole(1, lRole));
    Assert.AreEqual(ROLE_SYSTEM_MENUITEM, Integer(lRole));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accState(1, lState));
    Assert.AreEqual(STATE_SYSTEM_FOCUSABLE or STATE_SYSTEM_FOCUSED, Integer(lState));

    lPopup.ActionControls[1].Selected := True;
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(1, lName));
    Assert.AreEqual('Open', string(lName), 'The first child retains its own name after a selection move.');
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accState(1, lState));
    Assert.AreEqual(STATE_SYSTEM_FOCUSABLE, Integer(lState));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(2, lName));
    Assert.AreEqual('Save', string(lName));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accRole(2, lRole));
    Assert.AreEqual(ROLE_SYSTEM_MENUITEM, Integer(lRole));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accState(2, lState));
    Assert.AreEqual(STATE_SYSTEM_FOCUSABLE or STATE_SYSTEM_FOCUSED, Integer(lState));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(3, lName));
    Assert.AreEqual('Exit', string(lName));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accState(3, lState));
    Assert.AreEqual(STATE_SYSTEM_UNAVAILABLE or STATE_SYSTEM_FOCUSABLE, Integer(lState));
    Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accRole(4, lRole));

    TAccessibilityManager.Uninstall;
    Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, lAccessible.Get_accName(2, lName),
      'A retained MSAA object must lose access to the VCL items at uninstall.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ActionPopupMsaaMembersUseVclChildIds(const aMember: string);
var
  lAccessible: IAccessible;
  lChildObject: IDispatch;
  lForm: TForm;
  lItem: TCustomActionControl;
  lMessage: TMsg;
  lOrigin: TPoint;
  lPopup: TCustomActionPopupMenu;
  lSelfAction: WideString;
  lText: WideString;
  x, y, lWidth, lHeight: Integer;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lPopup := CreateActionPopup(lForm, ['&Open', '&Save', 'E&xit'], False,
      (aMember = 'DefaultAction') or (aMember = 'DoDefaultAction'));
    lPopup.ActionControls[0].Selected := True;
    TAccessibilityManager.Install(Application);
    lItem := lPopup.ActionControls[1];
    lItem.Selected := True;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lPopup.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    Assert.IsNotNull(lAccessible);

    if aMember = 'Location' then
    begin
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.accLocation(x, y, lWidth, lHeight, 1));
      lOrigin := lPopup.ActionControls[0].ClientToScreen(Point(0, 0));
      Assert.AreEqual(lOrigin.X, x);
      Assert.AreEqual(lOrigin.Y, y);
      Assert.AreEqual(lPopup.ActionControls[0].Width, lWidth);
      Assert.AreEqual(lPopup.ActionControls[0].Height, lHeight);
      Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.accLocation(x, y, lWidth, lHeight, 4));
    end else if aMember = 'Description' then
    begin
      Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accDescription(1, lText));
      Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accDescription(4, lText));
    end else if aMember = 'Help' then
    begin
      Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accHelp(1, lText));
      Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accHelp(4, lText));
    end else if aMember = 'Value' then
    begin
      Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accValue(1, lText));
      Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accValue(4, lText));
    end else if aMember = 'Select' then
    begin
      Assert.AreEqual<HRESULT>(DISP_E_MEMBERNOTFOUND, lAccessible.accSelect(SELFLAG_TAKEFOCUS, 1));
      Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.accSelect(SELFLAG_TAKEFOCUS, 4));
    end else if aMember = 'DefaultAction' then
    begin
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accDefaultAction(2, lText));
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accDefaultAction(CHILDID_SELF, lSelfAction));
      Assert.IsNotEmpty(string(lText));
      Assert.AreEqual(string(lSelfAction), string(lText));
      lItem.Enabled := False;
      Assert.AreEqual<HRESULT>(DISP_E_MEMBERNOTFOUND, lAccessible.Get_accDefaultAction(2, lText));
      Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accDefaultAction(4, lText));
    end else if aMember = 'DoDefaultAction' then
    begin
      Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.accDoDefaultAction(4));
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.accDoDefaultAction(1));
      Assert.IsTrue(PeekMessage(lMessage, lPopup.Handle, CM_ITEMKEYED, CM_ITEMKEYED, PM_REMOVE));
      Assert.AreEqual<LPARAM>(LPARAM(lPopup.ActionControls[0]), lMessage.LParam);
      Assert.AreEqual<HRESULT>(S_OK, lAccessible.accDoDefaultAction(CHILDID_SELF));
      Assert.IsTrue(PeekMessage(lMessage, lPopup.Handle, CM_ITEMKEYED, CM_ITEMKEYED, PM_REMOVE));
      Assert.AreEqual<LPARAM>(LPARAM(lPopup.ActionControls[0]), lMessage.LParam);
      lPopup.ActionControls[2].Enabled := False;
      Assert.AreEqual<HRESULT>(DISP_E_MEMBERNOTFOUND, lAccessible.accDoDefaultAction(3));
      Assert.IsFalse(PeekMessage(lMessage, lPopup.Handle, CM_ITEMKEYED, CM_ITEMKEYED, PM_REMOVE));
    end else if aMember = 'Child' then
    begin
      Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accChild(1, lChildObject));
      Assert.IsTrue(lChildObject = nil, 'An action control is represented by its simple child ID.');
      Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accChild(4, lChildObject));
    end else begin
      Assert.Fail('Unknown MSAA member: ' + aMember);
    end;
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ActionPopupMsaaUsesContextItems;
var
  lAccessible: IAccessible;
  lCount: Integer;
  lForm: TForm;
  lName: WideString;
  lPopup: TCustomActionPopupMenu;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lPopup := CreateActionPopup(lForm, ['Context first', 'Context second'], True);
    Assert.IsNotNull(lPopup.ActionControls[1]);
    TAccessibilityManager.Install(Application);
    lPopup.ActionControls[1].Selected := True;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lPopup.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    Assert.IsNotNull(lAccessible);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
    Assert.AreEqual('Context second', string(lName));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accChildCount(lCount));
    Assert.AreEqual(2, lCount);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(1, lName));
    Assert.AreEqual('Context first', string(lName));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(2, lName));
    Assert.AreEqual('Context second', string(lName));
    Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accName(3, lName));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ActionPopupMsaaValidatesNumericChildIds;
var
  lAccessible: IAccessible;
  lChild: OleVariant;
  lChildObject: IDispatch;
  lForm: TForm;
  lName: WideString;
  lPopup: TCustomActionPopupMenu;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lPopup := CreateActionPopup(lForm, ['&Open', '&Save', 'E&xit']);
    TAccessibilityManager.Install(Application);
    lPopup.ActionControls[0].Selected := True;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lPopup.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    lChild := VarAsType(2, varSmallint);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(lChild, lName));
    Assert.AreEqual('Save', string(lName));
    Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accChild(lChild, lChildObject));
    lChild := Double(2.0);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(lChild, lName));
    Assert.AreEqual('Save', string(lName));
    Assert.AreEqual<HRESULT>(S_FALSE, lAccessible.Get_accChild(lChild, lChildObject));
    lChild := Double(0.25);
    Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accName(lChild, lName));
    Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accChild(lChild, lChildObject));
    lChild := High(Int64);
    Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accName(lChild, lName));
    Assert.AreEqual<HRESULT>(E_INVALIDARG, lAccessible.Get_accChild(lChild, lChildObject));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ActionPopupMsaaDefaultActionAvailability(const aState, aExpectedAction: string);
var
  lAccessible: IAccessible;
  lActionText: WideString;
  lChildId: Integer;
  lContext: string;
  lDoResult: HRESULT;
  lForm: TForm;
  lGetResult: HRESULT;
  lItem: TCustomActionControl;
  lMessage: TMsg;
  lPopup: TCustomActionPopupMenu;
  lPosted: Boolean;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lPopup := CreateActionPopup(lForm, ['&Open', '&Save'], False, True);
    TAccessibilityManager.Install(Application);
    lItem := lPopup.ActionControls[0];
    lItem.Selected := True;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lPopup.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    if aState = 'Disabled' then
      lItem.Enabled := False
    else if aState = 'HiddenAction' then
      (lItem.Action as TAction).Visible := False
    else if aState = 'HiddenClient' then
      lItem.ActionClient.Visible := False
    else if aState = 'Separator' then
    begin
      lItem.ActionClient.Action := nil;
      lItem.ActionClient.Caption := '-';
      Assert.IsTrue(lItem.Separator);
    end else if aState = 'Submenu' then
    begin
      lItem.ActionClient.Items.Add.Caption := 'Nested item';
    end;
    Assert.IsTrue(lItem = lPopup.ActionControls[0], 'The VCL child ID must still resolve.');
    Assert.IsTrue(lItem.Selected, 'CHILDID_SELF must still resolve to the same item.');

    for lChildId := CHILDID_SELF to 1 do
    begin
      lContext := Format('%s, child ID %d', [aState, lChildId]);
      lGetResult := lAccessible.Get_accDefaultAction(lChildId, lActionText);
      lDoResult := lAccessible.accDoDefaultAction(lChildId);
      lPosted := PeekMessage(lMessage, lPopup.Handle, CM_ITEMKEYED, CM_ITEMKEYED, PM_REMOVE);
      if aExpectedAction = 'Unavailable' then
      begin
        Assert.AreEqual<HRESULT>(DISP_E_MEMBERNOTFOUND, lGetResult, lContext);
        Assert.AreEqual<HRESULT>(DISP_E_MEMBERNOTFOUND, lDoResult, lContext);
        Assert.IsEmpty(string(lActionText), lContext);
        Assert.IsFalse(lPosted, lContext);
      end else begin
        Assert.AreEqual<HRESULT>(S_OK, lGetResult, lContext);
        Assert.AreEqual(aExpectedAction, string(lActionText), lContext);
        Assert.AreEqual<HRESULT>(S_OK, lDoResult, lContext);
        Assert.IsTrue(lPosted, lContext);
        Assert.AreEqual<LPARAM>(LPARAM(lItem), lMessage.LParam, lContext);
      end;
    end;
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ActionPopupMsaaRejectsInvalidDoubleChildIds(const aInput: string);
var
  lAccessible: IAccessible;
  lChild: OleVariant;
  lChildObject: IDispatch;
  lChildResult: HRESULT;
  lForm: TForm;
  lMask: TArithmeticExceptionMask;
  lName: WideString;
  lNameResult: HRESULT;
  lPopup: TCustomActionPopupMenu;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lPopup := CreateActionPopup(lForm, ['&Open']);
    TAccessibilityManager.Install(Application);
    lPopup.ActionControls[0].Selected := True;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lPopup.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));

    if aInput = 'NaN' then
      lChild := Double(NaN)
    else if aInput = 'PositiveInfinity' then
      lChild := Double(Infinity)
    else if aInput = 'NegativeInfinity' then
      lChild := Double(NegInfinity)
    else if aInput = 'Fraction' then
      lChild := Double(0.25)
    else begin
      lChild := Double(High(Integer)) + 1.0;
    end;
    Assert.AreEqual<TVarType>(varDouble, VarType(lChild));

    lMask := GetExceptionMask;
    SetExceptionMask(lMask - [TArithmeticException.exInvalidOp]);
    try
      lNameResult := lAccessible.Get_accName(lChild, lName);
      lChildResult := lAccessible.Get_accChild(lChild, lChildObject);
    finally
      SetExceptionMask(lMask);
    end;
    Assert.AreEqual<HRESULT>(E_INVALIDARG, lNameResult);
    Assert.AreEqual<HRESULT>(E_INVALIDARG, lChildResult);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ActionMainMenuMsaaRefusesDefaultActionOnDisabledForm;
var
  lAccessible: IAccessible;
  lActionText: WideString;
  lChildId: Integer;
  lDoResult: HRESULT;
  lFixture: TActionMenuHookFixture;
  lGetResult: HRESULT;
  lMessage: TMsg;
  lPosted: Boolean;
begin
  lFixture := TActionMenuHookFixture.Create;
  try
    lFixture.fForm.Show;
    lFixture.fMenuBar.ActionControls[0].ActionClient.Items.Add.Caption := 'Nested item';
    lFixture.fMenuBar.ActionControls[0].Selected := True;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lFixture.fMenuBar.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accDefaultAction(CHILDID_SELF, lActionText));
    Assert.AreEqual('Open', string(lActionText));

    // VCL disables other top-level HWNDs this way when showing a modal form.
    Winapi.Windows.EnableWindow(lFixture.fForm.Handle, False);
    try
      Assert.IsFalse(IsWindowEnabled(lFixture.fForm.Handle));
      Assert.IsTrue(lFixture.fMenuBar.ActionControls[0].Enabled);
      for lChildId := CHILDID_SELF to 1 do
      begin
        lGetResult := lAccessible.Get_accDefaultAction(lChildId, lActionText);
        lDoResult := lAccessible.accDoDefaultAction(lChildId);
        lPosted := PeekMessage(lMessage, lFixture.fMenuBar.Handle, CM_ITEMKEYED, CM_ITEMKEYED, PM_REMOVE);
        Assert.AreEqual<HRESULT>(DISP_E_MEMBERNOTFOUND, lGetResult);
        Assert.AreEqual<HRESULT>(DISP_E_MEMBERNOTFOUND, lDoResult);
        Assert.IsFalse(lPosted);
      end;
    finally
      Winapi.Windows.EnableWindow(lFixture.fForm.Handle, True);
    end;
  finally
    lFixture.Free;
  end;
end;

type
  TActionMenuDefaultActionObservation = record
    GetResult: HRESULT;
    DoResult: HRESULT;
    ActionText: WideString;
    Posted: Boolean;
    MessageItem: LPARAM;
  end;

  TActionMenuDefaultActionProbe = class
  private
    fAccessible: IAccessible;
    fItem: TCustomActionControl;
    fFormHandle: HWND;
    fMenuHandle: HWND;
    fRootHandle: HWND;
    fModalObserved: Boolean;
    fRootDisabled: Boolean;
    fFormWindowEnabled: Boolean;
    fMenuVisible: Boolean;
    fExecutions: Integer;
    fObservations: array[CHILDID_SELF..1] of TActionMenuDefaultActionObservation;
    procedure ExecuteAction(aSender: TObject);
    procedure ReadActions(aDispatch: Boolean);
    procedure ReadActionsDuringModal(aSender: TObject);
    procedure AssertActions(const aContext: string; aReachable: Boolean);
  end;

procedure TActionMenuDefaultActionProbe.ExecuteAction(aSender: TObject);
begin
  Inc(fExecutions);
end;

procedure TActionMenuDefaultActionProbe.ReadActions(aDispatch: Boolean);
var
  lChildId: Integer;
  lMessage: TMsg;
  lObservation: ^TActionMenuDefaultActionObservation;
  lRemove: UINT;
begin
  if aDispatch then
    lRemove := PM_NOREMOVE
  else
    lRemove := PM_REMOVE;
  for lChildId := Low(fObservations) to High(fObservations) do
  begin
    fItem.Selected := True;
    lObservation := @fObservations[lChildId];
    lObservation.GetResult := fAccessible.Get_accDefaultAction(lChildId, lObservation.ActionText);
    lObservation.DoResult := fAccessible.accDoDefaultAction(lChildId);
    lObservation.Posted := PeekMessage(lMessage, fMenuHandle, CM_ITEMKEYED, CM_ITEMKEYED, lRemove);
    if lObservation.Posted then
    begin
      lObservation.MessageItem := lMessage.LParam;
      if aDispatch then
      begin
        // A fallback Escape bounds the VCL menu loop if it does not consume the command.
        PostMessage(fMenuHandle, WM_KEYDOWN, VK_ESCAPE, 0);
        (fItem.ActionBar as TCustomActionMenuBar).TrackMenu;
        PeekMessage(lMessage, fMenuHandle, WM_KEYDOWN, WM_KEYDOWN, PM_REMOVE);
      end;
    end;
  end;
end;

procedure TActionMenuDefaultActionProbe.ReadActionsDuringModal(aSender: TObject);
begin
  try
    fModalObserved := True;
    fRootDisabled := not IsWindowEnabled(fRootHandle);
    fFormWindowEnabled := IsWindowEnabled(fFormHandle);
    fMenuVisible := IsWindowVisible(fMenuHandle);
    ReadActions(False);
  finally
    PostMessage((aSender as TForm).Handle, WM_CLOSE, 0, 0);
  end;
end;

procedure TActionMenuDefaultActionProbe.AssertActions(const aContext: string; aReachable: Boolean);
var
  lChildId: Integer;
  lContext: string;
  lObservation: TActionMenuDefaultActionObservation;
begin
  for lChildId := Low(fObservations) to High(fObservations) do
  begin
    lObservation := fObservations[lChildId];
    lContext := Format('%s child ID %d: Get=$%.8x Do=$%.8x posted=%s executions=%d',
      [aContext, lChildId, Cardinal(lObservation.GetResult), Cardinal(lObservation.DoResult),
      BoolToStr(lObservation.Posted, True), fExecutions]);
    if aReachable then
    begin
      Assert.AreEqual<HRESULT>(S_OK, lObservation.GetResult, lContext);
      Assert.AreEqual('Execute', string(lObservation.ActionText), lContext);
      Assert.AreEqual<HRESULT>(S_OK, lObservation.DoResult, lContext);
      Assert.IsTrue(lObservation.Posted, lContext);
      Assert.AreEqual<LPARAM>(LPARAM(fItem), lObservation.MessageItem, lContext);
    end else begin
      Assert.AreEqual<HRESULT>(DISP_E_MEMBERNOTFOUND, lObservation.GetResult, lContext);
      Assert.AreEqual<HRESULT>(DISP_E_MEMBERNOTFOUND, lObservation.DoResult, lContext);
      Assert.IsEmpty(string(lObservation.ActionText), lContext);
      Assert.IsFalse(lObservation.Posted, lContext);
    end;
  end;
end;

procedure TAccessibilityManagerTests.ActionMainMenuMsaaDefaultActionRespectsReachability(const aLayout: string);
var
  lFixture: TActionMenuHookFixture;
  lHost: TForm;
  lModal: TForm;
  lProbe: TActionMenuDefaultActionProbe;
begin
  lHost := nil;
  lFixture := nil;
  lModal := nil;
  lProbe := TActionMenuDefaultActionProbe.Create;
  try
    if aLayout = 'MdiChild' then
    begin
      Application.CreateForm(TForm, lHost);
      lHost.FormStyle := fsMDIForm;
      lHost.Show;
    end else if (aLayout = 'ParentWindow') or (aLayout = 'DisabledChildWindow') then
    begin
      lHost := TForm.CreateNew(nil);
      lHost.Show;
    end;

    lFixture := TActionMenuHookFixture.Create(False);
    if aLayout = 'MdiChild' then
      lFixture.fForm.FormStyle := fsMDIChild
    else if lHost <> nil then
    begin
      lFixture.fForm.BorderStyle := bsNone;
      lFixture.fForm.ParentWindow := lHost.Handle;
      Assert.IsNull(lFixture.fForm.Parent, 'The hosted form must have only an HWND parent.');
    end;

    lFixture.fForm.Show;
    lFixture.Install;
    lProbe.fItem := lFixture.fMenuBar.ActionControls[0];
    (lProbe.fItem.Action as TAction).OnExecute := lProbe.ExecuteAction;
    lProbe.fItem.Selected := True;
    lProbe.fFormHandle := lFixture.fForm.Handle;
    lProbe.fMenuHandle := lFixture.fMenuBar.Handle;
    lProbe.fRootHandle := GetAncestor(lProbe.fMenuHandle, GA_ROOT);
    if lHost <> nil then
      Assert.AreEqual<HWND>(lHost.Handle, lProbe.fRootHandle)
    else
      Assert.AreEqual<HWND>(lProbe.fFormHandle, lProbe.fRootHandle);
    if aLayout = 'MdiChild' then
    begin
      Assert.AreEqual<HWND>(lHost.ClientHandle, GetParent(lProbe.fFormHandle));
    end;
    Assert.IsTrue(IsWindowVisible(lProbe.fMenuHandle));
    Assert.IsTrue(IsWindowEnabled(lProbe.fRootHandle));
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lProbe.fMenuHandle, OBJID_CLIENT,
      IID_IAccessible, lProbe.fAccessible));

    if aLayout = 'Reachable' then
      lProbe.ReadActions(True)
    else if aLayout = 'Hidden' then
    begin
      lFixture.fForm.Hide;
      Assert.IsFalse(IsWindowVisible(lProbe.fMenuHandle));
      lProbe.ReadActions(False);
    end else if aLayout = 'DisabledChildWindow' then
    begin
      Winapi.Windows.EnableWindow(lProbe.fFormHandle, False);
      try
        Assert.IsFalse(IsWindowEnabled(lProbe.fFormHandle));
        Assert.IsTrue(lFixture.fForm.Enabled);
        Assert.IsTrue(IsWindowEnabled(lProbe.fMenuHandle));
        Assert.IsTrue(IsWindowEnabled(lProbe.fRootHandle));
        lProbe.ReadActions(False);
      finally
        Winapi.Windows.EnableWindow(lProbe.fFormHandle, True);
      end;
    end else begin
      lModal := TForm.CreateNew(nil);
      lModal.OnShow := lProbe.ReadActionsDuringModal;
      lModal.ShowModal;
      Assert.IsTrue(lProbe.fModalObserved);
      Assert.IsTrue(lProbe.fRootDisabled, 'ShowModal must disable the menu window''s root.');
      Assert.AreEqual(lHost <> nil, lProbe.fFormWindowEnabled,
        'Only top-level windows are disabled by ShowModal.');
    end;

    lProbe.AssertActions(aLayout, aLayout = 'Reachable');
    if aLayout = 'Reachable' then
      Assert.AreEqual(2, lProbe.fExecutions)
    else
      Assert.AreEqual(0, lProbe.fExecutions);
  finally
    lModal.Free;
    lFixture.Free;
    lHost.Free;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.ActionPopupMsaaRefusesDefaultActionWhenUnreachable(const aState: string);
var
  lForm: TForm;
  lModal: TForm;
  lPopup: TCustomActionPopupMenu;
  lProbe: TActionMenuDefaultActionProbe;
begin
  ResetManager;
  lForm := TForm.CreateNew(nil);
  lProbe := nil;
  lModal := nil;
  try
    lProbe := TActionMenuDefaultActionProbe.Create;
    lPopup := CreateActionPopup(lForm, ['&Open'], False, True);
    TAccessibilityManager.Install(Application);
    lProbe.fItem := lPopup.ActionControls[0];
    (lProbe.fItem.Action as TAction).OnExecute := lProbe.ExecuteAction;
    lProbe.fItem.Selected := True;
    lProbe.fFormHandle := lForm.Handle;
    lProbe.fMenuHandle := lPopup.Handle;
    lProbe.fRootHandle := GetAncestor(lPopup.Handle, GA_ROOT);
    Assert.AreEqual<HWND>(lPopup.Handle, lProbe.fRootHandle);
    Assert.IsTrue(IsWindowVisible(lPopup.Handle));
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lPopup.Handle, OBJID_CLIENT,
      IID_IAccessible, lProbe.fAccessible));
    lProbe.ReadActions(False);
    lProbe.AssertActions('Open popup', True);

    if aState = 'Modal' then
    begin
      lModal := TForm.CreateNew(nil);
      lModal.OnShow := lProbe.ReadActionsDuringModal;
      lModal.ShowModal;
      Assert.IsTrue(lProbe.fModalObserved);
      Assert.IsFalse(lProbe.fFormWindowEnabled);
      Assert.IsTrue(lProbe.fRootDisabled or not lProbe.fMenuVisible,
        'ShowModal must make the popup window unreachable.');
    end else begin
      lPopup.CloseMenu;
      Assert.IsFalse(IsWindowVisible(lPopup.Handle));
      lProbe.ReadActions(False);
    end;
    lProbe.AssertActions(aState, False);
    Assert.AreEqual(0, lProbe.fExecutions);
  finally
    lModal.Free;
    lForm.Free;
    lProbe.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ActionPopupRaisesOneFocusEventPerItemMove;
const
  cItemOrder: array[0..4] of Integer = (0, 1, 2, 1, 0);
var
  lForm: TForm;
  lHook: THandle;
  lIndex: Integer;
  lPopup: TCustomActionPopupMenu;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lPopup := CreateActionPopup(lForm, ['&Open', '&Save', 'E&xit']);
    TAccessibilityManager.Install(Application);
    gActionPopupFocusIds := TList<Integer>.Create;
    try
      gActionPopupFocusHwnd := lPopup.Handle;
      lHook := SetWinEventHook(EVENT_OBJECT_FOCUS, EVENT_OBJECT_FOCUS, FindHInstance(@RecordActionPopupFocus),
        RecordActionPopupFocus, GetCurrentProcessId, GetCurrentThreadId, WINEVENT_INCONTEXT);
      Assert.IsTrue(lHook <> 0, 'The WinEvent recorder must be installed.');
      try
        for lIndex in cItemOrder do
        begin
          gActionPopupFocusIds.Clear;
          lPopup.ActionControls[lIndex].Selected := True;
          // Drain any delayed duplicate from the pre-fix 75 ms path.
          TThread.Sleep(100);
          Application.ProcessMessages;
          Assert.AreEqual<NativeInt>(1, gActionPopupFocusIds.Count, 'Only one popup focus event per VCL item move.');
          Assert.AreEqual(Succ(lIndex), gActionPopupFocusIds[0], 'VCL publishes ActionClient.Index + 1.');
        end;
      finally
        UnhookWinEvent(lHook);
      end;
    finally
      gActionPopupFocusHwnd := 0;
      FreeAndNil(gActionPopupFocusIds);
    end;
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallSkipsActionBarSelectionWhenNoUiaClients;
var
  lAccessible: IAccessible;
  lAction: TAction;
  lApi: IManagerTestUiaApi;
  lBarItem: TActionBarItem;
  lForm: TForm;
  lManager: TActionManager;
  lMenuBar: TActionMainMenuBar;
  lName: WideString;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(False);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lManager := TActionManager.Create(lForm);
    lMenuBar := TActionMainMenuBar.Create(lForm);
    lMenuBar.Parent := lForm;
    lBarItem := lManager.ActionBars.Add;
    lBarItem.ActionBar := lMenuBar;
    lAction := TAction.Create(lForm);
    lAction.ActionList := lManager;
    lAction.Caption := '&File';
    lBarItem.Items.Add.Action := lAction;
    lMenuBar.RecreateControls;
    lMenuBar.HandleNeeded;

    TAccessibilityManager.Install(Application);
    Assert.IsNotNull(lMenuBar.ActionControls[0]);
    lMenuBar.ActionControls[0].Selected := True;

    Assert.AreEqual(0, lApi.NotificationCalls);
    TThread.Sleep(100);
    Application.ProcessMessages;
    Assert.AreEqual(0, lWinEvents.Calls, 'The action bar must not publish a second focus event.');
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lMenuBar.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(1, lName));
    Assert.AreEqual('File', string(lName));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallAnnouncesParentlessActionBarThroughRootOwner;
var
  lAction: TAction;
  lApi: IManagerTestUiaApi;
  lBarItem: TActionBarItem;
  lForm: TForm;
  lManager: TActionManager;
  lMenuBar: TActionMainMenuBar;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.HandleNeeded;
    lManager := TActionManager.Create(lForm);
    lMenuBar := TActionMainMenuBar.Create(lForm);
    lMenuBar.ParentWindow := lForm.Handle;
    lBarItem := lManager.ActionBars.Add;
    lBarItem.ActionBar := lMenuBar;
    lAction := TAction.Create(lForm);
    lAction.ActionList := lManager;
    lAction.Caption := '&Open';
    lBarItem.Items.Add.Action := lAction;
    lMenuBar.RecreateControls;
    lMenuBar.HandleNeeded;

    TAccessibilityManager.Install(Application);
    Assert.IsNotNull(lMenuBar.ActionControls[0]);
    lMenuBar.ActionControls[0].Selected := True;

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Open', lApi.LastNotificationText);
    Assert.AreEqual(Integer(lForm.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
      lApi.LastNotificationProvider))));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

const
  cApplicationRunChildMissedForm = $01;
  cApplicationRunChildKeptForms = $02;
  cApplicationRunChildRaised = $04;
  cApplicationRunChildLeaked = $08;

procedure NoExitProcedure;
begin
  // Registered once to measure the size of one SysUtils exit procedure record; there is nothing to do at exit.
end;

function MeasureExitProcedureRecordBytes: Int64;
var
  lBefore: Int64;
begin
  lBefore := TAccessibilityLeakMonitor.AllocatedBytes;
  AddExitProc(NoExitProcedure);
  Result := TAccessibilityLeakMonitor.AllocatedBytes - lBefore;
end;

function RunApplicationRunScenario: Integer;
var
  lForm: TForm;
  lRecorder: IFormInstallRecorder;
begin
  // Application has no main form here, so TApplication.Run returns after AddExitProc instead of running a message loop.
  Result := 0;
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
  lForm := TForm.Create(nil);
  try
    TAccessibilityManager.Run(Application);

    if lRecorder.CountFor(lForm) <> 1 then
    begin
      Result := Result or cApplicationRunChildMissedForm;
    end;
    if TAccessibilityManagerInternals.InstalledFormCount <> 0 then
    begin
      Result := Result or cApplicationRunChildKeptForms;
    end;
  finally
    lForm.Free;
    ResetManager;
    TAccessibilityTestProcessState.ReleaseCaches;
  end;
end;

function RunApplicationRunChild: Integer;
var
  lBefore: Int64;
  lDelta: Int64;
  lExitProcedureBytes: Int64;
begin
  Result := 0;
  try
    // The first run loads the lazy RTL, VCL and framework state of this fresh process. The second run is measured:
    // TApplication.Run adds one exit procedure record per call (freed at process exit), so the heap may grow by exactly
    // that record and nothing else.
    Result := RunApplicationRunScenario;
    lExitProcedureBytes := MeasureExitProcedureRecordBytes;
    lBefore := TAccessibilityLeakMonitor.AllocatedBytes;
    Result := Result or RunApplicationRunScenario;
    lDelta := TAccessibilityLeakMonitor.AllocatedBytes - lBefore;
    System.Writeln(Format('APPLICATION_RUN_CHILD exitProcedureBytes=%d delta=%d', [lExitProcedureBytes, lDelta]));
    if lDelta <> lExitProcedureBytes then
    begin
      Result := Result or cApplicationRunChildLeaked;
    end;
  except
    on lError: Exception do
    begin
      OutputDebugString(PChar(lError.ClassName + ': ' + lError.Message));
      Result := Result or cApplicationRunChildRaised;
    end;
  end;
end;

function IsManagerShutdownChildSwitch(const aSwitch: string): Boolean;
begin
  Result := (aSwitch = cBareShutdownChild) or (aSwitch = cChainedShutdownChild) or
    (aSwitch = cPreFrameworkShutdownChild) or (aSwitch = cActiveFormDiscoveryShutdownChild);
end;

procedure StartManagerShutdownChild(const aSwitch: string);
var
  lManagerEventProbe: TManagerEventShutdownProbe;
  lPreFrameworkProbe: TPreFrameworkShutdownProbe;
begin
  if not IsManagerShutdownChildSwitch(aSwitch) then
  begin
    raise EArgumentException.CreateFmt('Unknown shutdown child switch: %s', [aSwitch]);
  end;
  ReadUiaChildProbeReadyArgument;
  SignalUiaChildProbeReady;
  // Application owns the probe and invokes it during Vcl.Forms finalization. The probe memory lives until then by
  // design, so this scenario runs outside DUnitX: its leak monitor would report the probe and set exit code 1.
  if (aSwitch = cBareShutdownChild) or (aSwitch = cChainedShutdownChild) then
  begin
    lManagerEventProbe := TManagerEventShutdownProbe.Create(Application);
    lManagerEventProbe.Install(aSwitch = cChainedShutdownChild);
  end else begin
    lPreFrameworkProbe := TPreFrameworkShutdownProbe.Create(Application);
    lPreFrameworkProbe.Install(aSwitch = cPreFrameworkShutdownChild);
  end;
end;

procedure TAccessibilityManagerTests.RunInstallsCurrentFormsAndUninstallsAfterApplicationRun;
const
  cDescription = 'Application.Run child';
  cTimeoutMs = 30000;
var
  lExitCode: DWORD;
  lProcess: THandle;
begin
  // TApplication.Run calls SysUtils.AddExitProc on every call, and the exit procedure record is freed only at process
  // exit. An application runs it once; the child process does the same, so the test process does not accumulate it.
  // The child checks its own heap (RunApplicationRunChild) because the leak monitor of this process cannot see it.
  lProcess := StartUiaChild(cApplicationRunChildSwitch, cDescription);
  try
    lExitCode := WaitForUiaChildExit(lProcess, GetTickCount64 + cTimeoutMs,
      'TAccessibilityManager.Run in a fresh process');
  finally
    StopUiaChild(lProcess, cDescription);
  end;

  Assert.AreEqual<DWORD>(0, lExitCode and cApplicationRunChildRaised, 'Run raised in the child.');
  Assert.AreEqual<DWORD>(0, lExitCode and cApplicationRunChildMissedForm, 'Run must install the forms that exist.');
  Assert.AreEqual<DWORD>(0, lExitCode and cApplicationRunChildKeptForms, 'Run must uninstall after Application.Run.');
  Assert.AreEqual<DWORD>(0, lExitCode and cApplicationRunChildLeaked,
    'TAccessibilityManager.Run must not leave heap memory behind beyond the Application.Run exit procedure record.');
  Assert.AreEqual<DWORD>(0, lExitCode, Format('The Application.Run child failed (exit code 0x%.8x).', [lExitCode]));
end;

procedure TAccessibilityManagerTests.RunUninstallsPartialApplicationInstallWhenInstallFails;
var
  lFirst: TForm;
  lRaised: Boolean;
  lRecorder: IFormInstallRecorder;
  lSecond: TForm;
begin
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
  lFirst := TForm.Create(nil);
  try
    lSecond := TForm.Create(nil);
    try
      TAccessibilityManager.Install(lFirst);
      lRecorder.FailNextInstall;
      lRaised := False;

      try
        TAccessibilityManager.Run(Application);
      except
        on EInvalidOperation do
        begin
          lRaised := True;
        end;
      end;

      Assert.IsTrue(lRaised, 'Run must preserve the install failure.');
      Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);
    finally
      lSecond.Free;
    end;
  finally
    lFirst.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.UninstallIsIdempotent;
var
  lForm: TForm;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
  lForm := TForm.Create(nil);
  try
    TAccessibilityManager.Install(Application);
    TAccessibilityManager.Uninstall;
    TAccessibilityManager.Uninstall;

    Assert.AreEqual(1, lRecorder.CountFor(lForm));
    Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationInstallSkipsInternalNoActiveForm;
var
  lInternalForm: TForm;
  lRealForm: TForm;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
  lInternalForm := TNoActiveForm.CreateNew(nil);
  try
    lRealForm := TForm.Create(nil);
    try
      TAccessibilityManager.Install(Application);

      Assert.AreEqual(0, lRecorder.CountFor(lInternalForm));
      Assert.AreEqual(1, lRecorder.CountFor(lRealForm));
    finally
      lRealForm.Free;
    end;
  finally
    lInternalForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallIsScopedAndIdempotent;
var
  lFirst: TForm;
  lRecorder: IFormInstallRecorder;
  lSecond: TForm;
begin
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
  lFirst := TForm.Create(nil);
  try
    lSecond := TForm.Create(nil);
    try
      TAccessibilityManager.Install(lFirst);
      TAccessibilityManager.Install(lFirst);

      Assert.AreEqual(1, lRecorder.CountFor(lFirst));
      Assert.AreEqual(0, lRecorder.CountFor(lSecond));
    finally
      lSecond.Free;
    end;
  finally
    lFirst.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormCaptionChangeUsesLiveNameWithoutSupplementalEvents;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean;
  lForm: TForm;
  lProvider: IRawElementProviderSimple;
  lValue: OleVariant;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.Caption := '&Paused tasks';
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lProvider));
    Assert.AreEqual('Paused tasks',
      ProviderStringProperty(FragmentFromSimple(lProvider), UIA_NamePropertyId));

    lForm.Caption := 'P&aused tasks';

    Assert.AreEqual('Paused tasks',
      ProviderStringProperty(FragmentFromSimple(lProvider), UIA_NamePropertyId));
    Assert.AreEqual(0, lApi.PropertyChangedCalls);
    Assert.AreEqual(0, lWinEvents.Calls);

    lForm.Caption := '&Running tasks';

    Assert.AreEqual('Running tasks',
      ProviderStringProperty(FragmentFromSimple(lProvider), UIA_NamePropertyId));
    Assert.AreEqual(0, lApi.PropertyChangedCalls);
    Assert.AreEqual(0, lWinEvents.Calls);
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(0, lApi.PropertyChangedCalls);
    Assert.AreEqual(0, lWinEvents.Calls);

    lForm.Caption := '&Running tasks';
    Assert.AreEqual(0, lApi.PropertyChangedCalls);
    Assert.AreEqual(0, lWinEvents.Calls);

    lForm.Caption := 'R&unning tasks';
    Assert.AreEqual('Running tasks',
      ProviderStringProperty(FragmentFromSimple(lProvider), UIA_NamePropertyId));
    Assert.AreEqual(0, lApi.PropertyChangedCalls);
    Assert.AreEqual(0, lWinEvents.Calls);

    TAccessibilityManager.Uninstall;
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    lForm.Caption := 'Stopped tasks';
    Assert.AreEqual(0, lApi.PropertyChangedCalls);
    Assert.AreEqual(0, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

function AllocatedFixtureWindowCount(const aControls: array of TWinControl): Integer;
var
  lControl: TWinControl;
begin
  Result := 0;
  for lControl in aControls do
  begin
    if lControl.HandleAllocated then
    begin
      Inc(Result);
    end;
  end;
end;

procedure TAccessibilityManagerTests.InstallLeavesUncreatedWindowsLazy(aAppWide, aLogging: Boolean);
var
  lActivePage: TTabSheet;
  lBefore: Integer;
  lChild: TLabel;
  lChildHook: TComponent;
  lEdit: TEdit;
  lForm: TForm;
  lFormHook: TComponent;
  lGrid: TStringGrid;
  lHiddenContainer: TWinControl;
  lInactiveEdit: TEdit;
  lInactivePage: TTabSheet;
  lLogFile: string;
  lLookup: IAccessibilityVclProviderLookup;
  lMemo: TMemo;
  lPages: TPageControl;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderSimple;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  lLogFile := '';
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lMemo := TMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.Visible := False;
    lMemo.Text := 'An unshown memo';
    lPages := TPageControl.Create(lForm);
    lPages.Parent := lForm;
    lActivePage := TTabSheet.Create(lForm);
    lActivePage.PageControl := lPages;
    lInactivePage := TTabSheet.Create(lForm);
    lInactivePage.PageControl := lPages;
    lPages.ActivePage := lActivePage;
    lInactiveEdit := TEdit.Create(lForm);
    lInactiveEdit.Parent := lInactivePage;
    lHiddenContainer := TWinControl.Create(lForm);
    lHiddenContainer.Visible := False;
    lHiddenContainer.Parent := lForm;
    lChild := TLabel.Create(lForm);
    lChild.Parent := lHiddenContainer;
    lChild.Caption := 'Hook-only child';

    lBefore := AllocatedFixtureWindowCount([lForm, lEdit, lGrid, lMemo, lPages, lActivePage, lInactivePage,
      lInactiveEdit, lHiddenContainer]);
    Assert.IsFalse(lMemo.HandleAllocated);
    Assert.IsFalse(lInactiveEdit.HandleAllocated);
    Assert.IsFalse(lHiddenContainer.HandleAllocated);
    if aLogging then
    begin
      lLogFile := TPath.GetTempFileName;
      TAccessibilityDiagnostics.Configure(lLogFile);
    end;
    if aAppWide then
    begin
      TAccessibilityManager.Install(Application);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;

    Assert.AreEqual(lBefore, AllocatedFixtureWindowCount([lForm, lEdit, lGrid, lMemo, lPages, lActivePage,
      lInactivePage, lInactiveEdit, lHiddenContainer]), 'Fixture HWNDs after install.');
    TAccessibilityManagerInternals.ReadInstalledWindowHooks(lForm, lHiddenContainer, lFormHook, lChildHook);
    Assert.IsNotNull(lFormHook);
    Assert.IsNotNull(lChildHook, 'The hidden container must exercise the hook-only path.');
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsFalse(lLookup.TryFindProviderForControl(lHiddenContainer, lProvider));
    Assert.IsFalse(lLookup.TryFindProviderForControl(lInactiveEdit, lProvider));
    if aLogging then
    begin
      TAccessibilityDiagnostics.Disable;
      Assert.IsTrue(TFile.ReadAllText(lLogFile).Contains('hwnd=0'), 'Logging must record the unallocated window.');
    end;
  finally
    TAccessibilityDiagnostics.Disable;
    lForm.Free;
    ResetManager;
    if lLogFile <> '' then
    begin
      TFile.Delete(lLogFile);
    end;
  end;
end;

procedure TAccessibilityManagerTests.HitTestPreservesUncreatedChildWindows(aMsaa: Boolean);
var
  lActivePage: TTabSheet;
  lBefore: Integer;
  lChild: TEdit;
  lForm: TForm;
  lHidden: TPanel;
  lInactive: TTabSheet;
  lInactiveChild: TEdit;
  lLookup: IAccessibilityVclProviderLookup;
  lPages: TPageControl;
  lPoint: TPoint;
  lRootProvider: IRawElementProviderSimple;
  lTarget: TButton;
  lTargetProvider: IRawElementProviderSimple;
begin
  ResetManager;
  lForm := TForm.CreateNew(nil);
  try
    lTarget := TButton.Create(lForm);
    lTarget.Parent := lForm;
    lTarget.Caption := 'Visible hit target';
    lPages := TPageControl.Create(lForm);
    lPages.Parent := lForm;
    lPages.Top := lTarget.Height;
    lActivePage := TTabSheet.Create(lForm);
    lActivePage.PageControl := lPages;
    lInactive := TTabSheet.Create(lForm);
    lInactive.PageControl := lPages;
    lPages.ActivePage := lActivePage;
    lInactiveChild := TEdit.Create(lForm);
    lInactiveChild.Parent := lInactive;
    lHidden := TPanel.Create(lForm);
    lHidden.Visible := False;
    lHidden.Parent := lForm;
    lChild := TEdit.Create(lForm);
    lChild.Parent := lHidden;
    lForm.Show;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(lTarget.HandleAllocated);
    Assert.IsFalse(lInactiveChild.HandleAllocated);
    Assert.IsFalse(lHidden.HandleAllocated);
    Assert.IsFalse(lChild.HandleAllocated);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lTarget, lTargetProvider));
    lPoint := lTarget.ClientToScreen(Point(4, 4));
    lBefore := AllocatedFixtureWindowCount([lForm, lTarget, lPages, lActivePage, lInactive, lInactiveChild,
      lHidden, lChild]);
    if aMsaa then
    begin
      var lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lRootProvider);
      Assert.AreEqual(lTarget.Caption, AccessibleName(AccessibleHitTestAt(lAccessible, lPoint)));
    end else begin
      var lRoot: IRawElementProviderFragmentRoot;
      Assert.IsTrue(Supports(lRootProvider, IRawElementProviderFragmentRoot, lRoot));
      var lTargetFragment: IRawElementProviderFragment;
      Assert.IsTrue(Supports(lTargetProvider, IRawElementProviderFragment, lTargetFragment));
      var lHit: IRawElementProviderFragment;
      Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
      Assert.IsTrue(lHit = lTargetFragment, 'UIA should return the same visible button provider.');
    end;
    Assert.AreEqual(lBefore, AllocatedFixtureWindowCount([lForm, lTarget, lPages, lActivePage, lInactive,
      lInactiveChild, lHidden, lChild]), 'Unchanged fixture HWND count after hit test.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

{$IFDEF WIN64}
// oleacc's own client proxy of the window, without the framework. A comctl32 5 tree view in a 64-bit process cannot
// hit-test its items (E_FAIL), so the descent there can only reach the items this proxy resolves.
function NativeProxyResolvesItems(aWindow: HWND; const aPoint: TPoint): Boolean;
var
  lHit: OleVariant;
  lNative: IAccessible;
  lNativePointer: Pointer;
begin
  lNativePointer := nil;
  Assert.AreEqual<HRESULT>(S_OK, CreateStdAccessibleObject(aWindow, Longint(OBJID_CLIENT), IAccessible,
    lNativePointer));
  Pointer(lNative) := lNativePointer;
  lHit := Unassigned;
  Result := lNative.accHitTest(aPoint.X, aPoint.Y, lHit) = S_OK;
end;
{$ENDIF}

// The form client's hit test returns the object of the native child window aExpectedWindow.
function HitTestNativeChildWindowObject(const aClient: IAccessible; const aPoint: TPoint;
  aExpectedWindow: HWND): IAccessible;
var
  lHit: OleVariant;
  lWindow: THandle;
begin
  lHit := Unassigned;
  Assert.AreEqual<HRESULT>(S_OK, aClient.accHitTest(aPoint.X, aPoint.Y, lHit));
  Assert.AreEqual(varDispatch, VarType(lHit), 'the form client should return the native child window object');
  Assert.IsTrue(Supports(IDispatch(TVarData(lHit).VDispatch), IAccessible, Result));
  lWindow := 0;
  Assert.AreEqual<HRESULT>(S_OK, WindowFromAccessibleObject(Result, lWindow));
  Assert.AreEqual<THandle>(aExpectedWindow, lWindow);
end;

// Descends like NVDA mouse tracking: accHitTest on each returned object until a simple child, whose name it returns.
function HitTestDescendantName(const aStart: IAccessible; const aPoint: TPoint): string;
var
  lCurrent: IAccessible;
  lDepth: Integer;
  lHit: OleVariant;
  lName: WideString;
  lNext: IAccessible;
begin
  lCurrent := aStart;
  for lDepth := 1 to 6 do
  begin
    lHit := Unassigned;
    Assert.AreEqual<HRESULT>(S_OK, lCurrent.accHitTest(aPoint.X, aPoint.Y, lHit),
      Format('hit test at depth %d (%d,%d) role %d', [lDepth, aPoint.X, aPoint.Y, AccessibleRole(lCurrent)]));
    if VarType(lHit) = varDispatch then
    begin
      Assert.IsTrue(Supports(IDispatch(TVarData(lHit).VDispatch), IAccessible, lNext));
      lCurrent := lNext;
      Continue;
    end;
    Assert.AreEqual(varInteger, VarType(lHit));
    lName := '';
    Assert.AreEqual<HRESULT>(S_OK, lCurrent.Get_accName(lHit, lName),
      Format('name of child %d at depth %d (%d,%d) role %d', [Integer(lHit), lDepth, aPoint.X, aPoint.Y,
      AccessibleRole(lCurrent)]));
    Exit(string(lName));
  end;
  Result := '';
  Assert.Fail('the hit test did not reach a simple child');
end;

// The form client's hit test keeps a point on the form surface on the form object itself.
procedure AssertHitTestReturnsFormSelf(const aClient: IAccessible; const aPoint: TPoint; const aMessage: string);
var
  lHit: OleVariant;
begin
  lHit := Unassigned;
  Assert.AreEqual<HRESULT>(S_OK, aClient.accHitTest(aPoint.X, aPoint.Y, lHit), aMessage);
  Assert.AreEqual(varInteger, VarType(lHit), aMessage);
  Assert.AreEqual(CHILDID_SELF, Integer(lHit), aMessage);
end;

var
  gEmulatedLogicalDpi: UINT = 96;
  gEmulatedPhysicalDpi: UINT = 96;
  // How the emulation converts the window's top-left: truncated, or rounded to the nearest pixel (half up).
  gEmulatedOriginRoundsDown: Boolean;

function EmulatedWindowDpi(aWindow: HWND; out aLogicalDpi, aPhysicalDpi: UINT): BOOL; stdcall;
begin
  aLogicalDpi := gEmulatedLogicalDpi;
  aPhysicalDpi := gEmulatedPhysicalDpi;
  Result := True;
end;

function TestFloorDiv(aNumerator: Int64; aDenominator: Int64): Integer;
begin
  if aNumerator >= 0 then
  begin
    Exit(Integer(aNumerator div aDenominator));
  end;
  Result := -Integer((-aNumerator + aDenominator - 1) div aDenominator);
end;

function TestCeilDiv(aNumerator: Int64; aDenominator: Int64): Integer;
begin
  Result := -TestFloorDiv(-aNumerator, aDenominator);
end;

// The emulated physical position of a window's top-left coordinate, scaled from the screen origin.
function EmulatedOriginCoordinate(aLogical: Integer): Integer;
begin
  if gEmulatedOriginRoundsDown then
  begin
    Exit(TestFloorDiv(Int64(aLogical) * gEmulatedPhysicalDpi, gEmulatedLogicalDpi));
  end;
  Result := TestFloorDiv(Int64(aLogical) * 2 * gEmulatedPhysicalDpi + gEmulatedLogicalDpi, 2 * gEmulatedLogicalDpi);
end;

function EmulatedRoot(aWindow: HWND): HWND;
begin
  Result := GetAncestor(aWindow, GA_ROOT);
  if Result = 0 then
  begin
    Result := aWindow;
  end;
end;

// Emulates LogicalToPhysicalPointForPerMonitorDPI for a DPI-unaware window on a monitor at gEmulatedPhysicalDpi:
// DWM scales the window from its converted top-left, and a point outside the window rect fails.
function EmulateWindowScale(aWindow: HWND; var aPoint: TPoint): BOOL; stdcall;
var
  lRect: TRect;
begin
  if not Winapi.Windows.GetWindowRect(EmulatedRoot(aWindow), lRect) or not lRect.Contains(aPoint) then
  begin
    Exit(False);
  end;
  aPoint := Point(
    EmulatedOriginCoordinate(lRect.Left) + TestFloorDiv(Int64(aPoint.X - lRect.Left) * 2 * gEmulatedPhysicalDpi +
      gEmulatedLogicalDpi, 2 * gEmulatedLogicalDpi),
    EmulatedOriginCoordinate(lRect.Top) + TestFloorDiv(Int64(aPoint.Y - lRect.Top) * 2 * gEmulatedPhysicalDpi +
      gEmulatedLogicalDpi, 2 * gEmulatedLogicalDpi));
  Result := True;
end;

// Emulates a DPI-unaware process on a 200% display everywhere on the screen: physical coordinates are twice the
// logical ones, also outside the window.
function EmulateDoubleScreenScale(aWindow: HWND; var aPoint: TPoint): BOOL; stdcall;
begin
  aPoint := Point(aPoint.X * 2, aPoint.Y * 2);
  Result := True;
end;

function DoubledPoint(const aPoint: TPoint): TPoint;
begin
  Result := Point(aPoint.X * 2, aPoint.Y * 2);
end;

procedure BeginEmulatedScale(aScalePercent: Integer; aOriginRoundsDown: Boolean;
  aConversion: TAccessibilityMsaaPointConversion = nil);
begin
  gEmulatedLogicalDpi := 96;
  gEmulatedPhysicalDpi := UINT(96 * aScalePercent div 100);
  gEmulatedOriginRoundsDown := aOriginRoundsDown;
  if not Assigned(aConversion) then
  begin
    aConversion := EmulateWindowScale;
  end;
  TAccessibilityMsaaInternals.SetWindowDpiQuery(EmulatedWindowDpi);
  TAccessibilityMsaaInternals.SetLogicalToPhysicalPoint(aConversion);
end;

procedure EndEmulatedScale;
begin
  TAccessibilityMsaaInternals.SetLogicalToPhysicalPoint(nil);
  TAccessibilityMsaaInternals.SetWindowDpiQuery(nil);
  gEmulatedLogicalDpi := 96;
  gEmulatedPhysicalDpi := 96;
  gEmulatedOriginRoundsDown := False;
end;

type
  // The expected physical pixel grid of one window at the emulated scale, computed independently of the framework:
  // logical pixel X covers the physical pixels p with floor((p - PhysicalOrigin) * 96 / dpi) = X - LogicalOrigin.
  TEmulatedPixelGrid = record
    LogicalOrigin: TPoint;
    PhysicalOrigin: TPoint;
    class function ForWindow(aWindow: HWND): TEmulatedPixelGrid; static;
    // The first physical pixel of the logical pixel at aLogical.
    function FirstPixel(const aLogical: TPoint): TPoint;
    // accLocation's rectangle: near edges floored, far edges rounded up.
    function PhysicalRect(const aLogical: TRect): TRect;
  end;

class function TEmulatedPixelGrid.ForWindow(aWindow: HWND): TEmulatedPixelGrid;
var
  lRect: TRect;
begin
  Assert.IsTrue(Winapi.Windows.GetWindowRect(aWindow, lRect));
  Result.LogicalOrigin := lRect.TopLeft;
  Result.PhysicalOrigin := Point(EmulatedOriginCoordinate(lRect.Left), EmulatedOriginCoordinate(lRect.Top));
end;

function TEmulatedPixelGrid.FirstPixel(const aLogical: TPoint): TPoint;
begin
  Result.X := PhysicalOrigin.X + TestCeilDiv(Int64(aLogical.X - LogicalOrigin.X) * gEmulatedPhysicalDpi,
    gEmulatedLogicalDpi);
  Result.Y := PhysicalOrigin.Y + TestCeilDiv(Int64(aLogical.Y - LogicalOrigin.Y) * gEmulatedPhysicalDpi,
    gEmulatedLogicalDpi);
end;

function TEmulatedPixelGrid.PhysicalRect(const aLogical: TRect): TRect;
begin
  Result.Left := PhysicalOrigin.X + TestFloorDiv(Int64(aLogical.Left - LogicalOrigin.X) * gEmulatedPhysicalDpi,
    gEmulatedLogicalDpi);
  Result.Top := PhysicalOrigin.Y + TestFloorDiv(Int64(aLogical.Top - LogicalOrigin.Y) * gEmulatedPhysicalDpi,
    gEmulatedLogicalDpi);
  Result.Right := PhysicalOrigin.X + TestCeilDiv(Int64(aLogical.Right - LogicalOrigin.X) * gEmulatedPhysicalDpi,
    gEmulatedLogicalDpi);
  Result.Bottom := PhysicalOrigin.Y + TestCeilDiv(Int64(aLogical.Bottom - LogicalOrigin.Y) * gEmulatedPhysicalDpi,
    gEmulatedLogicalDpi);
end;

// The hit element's name; a hit on the form client itself (VT_I4 child id) or no hit yields a marker.
function AccessibleHitName(const aClient: IAccessible; const aPoint: TPoint): string;
var
  lHit: OleVariant;
begin
  lHit := Unassigned;
  if aClient.accHitTest(aPoint.X, aPoint.Y, lHit) <> S_OK then
  begin
    Exit('<no hit>');
  end;
  if VarType(lHit) <> varDispatch then
  begin
    Exit(Format('<child %s>', [VarToStr(lHit)]));
  end;
  Result := AccessibleName(IDispatch(TVarData(lHit).VDispatch) as IAccessible);
end;

// The first and last physical pixel of aControl on each edge hit aControl, the next pixel past the right and bottom
// edge hits the neighbour there, and accLocation reports exactly aGrid's rectangle of the control.
procedure AssertControlPixelBoundaries(const aClient: IAccessible; const aGrid: TEmulatedPixelGrid; aControl: TControl;
  const aCaption: string; const aRightNeighbour, aLowerNeighbour, aContext: string);
var
  lCenter: TPoint;
  lContext: string;
  lEnd: TPoint;
  lFirst: TPoint;
  lHeight: Integer;
  lLeft: Integer;
  lLogical: TRect;
  lTarget: IAccessible;
  lTop: Integer;
  lWidth: Integer;
begin
  lLogical := TRect.Create(aControl.ClientToScreen(Point(0, 0)), aControl.Width, aControl.Height);
  lFirst := aGrid.FirstPixel(lLogical.TopLeft);
  lEnd := aGrid.FirstPixel(lLogical.BottomRight);
  lCenter := aGrid.FirstPixel(lLogical.CenterPoint);
  lContext := Format('%s %s, logical %d,%d-%d,%d, physical pixels %d,%d-%d,%d: ', [aCaption, aContext,
    lLogical.Left, lLogical.Top, lLogical.Right, lLogical.Bottom, lFirst.X, lFirst.Y, lEnd.X - 1, lEnd.Y - 1]);

  Assert.AreEqual(aCaption, AccessibleHitName(aClient, Point(lFirst.X, lCenter.Y)),
    lContext + 'the first physical pixel inside the left edge');
  Assert.AreEqual(aCaption, AccessibleHitName(aClient, Point(lEnd.X - 1, lCenter.Y)),
    lContext + 'the last physical pixel inside the right edge');
  if aRightNeighbour <> '' then
  begin
    Assert.AreEqual(aRightNeighbour, AccessibleHitName(aClient, Point(lEnd.X, lCenter.Y)),
      lContext + 'the first physical pixel of the right neighbour');
  end;
  Assert.AreEqual(aCaption, AccessibleHitName(aClient, Point(lCenter.X, lFirst.Y)),
    lContext + 'the first physical pixel inside the top edge');
  Assert.AreEqual(aCaption, AccessibleHitName(aClient, Point(lCenter.X, lEnd.Y - 1)),
    lContext + 'the last physical pixel inside the bottom edge');
  if aLowerNeighbour <> '' then
  begin
    Assert.AreEqual(aLowerNeighbour, AccessibleHitName(aClient, Point(lCenter.X, lEnd.Y)),
      lContext + 'the first physical pixel of the lower neighbour');
  end;

  lTarget := AccessibleHitTestAt(aClient, Point(lEnd.X - 1, lEnd.Y - 1));
  Assert.AreEqual(aCaption, AccessibleName(lTarget), lContext + 'the last physical pixel of the bottom-right corner');
  Assert.AreEqual<HRESULT>(S_OK, lTarget.accLocation(lLeft, lTop, lWidth, lHeight, CHILDID_SELF));
  Assert.AreEqual(aGrid.PhysicalRect(lLogical), TRect.Create(Point(lLeft, lTop), lWidth, lHeight),
    lContext + 'accLocation');
end;

// At the emulated 200% scale the form client receives physical points and reports physical rectangles. The native
// child window objects are oleacc's own proxies, which the emulation cannot scale, so their descent uses aLogical.
procedure AssertScaledMsaaHitTestAndLocation(const aClient: IAccessible; aButton: TButton; aTreeView: TTreeView;
  const aTreeItemPoint: TPoint; aTreeItemsResolve: Boolean; aListView: TListView; const aListItemPoint: TPoint;
  aConversion: TAccessibilityMsaaPointConversion);
var
  lButtonObject: IAccessible;
  lButtonRect: TRect;
  lHeight: Integer;
  lLeft: Integer;
  lTop: Integer;
  lTreeObject: IAccessible;
  lWidth: Integer;
begin
  BeginEmulatedScale(200, False, aConversion);
  try
    lTreeObject := HitTestNativeChildWindowObject(aClient, DoubledPoint(aTreeItemPoint), aTreeView.Handle);
    if aTreeItemsResolve then
    begin
      Assert.AreEqual('Logistics', HitTestDescendantName(lTreeObject, aTreeItemPoint));
    end;
    Assert.AreEqual('INV-2026-01', HitTestDescendantName(HitTestNativeChildWindowObject(aClient,
      DoubledPoint(aListItemPoint), aListView.Handle), aListItemPoint));

    lButtonRect := TRect.Create(aButton.ClientToScreen(Point(0, 0)), aButton.Width, aButton.Height);
    lButtonObject := AccessibleHitTestAt(aClient, DoubledPoint(lButtonRect.CenterPoint));
    Assert.AreEqual(aButton.Caption, AccessibleName(lButtonObject), 'a physical point over a framework control');
    Assert.AreEqual<HRESULT>(S_OK, lButtonObject.accLocation(lLeft, lTop, lWidth, lHeight, CHILDID_SELF));
    Assert.AreEqual(TRect.Create(DoubledPoint(lButtonRect.TopLeft), DoubledPoint(lButtonRect.BottomRight)),
      TRect.Create(Point(lLeft, lTop), lWidth, lHeight), 'accLocation reports the physical rectangle');
  finally
    EndEmulatedScale;
  end;
end;

procedure TAccessibilityManagerTests.MsaaHitTestDescendsIntoNativeChildWindows(aUiaRootFirst: Boolean);
var
  lActivePage: TTabSheet;
  lApi: IManagerTestUiaApi;
  lBefore: Integer;
  lButton: TButton;
  lClient: IAccessible;
  lFixture: TArray<TWinControl>;
  lForm: TForm;
  lHidden: TPanel;
  lHiddenEdit: TEdit;
  lInactive: TTabSheet;
  lInactiveEdit: TEdit;
  lLabelRect: TRect;
  lListItem: TListItem;
  lListView: TListView;
  lNode: TTreeNode;
  lPages: TPageControl;
  lPoint: TPoint;
  lTreeItemPoint: TPoint;
  lTreeItemsResolve: Boolean;
  lTreeObject: IAccessible;
  lTreeSubItemPoint: TPoint;
  lTreeView: TTreeView;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.CreateNew(nil);
  try
    lForm.SetBounds(100, 100, 520, 360);
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Caption := 'Framework button';
    lTreeView := TTreeView.Create(lForm);
    lTreeView.Parent := lForm;
    lTreeView.SetBounds(8, 40, 200, 120);
    lNode := lTreeView.Items.Add(nil, 'Logistics');
    lTreeView.Items.AddChild(lNode, 'Warehouse A');
    lNode.Expand(False);
    lListView := TListView.Create(lForm);
    lListView.Parent := lForm;
    lListView.SetBounds(220, 40, 280, 120);
    lListView.ViewStyle := vsReport;
    lListView.Columns.Add.Caption := 'Invoice';
    lListView.Columns[0].Width := 160;
    lListView.Items.Add.Caption := 'INV-2026-01';
    lListView.Items.Add.Caption := 'INV-2026-02';
    lPages := TPageControl.Create(lForm);
    lPages.Parent := lForm;
    lPages.SetBounds(8, 180, 200, 100);
    lActivePage := TTabSheet.Create(lForm);
    lActivePage.PageControl := lPages;
    lInactive := TTabSheet.Create(lForm);
    lInactive.PageControl := lPages;
    lPages.ActivePage := lActivePage;
    lInactiveEdit := TEdit.Create(lForm);
    lInactiveEdit.Parent := lInactive;
    lHidden := TPanel.Create(lForm);
    lHidden.Visible := False;
    lHidden.Parent := lForm;
    lHidden.SetBounds(260, 200, 200, 80);
    lHiddenEdit := TEdit.Create(lForm);
    lHiddenEdit.Parent := lHidden;
    lForm.Show;
    Assert.IsTrue(IsWindowVisible(lForm.Handle),
      'This test requires the interactive desktop: oleacc skips the child windows of an invisible form');
    TAccessibilityManager.Install(lForm);
    if aUiaRootFirst then
    begin
      Assert.AreEqual<LRESULT>(2468, lForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
        'A UI Automation client should receive the framework form root first.');
    end;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lForm.Handle, DWORD(OBJID_CLIENT), IID_IAccessible,
      lClient));
    Assert.IsFalse(lInactiveEdit.HandleAllocated);
    Assert.IsFalse(lHidden.HandleAllocated);
    Assert.IsFalse(lHiddenEdit.HandleAllocated);
    lFixture := [lForm, lButton, lTreeView, lListView, lPages, lActivePage, lInactive, lInactiveEdit, lHidden,
      lHiddenEdit];
    lBefore := AllocatedFixtureWindowCount(lFixture);

    Assert.AreEqual(lButton.Caption, AccessibleName(AccessibleHitTestAt(lClient,
      lButton.ClientToScreen(Point(4, 4)))), 'framework-owned controls keep their framework hit result');
    AssertHitTestReturnsFormSelf(lClient, lForm.ClientToScreen(Point(lForm.ClientWidth - 8, 20)),
      'an empty point on the form surface');
    AssertHitTestReturnsFormSelf(lClient, lForm.ClientToScreen(lHidden.BoundsRect.CenterPoint),
      'a point over a hidden control');

    lTreeItemPoint := lTreeView.ClientToScreen(lNode.DisplayRect(True).CenterPoint);
    lTreeSubItemPoint := lTreeView.ClientToScreen(lNode.getFirstChild.DisplayRect(True).CenterPoint);
    lTreeObject := HitTestNativeChildWindowObject(lClient, lTreeItemPoint, lTreeView.Handle);
    {$IFDEF WIN64}
    // Native limit, also without the framework: see NativeProxyResolvesItems. The window object is asserted above.
    lTreeItemsResolve := NativeProxyResolvesItems(lTreeView.Handle, lTreeItemPoint);
    {$ELSE}
    lTreeItemsResolve := True;
    {$ENDIF}
    if lTreeItemsResolve then
    begin
      Assert.AreEqual('Logistics', HitTestDescendantName(lTreeObject, lTreeItemPoint));
      Assert.AreEqual('Warehouse A', HitTestDescendantName(HitTestNativeChildWindowObject(lClient,
        lTreeSubItemPoint, lTreeView.Handle), lTreeSubItemPoint));
    end;
    lListItem := lListView.Items[0];
    // Report view hit tests only the item text, so aim at its start rather than the column center.
    lLabelRect := lListItem.DisplayRect(drLabel);
    lPoint := lListView.ClientToScreen(Point(lLabelRect.Left + 4, lLabelRect.CenterPoint.Y));
    Assert.AreEqual('INV-2026-01', HitTestDescendantName(HitTestNativeChildWindowObject(lClient, lPoint,
      lListView.Handle), lPoint));
    // oleacc's standard client proxy also returns disabled child windows; the framework's hit test keeps that.
    lListView.Enabled := False;
    try
      HitTestNativeChildWindowObject(lClient, lPoint, lListView.Handle);
    finally
      lListView.Enabled := True;
    end;
    AssertScaledMsaaHitTestAndLocation(lClient, lButton, lTreeView, lTreeItemPoint, lTreeItemsResolve, lListView,
      lPoint, EmulateDoubleScreenScale);
    AssertScaledMsaaHitTestAndLocation(lClient, lButton, lTreeView, lTreeItemPoint, lTreeItemsResolve, lListView,
      lPoint, EmulateWindowScale);

    Assert.AreEqual(lBefore, AllocatedFixtureWindowCount(lFixture), 'Unchanged fixture HWND count after hit test.');
    Assert.IsFalse(lInactiveEdit.HandleAllocated);
    Assert.IsFalse(lHiddenEdit.HandleAllocated);
  finally
    lTreeObject := nil;
    lClient := nil;
    lForm.Free;
    ResetManager;
  end;
end;

// At 200% a control with exclusive logical right edge R covers physical pixels up to 2R - 1. Each of those physical
// pixels must map to a logical point inside the control, not round up to the neighbour's first logical pixel.
procedure TAccessibilityManagerTests.MsaaScaledHitTestKeepsLastPhysicalPixelInsideControl(aUiaRootFirst: Boolean);
var
  lApi: IManagerTestUiaApi;
  lBelow: TButton;
  lBounds: TRect;
  lClient: IAccessible;
  lForm: TForm;
  lHeight: Integer;
  lLeft: Integer;
  lLeftButton: TButton;
  lRightButton: TButton;
  lTarget: IAccessible;
  lTop: Integer;
  lWidth: Integer;

  function CreateButton(const aCaption: string; aLeft, aTop: Integer): TButton;
  begin
    Result := TButton.Create(lForm);
    Result.Parent := lForm;
    Result.Caption := aCaption;
    Result.SetBounds(aLeft, aTop, 100, 30);
  end;

begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.CreateNew(nil);
  try
    lForm.SetBounds(100, 100, 320, 200);
    lLeftButton := CreateButton('Left button', 8, 8);
    lRightButton := CreateButton('Right button', 108, 8);
    lBelow := CreateButton('Lower button', 8, 38);
    lForm.Show;
    Assert.IsTrue(IsWindowVisible(lForm.Handle), 'This test requires a visible form');
    TAccessibilityManager.Install(lForm);
    if aUiaRootFirst then
    begin
      Assert.AreEqual<LRESULT>(2468, lForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
        'A UI Automation client should receive the framework form root first.');
    end;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lForm.Handle, DWORD(OBJID_CLIENT), IID_IAccessible,
      lClient));
    lBounds := TRect.Create(lLeftButton.ClientToScreen(Point(0, 0)), lLeftButton.Width, lLeftButton.Height);

    BeginEmulatedScale(200, False);
    try
      Assert.AreEqual(lLeftButton.Caption, AccessibleName(AccessibleHitTestAt(lClient,
        Point(2 * lBounds.Right - 1, 2 * lBounds.CenterPoint.Y))), 'the last physical pixel inside the right edge');
      Assert.AreEqual(lRightButton.Caption, AccessibleName(AccessibleHitTestAt(lClient,
        Point(2 * lBounds.Right, 2 * lBounds.CenterPoint.Y))), 'the first physical pixel of the right neighbour');
      Assert.AreEqual(lLeftButton.Caption, AccessibleName(AccessibleHitTestAt(lClient,
        Point(2 * lBounds.CenterPoint.X, 2 * lBounds.Bottom - 1))), 'the last physical pixel inside the bottom edge');
      Assert.AreEqual(lBelow.Caption, AccessibleName(AccessibleHitTestAt(lClient,
        Point(2 * lBounds.CenterPoint.X, 2 * lBounds.Bottom))), 'the first physical pixel of the lower neighbour');

      lTarget := AccessibleHitTestAt(lClient, Point(2 * lBounds.Right - 1, 2 * lBounds.Bottom - 1));
      Assert.AreEqual(lLeftButton.Caption, AccessibleName(lTarget), 'the last physical pixel of the bottom-right corner');
      Assert.AreEqual<HRESULT>(S_OK, lTarget.accLocation(lLeft, lTop, lWidth, lHeight, CHILDID_SELF));
      Assert.AreEqual(TRect.Create(DoubledPoint(lBounds.TopLeft), DoubledPoint(lBounds.BottomRight)),
        TRect.Create(Point(lLeft, lTop), lWidth, lHeight), 'accLocation still covers the whole physical rectangle');
    finally
      EndEmulatedScale;
    end;
  finally
    lTarget := nil;
    lClient := nil;
    lForm.Free;
    ResetManager;
  end;
end;

// A DPI-unaware window is scaled by DWM from its own top-left, so each logical pixel covers the physical pixels of
// the window's grid (floor((p - origin) * 96 / dpi)). Abutting buttons of different widths put their edges at every
// phase of that grid; each first and last physical pixel must hit its own button, the next pixel the neighbour, and
// accLocation must report the rectangle with floored near and rounded-up far edges. The form has a frame, so the
// grid starts at the window's top-left, not at the client origin; the negative position covers floor division.
procedure TAccessibilityManagerTests.MsaaScaledHitTestAndLocationFollowWindowPixelGrid(aScalePercent, aFormLeft,
  aFormTop: Integer; aUiaRootFirst: Boolean);
const
  cRowLeft = 7;
  cRowTop = 9;
  cRowHeight = 31;
  cWidths: array[0..3] of Integer = (33, 34, 35, 36);
var
  lApi: IManagerTestUiaApi;
  lButtons: array[0..3] of TButton;
  lClient: IAccessible;
  lForm: TForm;
  lGrid: TEmulatedPixelGrid;
  lIndex: Integer;
  lLower: TButton;
  lRightNeighbour: string;
  lX: Integer;

  function CreateButton(const aCaption: string; aLeft, aTop, aWidth, aHeight: Integer): TButton;
  begin
    Result := TButton.Create(lForm);
    Result.Parent := lForm;
    Result.Caption := aCaption;
    Result.SetBounds(aLeft, aTop, aWidth, aHeight);
  end;

begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.CreateNew(nil);
  try
    lForm.Position := poDesigned;
    lForm.SetBounds(aFormLeft, aFormTop, 320, 200);
    lX := cRowLeft;
    for lIndex := Low(lButtons) to High(lButtons) do
    begin
      lButtons[lIndex] := CreateButton('Button ' + IntToStr(lIndex), lX, cRowTop, cWidths[lIndex], cRowHeight);
      Inc(lX, cWidths[lIndex]);
    end;
    lLower := CreateButton('Lower button', cRowLeft, cRowTop + cRowHeight, lX - cRowLeft, 30);
    lForm.Show;
    Assert.IsTrue(IsWindowVisible(lForm.Handle), 'This test requires a visible form');
    Assert.IsTrue(Point(aFormLeft, aFormTop) = lForm.BoundsRect.TopLeft,
      Format('the form keeps its position, got %d,%d', [lForm.Left, lForm.Top]));
    TAccessibilityManager.Install(lForm);
    if aUiaRootFirst then
    begin
      Assert.AreEqual<LRESULT>(2468, lForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
        'A UI Automation client should receive the framework form root first.');
    end;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lForm.Handle, DWORD(OBJID_CLIENT), IID_IAccessible,
      lClient));

    BeginEmulatedScale(aScalePercent, False);
    try
      lGrid := TEmulatedPixelGrid.ForWindow(lForm.Handle);
      for lIndex := Low(lButtons) to High(lButtons) do
      begin
        if lIndex < High(lButtons) then
        begin
          lRightNeighbour := lButtons[lIndex + 1].Caption;
        end else begin
          lRightNeighbour := '';
        end;
        AssertControlPixelBoundaries(lClient, lGrid, lButtons[lIndex], lButtons[lIndex].Caption, lRightNeighbour,
          lLower.Caption, Format('at %d%%', [aScalePercent]));
      end;
      AssertControlPixelBoundaries(lClient, lGrid, lLower, lLower.Caption, '', '',
        Format('at %d%%', [aScalePercent]));
      if aScalePercent = 100 then
      begin
        Assert.AreEqual(lGrid.LogicalOrigin, lGrid.PhysicalOrigin, 'identity at 100%');
        Assert.AreEqual(lButtons[1].Caption, AccessibleHitName(lClient,
          lButtons[1].ClientToScreen(Point(0, 0))), 'identity at 100%: a logical point is its own physical pixel');
      end;
    finally
      EndEmulatedScale;
    end;
  finally
    lClient := nil;
    lForm.Free;
    ResetManager;
  end;
end;

// Review counterexample M1: at 150% a borderless 320-px form at logical origin (0,1) whose top-left converts to
// physical (0,1). Physical (479,48) lies in logical pixel (319,32): the last physical column of the form and the first
// row of the lower buttons. The mapping must not depend on converting points at or past the window edge.
procedure TAccessibilityManagerTests.MsaaScaleMapsLastPixelOfBorderlessFormAt150Percent(aUiaRootFirst: Boolean);
var
  lApi: IManagerTestUiaApi;
  lBottomLeft: TButton;
  lBottomRight: TButton;
  lClient: IAccessible;
  lForm: TForm;
  lGrid: TEmulatedPixelGrid;
  lHeight: Integer;
  lLeft: Integer;
  lTarget: IAccessible;
  lTop: Integer;
  lTopLeft: TButton;
  lTopRight: TButton;
  lWidth: Integer;

  function CreateButton(const aCaption: string; aLeft, aTop, aWidth, aHeight: Integer): TButton;
  begin
    Result := TButton.Create(lForm);
    Result.Parent := lForm;
    Result.Caption := aCaption;
    Result.SetBounds(aLeft, aTop, aWidth, aHeight);
  end;

begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.CreateNew(nil);
  try
    lForm.BorderStyle := bsNone;
    lForm.Position := poDesigned;
    lForm.SetBounds(0, 1, 320, 64);
    // Client y 0..30 is screen y 1..31; the lower buttons start at screen y 32.
    lTopLeft := CreateButton('Top left', 0, 0, 160, 31);
    lTopRight := CreateButton('Top right', 160, 0, 160, 31);
    lBottomLeft := CreateButton('Bottom left', 0, 31, 160, 33);
    lBottomRight := CreateButton('Bottom right', 160, 31, 160, 33);
    lForm.Show;
    Assert.IsTrue(IsWindowVisible(lForm.Handle), 'This test requires a visible form');
    Assert.IsTrue(TRect.Create(0, 1, 320, 65) = lForm.BoundsRect,
      Format('the borderless form keeps its bounds: %d,%d %dx%d', [lForm.Left, lForm.Top, lForm.Width, lForm.Height]));
    TAccessibilityManager.Install(lForm);
    if aUiaRootFirst then
    begin
      Assert.AreEqual<LRESULT>(2468, lForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
        'A UI Automation client should receive the framework form root first.');
    end;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lForm.Handle, DWORD(OBJID_CLIENT), IID_IAccessible,
      lClient));

    BeginEmulatedScale(150, True);
    try
      lGrid := TEmulatedPixelGrid.ForWindow(lForm.Handle);
      Assert.AreEqual(Point(0, 1), lGrid.PhysicalOrigin, 'the emulated window origin');
      Assert.AreEqual(lBottomRight.Caption, AccessibleHitName(lClient, Point(479, 48)),
        'physical (479,48) is logical (319,32)');
      Assert.AreEqual(lTopRight.Caption, AccessibleHitName(lClient, Point(479, 47)),
        'physical (479,47) is logical (319,31)');
      Assert.AreEqual(lBottomLeft.Caption, AccessibleHitName(lClient, Point(239, 48)),
        'physical (239,48) is logical (159,32)');
      Assert.AreEqual(lBottomRight.Caption, AccessibleHitName(lClient, Point(240, 48)),
        'physical (240,48) is logical (160,32)');
      Assert.AreEqual(lBottomRight.Caption, AccessibleHitName(lClient, Point(479, 96)),
        'physical (479,96), the last pixel of the form, is logical (319,64)');
      lTarget := AccessibleHitTestAt(lClient, Point(479, 48));
      Assert.AreEqual<HRESULT>(S_OK, lTarget.accLocation(lLeft, lTop, lWidth, lHeight, CHILDID_SELF));
      Assert.AreEqual(TRect.Create(240, 47, 480, 97), TRect.Create(Point(lLeft, lTop), lWidth, lHeight),
        'accLocation of the lower right button');
      lTarget := nil;

      AssertControlPixelBoundaries(lClient, lGrid, lTopLeft, lTopLeft.Caption, lTopRight.Caption,
        lBottomLeft.Caption, 'at 150%');
      AssertControlPixelBoundaries(lClient, lGrid, lTopRight, lTopRight.Caption, '', lBottomRight.Caption, 'at 150%');
      AssertControlPixelBoundaries(lClient, lGrid, lBottomLeft, lBottomLeft.Caption, lBottomRight.Caption, '',
        'at 150%');
      AssertControlPixelBoundaries(lClient, lGrid, lBottomRight, lBottomRight.Caption, '', '', 'at 150%');
    finally
      EndEmulatedScale;
    end;
  finally
    lTarget := nil;
    lClient := nil;
    lForm.Free;
    ResetManager;
  end;
end;

// Review counterexample M2: at 300% a borderless window two logical pixels wide covers six physical columns. Each
// logical column is three physical pixels; a ratio measured from converted points of such a window came out as 2:1.
procedure TAccessibilityManagerTests.MsaaScaleMapsTwoPixelWideWindowAt300Percent(aUiaRootFirst: Boolean);
var
  lApi: IManagerTestUiaApi;
  lClient: IAccessible;
  lFirst: TButton;
  lForm: TForm;
  lGrid: TEmulatedPixelGrid;
  lHeight: Integer;
  lLeft: Integer;
  lSecond: TButton;
  lTarget: IAccessible;
  lTop: Integer;
  lWidth: Integer;
  lX: Integer;

  function CreateButton(const aCaption: string; aLeft: Integer): TButton;
  begin
    Result := TButton.Create(lForm);
    Result.Parent := lForm;
    Result.Caption := aCaption;
    Result.SetBounds(aLeft, 0, 1, 60);
  end;

begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.CreateNew(nil);
  try
    lForm.BorderStyle := bsNone;
    lForm.Position := poDesigned;
    lForm.SetBounds(101, 103, 2, 60);
    lFirst := CreateButton('Column 0', 0);
    lSecond := CreateButton('Column 1', 1);
    lForm.Show;
    Assert.IsTrue(IsWindowVisible(lForm.Handle), 'This test requires a visible form');
    Assert.IsTrue(TRect.Create(101, 103, 103, 163) = lForm.BoundsRect,
      Format('the two-pixel form keeps its bounds: %d,%d %dx%d', [lForm.Left, lForm.Top, lForm.Width, lForm.Height]));
    TAccessibilityManager.Install(lForm);
    if aUiaRootFirst then
    begin
      Assert.AreEqual<LRESULT>(2468, lForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
        'A UI Automation client should receive the framework form root first.');
    end;
    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lForm.Handle, DWORD(OBJID_CLIENT), IID_IAccessible,
      lClient));

    BeginEmulatedScale(300, False);
    try
      lGrid := TEmulatedPixelGrid.ForWindow(lForm.Handle);
      Assert.AreEqual(Point(303, 309), lGrid.PhysicalOrigin, 'the emulated window origin');
      for lX := 303 to 305 do
      begin
        Assert.AreEqual(lFirst.Caption, AccessibleHitName(lClient, Point(lX, 400)),
          Format('physical column %d is logical column 101', [lX]));
      end;
      for lX := 306 to 308 do
      begin
        Assert.AreEqual(lSecond.Caption, AccessibleHitName(lClient, Point(lX, 400)),
          Format('physical column %d is logical column 102', [lX]));
      end;
      lTarget := AccessibleHitTestAt(lClient, Point(308, 488));
      Assert.AreEqual(lSecond.Caption, AccessibleName(lTarget), 'the last physical pixel of the window');
      Assert.AreEqual<HRESULT>(S_OK, lTarget.accLocation(lLeft, lTop, lWidth, lHeight, CHILDID_SELF));
      Assert.AreEqual(TRect.Create(306, 309, 309, 489), TRect.Create(Point(lLeft, lTop), lWidth, lHeight),
        'accLocation of the second column');
      lTarget := nil;

      AssertControlPixelBoundaries(lClient, lGrid, lFirst, lFirst.Caption, lSecond.Caption, '', 'at 300%');
      AssertControlPixelBoundaries(lClient, lGrid, lSecond, lSecond.Caption, '', '', 'at 300%');
    finally
      EndEmulatedScale;
    end;
  finally
    lTarget := nil;
    lClient := nil;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.WindowlessEmptyMemoAndListBoxStayOutOfTree;
var
  lEmptyList: TListBox;
  lEmptyMemo: TMemo;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lNamedList: TListBox;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderSimple;
  lTextMemo: TMemo;
begin
  ResetManager;
  lForm := TForm.CreateNew(nil);
  try
    lEmptyList := TListBox.Create(lForm);
    lEmptyList.Parent := lForm;
    lEmptyMemo := TMemo.Create(lForm);
    lEmptyMemo.Parent := lForm;
    lNamedList := TListBox.Create(lForm);
    lNamedList.Parent := lForm;
    lNamedList.Hint := 'Named list';
    lTextMemo := TMemo.Create(lForm);
    lTextMemo.Parent := lForm;
    lTextMemo.Text := 'Memo text';
    TAccessibilityManager.Install(lForm);
    Assert.AreEqual(0, AllocatedFixtureWindowCount([lForm, lEmptyList, lEmptyMemo, lNamedList, lTextMemo]));
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsFalse(lLookup.TryFindProviderForControl(lEmptyMemo, lProvider), 'The empty unnamed memo is omitted.');
    Assert.IsFalse(lLookup.TryFindProviderForControl(lEmptyList, lProvider), 'The empty unnamed list is omitted.');
    Assert.IsTrue(lLookup.TryFindProviderForControl(lNamedList, lProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lTextMemo, lProvider));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormWindowRecreationRefreshesProviderHandleAndHostCache;
var
  lAfterAccessible: IAccessible;
  lApi: IManagerTestUiaApi;
  lBeforeAccessible: IAccessible;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridProvider: IRawElementProviderSimple;
  lHostProvider: IRawElementProviderSimple;
  lMessage: TMessage;
  lOldHwnd: HWND;
  lReturnCalls: Integer;
  lRootProvider: IRawElementProviderSimple;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 320, 180);
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 240, 100);
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider),
      'Installed form provider must remain available.');
    lGridFragment := FirstChildFragment(FragmentFromSimple(lRootProvider));
    lGridProvider := SimpleProvider(lGridFragment);

    Assert.AreEqual(S_FALSE, lGridProvider.Get_HostRawElementProvider(lHostProvider));
    Assert.AreEqual(1, lApi.HostCalls);
    Assert.AreEqual(Integer(lGrid.Handle), Integer(lApi.LastHostHwnd));
    lBeforeAccessible := RepeatedMsaaAccessibleFromControl(lForm);
    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lForm.WindowProc(lMessage);
    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.IsTrue(lApi.ReturnedProvider = lRootProvider);
    lOldHwnd := lForm.Handle;
    lReturnCalls := lApi.ReturnCalls;

    TWinControlAccess(lForm).RecreateWnd;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;

    Assert.AreEqual(lReturnCalls + 1, lApi.ReturnCalls,
      'WM_DESTROY must release the old form HWND provider mapping exactly once.');
    Assert.AreEqual(Integer(lOldHwnd), Integer(lApi.LastHwnd));
    Assert.AreEqual(0, Integer(lApi.LastWParam));
    Assert.AreEqual(0, Integer(lApi.LastLParam));
    Assert.IsNull(lApi.ReturnedProvider);
    Assert.IsTrue(lForm.HandleAllocated, 'Real form RecreateWnd must allocate the replacement HWND.');
    Assert.AreEqual(Integer(lForm.Handle),
      Integer(ProviderNativeWindowHandle(FragmentFromSimple(lRootProvider))));
    Assert.AreEqual(Integer(lGrid.Handle), Integer(ProviderNativeWindowHandle(lGridFragment)));
    Assert.AreEqual(S_FALSE, lGridProvider.Get_HostRawElementProvider(lHostProvider));
    Assert.AreEqual(2, lApi.HostCalls);
    Assert.AreEqual(Integer(lGrid.Handle), Integer(lApi.LastHostHwnd));

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lForm.WindowProc(lMessage);
    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.IsTrue(lApi.ReturnedProvider = lRootProvider,
      'WM_GETOBJECT must retain the installed root provider identity.');

    lAfterAccessible := RepeatedMsaaAccessibleFromControl(lForm);
    Assert.IsTrue(SameAccessibleIdentity(lBeforeAccessible, lAfterAccessible),
      'MSAA wrapper identity must survive form HWND recreation.');

    lOldHwnd := lForm.Handle;
    lReturnCalls := lApi.ReturnCalls;
    TWinControlAccess(lForm).RecreateWnd;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    Assert.AreEqual(lReturnCalls + 1, lApi.ReturnCalls);
    Assert.AreEqual(Integer(lOldHwnd), Integer(lApi.LastHwnd));
    Assert.AreEqual(0, Integer(lApi.LastWParam));
    Assert.AreEqual(0, Integer(lApi.LastLParam));
    Assert.IsNull(lApi.ReturnedProvider);
    Assert.AreEqual(S_FALSE, lGridProvider.Get_HostRawElementProvider(lHostProvider));
    Assert.AreEqual(3, lApi.HostCalls);
    Assert.AreEqual(Integer(lGrid.Handle), Integer(lApi.LastHostHwnd));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ControlWindowRecreationRetainsProviderBehaviorAndTeardownSafety;
var
  lAfterAccessible: IAccessible;
  lApi: IManagerTestUiaApi;
  lBeforeAccessible: IAccessible;
  lCellRect: TRect;
  lForm: TForm;
  lGrid: TRecreateHandleProbeStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridProvider: IRawElementProviderSimple;
  lHostProvider: IRawElementProviderSimple;
  lMessage: TMessage;
  lOldHwnd: HWND;
  lPoint: TPoint;
  lReturnCalls: Integer;
  lRootProvider: IRawElementProviderSimple;
  lValue: OleVariant;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 320, 180);
    lGrid := TRecreateHandleProbeStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 240, 100);
    lGrid.Cells[1, 1] := 'Current cell';
    lGrid.Col := 1;
    lGrid.Row := 1;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    lForm.ActiveControl := lGrid;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lGridFragment := FirstChildFragment(FragmentFromSimple(lRootProvider));
    lGridProvider := SimpleProvider(lGridFragment);
    lGrid.Provider := lGridProvider;

    Assert.AreEqual(S_FALSE, lGridProvider.Get_HostRawElementProvider(lHostProvider));
    Assert.AreEqual(1, lApi.HostCalls);
    lBeforeAccessible := RepeatedMsaaAccessibleFromControl(lGrid);
    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lGrid.WindowProc(lMessage);
    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.IsTrue(lApi.ReturnedProvider = lGridProvider);
    lOldHwnd := lGrid.Handle;
    lReturnCalls := lApi.ReturnCalls;

    TWinControlAccess(lGrid).RecreateWnd;
    lGrid.HandleNeeded;

    Assert.AreEqual(lReturnCalls + 1, lApi.ReturnCalls,
      'WM_DESTROY must release the old child HWND provider mapping exactly once.');
    Assert.AreEqual(Integer(lOldHwnd), Integer(lApi.LastHwnd));
    Assert.AreEqual(0, Integer(lApi.LastWParam));
    Assert.AreEqual(0, Integer(lApi.LastLParam));
    Assert.IsNull(lApi.ReturnedProvider);
    Assert.AreEqual(Integer(lGrid.Handle), Integer(lGrid.ObservedCreateHwnd));
    Assert.AreEqual(Integer(lGrid.Handle), Integer(ProviderNativeWindowHandle(lGridFragment)));
    Assert.AreEqual(S_FALSE, lGridProvider.Get_HostRawElementProvider(lHostProvider));
    Assert.AreEqual(2, lApi.HostCalls);
    Assert.AreEqual(Integer(lGrid.Handle), Integer(lApi.LastHostHwnd));
    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lGrid.WindowProc(lMessage);
    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.IsTrue(lApi.ReturnedProvider = lGridProvider);
    lAfterAccessible := RepeatedMsaaAccessibleFromControl(lGrid);
    Assert.IsTrue(SameAccessibleIdentity(lBeforeAccessible, lAfterAccessible));
    lCellRect := lGrid.CellRect(1, 1);
    lPoint := lGrid.ClientToScreen(Point((lCellRect.Left + lCellRect.Right) div 2,
      (lCellRect.Top + lCellRect.Bottom) div 2));
    Winapi.Windows.SetFocus(lGrid.Handle);
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus, 'The grid HWND must own keyboard focus.');
    AssertManagerGridCurrentCell(lGridFragment, lPoint, 'Current cell');

    lOldHwnd := lGrid.Handle;
    lReturnCalls := lApi.ReturnCalls;
    TWinControlAccess(lGrid).RecreateWnd;
    lGrid.HandleNeeded;
    Assert.AreEqual(lReturnCalls + 1, lApi.ReturnCalls);
    Assert.AreEqual(Integer(lOldHwnd), Integer(lApi.LastHwnd));
    Assert.AreEqual(0, Integer(lApi.LastWParam));
    Assert.AreEqual(0, Integer(lApi.LastLParam));
    Assert.IsNull(lApi.ReturnedProvider);
    Assert.AreEqual(S_FALSE, lGridProvider.Get_HostRawElementProvider(lHostProvider));
    Assert.AreEqual(3, lApi.HostCalls);

    TAccessibilityManager.Uninstall;
    lReturnCalls := lApi.ReturnCalls;
    TWinControlAccess(lGrid).RecreateWnd;
    lGrid.HandleNeeded;
    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lGrid.WindowProc(lMessage);
    Assert.AreEqual(lReturnCalls, lApi.ReturnCalls);
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lGridProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.HostedGridKeepsSemanticItemsBetweenWindowHandles(aUseTms, aRowSelect,
  aRecreateParent: Boolean);
var
  i: Integer;
  lAccessible: IAccessible;
  lAfter: IAccessible;
  lApi: IManagerTestUiaApi;
  lBounds: UiaRect;
  lChild: IDispatch;
  lChildCount: Integer;
  lForm: TForm;
  lFormProvider: IRawElementProviderSimple;
  lEdit: TEdit;
  lEvents: Integer;
  lGap: TProc;
  lGapCalls: Integer;
  lHost: IRawElementProviderSimple;
  lHostCalls: Integer;
  lGrid: TStringGrid;
  lHit: IRawElementProviderFragment;
  lItemDirection: NavigateDirection;
  lSiblingDirection: NavigateDirection;
  lGridPattern: IGridProvider;
  lGridFragment: IRawElementProviderFragment;
  lGridProvider: IRawElementProviderSimple;
  lHwnd: HWND;
  lItem: IRawElementProviderFragment;
  lLookup: IAccessibilityVclProviderLookup;
  lSecondItem: IRawElementProviderFragment;
  lCell: IRawElementProviderSimple;
  lOleWindow: IOleWindow;
  lPanel: TPanel;
  lPanelProvider: IRawElementProviderSimple;
  lOldHwnd: HWND;
  lRecreateTarget: TWinControl;
  lReturnCalls: Integer;
  lRoot: IRawElementProviderFragmentRoot;
  lRuntimeId: PSafeArray;
  lSemanticParent: IRawElementProviderFragment;
  lValue: OleVariant;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    if aUseTms then
    begin
      lGrid := TRecreateHandleProbeAdvStringGrid.Create(lForm);
    end else begin
      lGrid := TRecreateHandleProbeStringGrid.Create(lForm);
    end;
    lRecreateTarget := lGrid;
    if aRecreateParent then
    begin
      lPanel := TPanel.Create(lForm);
      lPanel.Caption := 'Grid container';
      lPanel.Parent := lForm;
      lPanel.SetBounds(0, 0, 260, 110);
      lGrid.Parent := lPanel;
      lRecreateTarget := lPanel;
    end else begin
      lGrid.Parent := lForm;
    end;
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Top := 120;
    lForm.ActiveControl := lEdit;
    lGrid.SetBounds(0, 0, 250, 100);
    lGrid.FixedCols := 0;
    lGrid.FixedRows := 0;
    lGrid.Cells[0, 0] := 'First cell';
    lGrid.Cells[0, 1] := 'Next row';
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    lForm.Show;
    Assert.AreEqual<HWND>(lEdit.Handle, GetFocus);
    Assert.IsTrue(lGrid.HandleAllocated);
    if aUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lFormProvider));
    Assert.AreEqual<LRESULT>(2468, SendMessage(lGrid.Handle, WM_GETOBJECT, 0, UiaRootObjectId));
    lGridProvider := lApi.ReturnedProvider;
    lGridFragment := FragmentFromSimple(lGridProvider);
    lSemanticParent := FragmentFromSimple(lFormProvider);
    if aRecreateParent then
    begin
      Assert.IsTrue(Supports(lFormProvider, IAccessibilityVclProviderLookup, lLookup));
      Assert.IsTrue(lLookup.TryFindProviderForControl(lRecreateTarget, lPanelProvider));
      lSemanticParent := FragmentFromSimple(lPanelProvider);
    end;
    lItemDirection := NavigateDirection_FirstChild;
    lSiblingDirection := NavigateDirection_NextSibling;
    if aRowSelect then
    begin
      lItemDirection := NavigateDirection_LastChild;
      lSiblingDirection := NavigateDirection_PreviousSibling;
    end;
    lItem := NavigateFragment(lGridFragment, lItemDirection);
    Assert.IsNotNull(lItem);
    if aRowSelect then
    begin
      Assert.AreEqual('TStringGridRow', ProviderStringProperty(lItem, UIA_ClassNamePropertyId));
    end;
    lSecondItem := NavigateFragment(lItem, lSiblingDirection);
    Assert.IsNotNull(lSecondItem);
    Assert.IsTrue(Supports(ProviderPattern(lGridFragment, UIA_GridPatternId), IGridProvider, lGridPattern));
    lAccessible := RepeatedMsaaAccessibleFromControl(lGrid);
    Assert.IsTrue(Supports(lAccessible, IOleWindow, lOleWindow));
    lEvents := lApi.EventCalls;
    lGapCalls := 0;
    lGap :=
      procedure
      begin
        Inc(lGapCalls);
        Assert.IsFalse(lGrid.HandleAllocated);
        Assert.IsFalse(IsWindow(lOldHwnd));
        Assert.AreEqual<LRESULT>(0, SendMessage(lOldHwnd, WM_GETOBJECT, 0, UiaRootObjectId));
        Assert.AreEqual<LRESULT>(0, SendMessage(lOldHwnd, WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
        Assert.IsNull(lApi.ReturnedProvider, 'The old UIA HWND mapping must already have been released.');
        Assert.AreEqual(lReturnCalls + 1, lApi.ReturnCalls);
        Assert.AreEqual(S_FALSE, lGridProvider.Get_HostRawElementProvider(lHost));
        Assert.IsNull(lHost);
        Assert.AreEqual(lHostCalls, lApi.HostCalls, 'Host lookup must not query the old HWND.');

        Assert.AreEqual(S_OK, lGridFragment.GetRuntimeId(lRuntimeId));
        try
          Assert.IsTrue(lRuntimeId <> nil, 'A grid without an HWND needs a semantic runtime ID.');
        finally
          if lRuntimeId <> nil then
          begin
            SafeArrayDestroy(lRuntimeId);
          end;
        end;
        Assert.IsTrue(NavigateFragment(lGridFragment, NavigateDirection_Parent) =
          lSemanticParent, 'A grid without an HWND needs its semantic parent.');
        Assert.AreEqual(S_OK, lItem.Get_FragmentRoot(lRoot));
        Assert.IsTrue(Supports(lRoot, IRawElementProviderSimple) and
          (lRoot as IRawElementProviderSimple = lFormProvider));

        Assert.IsTrue(NavigateFragment(lGridFragment, lItemDirection) = lItem);
        Assert.IsTrue(NavigateFragment(lItem, lSiblingDirection) = lSecondItem);
        Assert.IsFalse(lGrid.HandleAllocated, 'Sibling navigation must not recreate the HWND.');
        Assert.AreEqual(S_OK, lGridPattern.GetItem(0, 0, lCell));
        Assert.IsNotNull(lCell);
        Assert.IsFalse(lGrid.HandleAllocated, 'Grid.GetItem must not recreate the HWND.');
        Assert.AreEqual(S_OK, lCell.GetPropertyValue(UIA_IsOffscreenPropertyId, lValue));
        Assert.IsFalse(lGrid.HandleAllocated, 'IsOffscreen must not recreate the HWND.');
        Assert.IsTrue(Boolean(lValue), 'A cell without a window is offscreen.');
        Assert.AreEqual(S_OK, lCell.GetPropertyValue(UIA_HasKeyboardFocusPropertyId, lValue));
        Assert.IsFalse(lGrid.HandleAllocated, 'HasKeyboardFocus must not recreate the HWND.');
        Assert.IsFalse(Boolean(lValue), 'A cell without a window has no keyboard focus.');
        Assert.AreEqual(S_OK, lItem.Get_BoundingRectangle(lBounds));
        Assert.AreEqual<Double>(0, lBounds.Width);
        Assert.AreEqual(S_OK, lGridFragment.Get_BoundingRectangle(lBounds));
        Assert.AreEqual<Double>(0, lBounds.Width);
        Assert.AreEqual(S_OK, (lGridProvider as IRawElementProviderFragmentRoot)
          .ElementProviderFromPoint(0, 0, lHit));
        Assert.IsNull(lHit);
        Assert.IsFalse(lGrid.HandleAllocated, 'Geometry and hit testing must not recreate the HWND.');
        Assert.AreEqual(S_OK, lAccessible.Get_accChildCount(lChildCount));
        Assert.IsTrue(lChildCount > 0);
        if aRowSelect then
        begin
          Assert.AreEqual(S_OK, lAccessible.Get_accChild(lChildCount, lChild));
        end else begin
          Assert.AreEqual(S_OK, lAccessible.Get_accChild(1, lChild));
        end;
        Assert.IsNotNull(lChild);
        Assert.AreEqual(E_FAIL, lOleWindow.GetWindow(lHwnd));
        Assert.AreEqual<HWND>(0, lHwnd, 'A retained wrapper must never identify the destroyed window.');
        Assert.IsFalse(lGrid.HandleAllocated, 'Accessibility queries must not recreate the HWND.');
      end;
    for i := 1 to 2 do
    begin
      lOldHwnd := lGrid.Handle;
      Assert.AreEqual(S_FALSE, lGridProvider.Get_HostRawElementProvider(lHost));
      Assert.AreEqual<HWND>(lOldHwnd, lApi.LastHostHwnd);
      lHostCalls := lApi.HostCalls;
      lReturnCalls := lApi.ReturnCalls;
      if aUseTms then
      begin
        TRecreateHandleProbeAdvStringGrid(lGrid).AfterDestroyWnd := lGap;
      end else begin
        TRecreateHandleProbeStringGrid(lGrid).AfterDestroyWnd := lGap;
      end;
      try
        TWinControlAccess(lRecreateTarget).RecreateWnd;
      finally
        if aUseTms then
        begin
          TRecreateHandleProbeAdvStringGrid(lGrid).AfterDestroyWnd := nil;
        end else begin
          TRecreateHandleProbeStringGrid(lGrid).AfterDestroyWnd := nil;
        end;
      end;

      Assert.AreEqual(i, lGapCalls);
      Assert.AreEqual(lEvents, lApi.EventCalls, 'Recreating an unfocused grid must not publish focus.');
      Assert.IsTrue(lGrid.HandleAllocated);
      Assert.AreNotEqual<HWND>(lOldHwnd, lGrid.Handle);
      Assert.IsFalse(IsWindow(lOldHwnd));
      Assert.AreEqual<LRESULT>(0, SendMessage(lOldHwnd, WM_GETOBJECT, 0, UiaRootObjectId));
      Assert.AreEqual<LRESULT>(0, SendMessage(lOldHwnd, WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));

      Assert.AreEqual<LRESULT>(2468, SendMessage(lGrid.Handle, WM_GETOBJECT, 0, UiaRootObjectId));
      Assert.IsTrue(lApi.ReturnedProvider = lGridProvider);
      Assert.AreEqual(S_FALSE, lGridProvider.Get_HostRawElementProvider(lHost));
      Assert.AreEqual(lHostCalls + 1, lApi.HostCalls);
      Assert.AreEqual<HWND>(lGrid.Handle, lApi.LastHostHwnd);
      Assert.AreEqual(S_OK, lGridFragment.GetRuntimeId(lRuntimeId));
      Assert.IsTrue(lRuntimeId = nil, 'The replacement HWND supplies the hosted runtime ID again.');
      Assert.IsNull(NavigateFragment(lGridFragment, NavigateDirection_Parent));
      Assert.AreEqual(S_OK, lItem.Get_FragmentRoot(lRoot));
      Assert.IsTrue(Supports(lRoot, IRawElementProviderSimple) and
        (lRoot as IRawElementProviderSimple = lGridProvider));
      Assert.IsTrue(NavigateFragment(lGridFragment, lItemDirection) = lItem);

      lAfter := RepeatedMsaaAccessibleFromControl(lGrid);
      Assert.IsTrue(SameAccessibleIdentity(lAfter, lAccessible));
      Assert.AreEqual(S_OK, lOleWindow.GetWindow(lHwnd));
      Assert.AreEqual<HWND>(lGrid.Handle, lHwnd);
      Assert.AreEqual(S_OK, lAfter.Get_accChildCount(lChildCount));
      if aRowSelect then
      begin
        Assert.AreEqual(S_OK, lAfter.Get_accChild(lChildCount, lChild));
      end else begin
        Assert.AreEqual(S_OK, lAfter.Get_accChild(1, lChild));
      end;
      Assert.IsNotNull(lChild);
    end;

    TAccessibilityManager.Uninstall;
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE, lGridFragment.Get_FragmentRoot(lRoot));
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE, lItem.Get_FragmentRoot(lRoot));
    Assert.AreEqual<HRESULT>(CO_E_OBJNOTCONNECTED, lOleWindow.GetWindow(lHwnd));
    Assert.AreEqual<HWND>(0, lHwnd);
  finally
    ResetManager;
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.HostedGridRecreationPublishesOneFocusedItem(aUseTms, aRowSelect,
  aEditorOpen, aMouseCallback: Boolean);
var
  lApi: IManagerTestUiaApi;
  lEventCount: Integer;
  lFocus: IRawElementProviderFragment;
  lGridRoot: IRawElementProviderFragmentRoot;
  lForm: TForm;
  lGrid: TStringGrid;
  lItemClass: string;
  lNotificationCount: Integer;
  lOldHwnd: HWND;
  lPoint: LPARAM;
  lProbe: TGridClickProbe;
  lRect: TRect;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  lProbe := nil;
  try
    if aUseTms then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
      lItemClass := 'TAdvStringGridCell';
    end else begin
      lGrid := TStringGrid.Create(lForm);
      lItemClass := 'TStringGridCell';
    end;
    lGrid.Parent := lForm;
    lGrid.FixedCols := 0;
    lGrid.FixedRows := 0;
    lGrid.Cells[0, 0] := 'Current item';
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
      lItemClass := 'TStringGridRow';
    end;
    if aEditorOpen then
    begin
      lGrid.Options := lGrid.Options + [goEditing];
    end;
    lForm.ActiveControl := lGrid;
    lForm.Show;
    if aUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;
    lGrid.SetFocus;
    lOldHwnd := lGrid.Handle;
    Assert.AreEqual<HWND>(lOldHwnd, GetFocus);
    if aEditorOpen then
    begin
      lGrid.EditorMode := True;
      Assert.IsTrue(lGrid.EditorMode);
      Assert.IsTrue(IsChild(lOldHwnd, GetFocus), 'The editor must have native keyboard focus before recreation.');
    end;
    lEventCount := lApi.EventCalls;
    lNotificationCount := lApi.NotificationCalls;

    if aMouseCallback then
    begin
      lProbe := TGridClickProbe.Create;
      lGrid.OnMouseDown := lProbe.RecreateOnMouseDown;
      lRect := lGrid.CellRect(lGrid.Col, lGrid.Row);
      lPoint := MakeLParam((lRect.Left + lRect.Right) div 2, (lRect.Top + lRect.Bottom) div 2);
      try
        lGrid.Perform(WM_LBUTTONDOWN, MK_LBUTTON, lPoint);
      finally
        lGrid.Perform(WM_LBUTTONUP, 0, lPoint);
      end;
    end else begin
      TWinControlAccess(lGrid).RecreateWnd;
    end;

    Application.ProcessMessages;
    Assert.IsTrue(lGrid.HandleAllocated);
    Assert.AreNotEqual<HWND>(lOldHwnd, lGrid.Handle);
    if aEditorOpen then
    begin
      Assert.AreEqual<HWND>(0, GetFocus);
      Assert.AreEqual(lEventCount, lApi.EventCalls);
    end else begin
      Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
      Assert.AreEqual(lEventCount + 1, lApi.EventCalls);
      Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
      Assert.AreEqual(lItemClass, ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
        UIA_ClassNamePropertyId));
      Assert.AreEqual<LRESULT>(2468, SendMessage(lGrid.Handle, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));
      Assert.IsTrue(Supports(lApi.ReturnedProvider, IRawElementProviderFragmentRoot, lGridRoot));
      Assert.AreEqual(S_OK, lGridRoot.GetFocus(lFocus));
      Assert.IsTrue(lFocus = FragmentFromSimple(lApi.LastEventProvider));
    end;
    Assert.AreEqual(lNotificationCount, lApi.NotificationCalls);
  finally
    ResetManager;
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TGridRecreationProbe.RecreateGrid;
begin
  if fRecreations = 0 then
  begin
    Inc(fRecreations);
    TWinControlAccess(fGrid).RecreateWnd;
  end;
end;

procedure TGridRecreationProbe.Enter(aSender: TObject);
begin
  RecreateGrid;
end;

procedure TGridRecreationProbe.MouseDown(aSender: TObject; aButton: TMouseButton; aShift: TShiftState;
  aX, aY: Integer);
begin
  RecreateGrid;
end;

procedure TGridRecreationProbe.SelectCell(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
begin
  RecreateGrid;
end;

procedure TGridRecreationProbe.WindowProc(var aMessage: TMessage);
var
  lOldHwnd: HWND;
begin
  fPrior(aMessage);
  if aMessage.Msg = CM_RECREATEWND then
  begin
    Assert.IsTrue(fGrid.HandleAllocated);
    lOldHwnd := fGrid.Handle;
    RecreateGrid;
    Assert.AreNotEqual<HWND>(lOldHwnd, fGrid.Handle, 'The nested call must replace the grid window again.');
  end;
end;

procedure TAccessibilityManagerTests.HostedGridRecreationSettlesOnCurrentItem(aUseTms: Boolean;
  aTrigger: TGridRecreationTrigger; aFocus: TGridRecreationFocus);
const
  cGridClass: array[Boolean] of string = ('TStringGrid', 'TAdvStringGrid');
var
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lEditorWindow: HWND;
  lEvents: TList<IRawElementProviderSimple>;
  lFocusBefore: HWND;
  lForm: TForm;
  lGrid: TStringGrid;
  lOldHwnd: HWND;
  lPanel: TPanel;
  lPoint: LPARAM;
  lProbe: TGridRecreationProbe;
  lRect: TRect;

  procedure CheckCycle;
  var
    lCount: Integer;
    lExpectedCount: Integer;
    lFocus: IRawElementProviderFragment;
    lFocusHwnd: HWND;
    lGridRoot: IRawElementProviderFragmentRoot;
    lItem: IRawElementProviderFragment;
    lProvider: IRawElementProviderSimple;
  begin
    Application.ProcessMessages;
    Assert.IsTrue(lGrid.HandleAllocated);
    Assert.AreNotEqual<HWND>(lOldHwnd, lGrid.Handle, 'This case must replace the grid window.');
    lFocusHwnd := GetFocus;
    lExpectedCount := Ord(lFocusHwnd = lGrid.Handle);
    lCount := 0;
    for lProvider in lEvents do
    begin
      lFocus := FragmentFromSimple(lProvider);
      if ProviderStringProperty(lFocus, UIA_ClassNamePropertyId).StartsWith(cGridClass[aUseTms]) then
      begin
        Inc(lCount);
        lItem := lFocus;
      end;
    end;
    Assert.AreEqual(lExpectedCount, lCount, 'Grid item focus event count');
    if lExpectedCount = 1 then
    begin
      Assert.AreEqual(cGridClass[aUseTms] + 'Cell', ProviderStringProperty(lItem, UIA_ClassNamePropertyId));
      Assert.AreEqual(lGrid.Cells[lGrid.Col, lGrid.Row], ProviderStringProperty(lItem, UIA_NamePropertyId));
      Assert.AreEqual<LRESULT>(2468, SendMessage(lGrid.Handle, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));
      Assert.IsTrue(Supports(lApi.ReturnedProvider, IRawElementProviderFragmentRoot, lGridRoot));
      Assert.AreEqual(S_OK, lGridRoot.GetFocus(lFocus));
      Assert.IsTrue(lFocus = lItem, 'The event must target the final focused item.');
    end;
    lEvents.Clear;
    lOldHwnd := lGrid.Handle;
  end;

begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lEvents := TList<IRawElementProviderSimple>.Create;
  lProbe := TGridRecreationProbe.Create;
  lForm := TForm.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Align := alClient;
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lPanel;
    lEdit.Align := alBottom;
    if aUseTms then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    if aTrigger = grParent then
    begin
      lGrid.Parent := lPanel;
    end else begin
      lGrid.Parent := lForm;
    end;
    lGrid.BringToFront;
    lGrid.FixedCols := 0;
    lGrid.FixedRows := 0;
    lGrid.Cells[0, 0] := 'First cell';
    lGrid.Cells[1, 0] := 'Second cell';
    lProbe.fGrid := lGrid;
    if aTrigger = grEditorOpen then
    begin
      lGrid.Options := lGrid.Options + [goEditing];
    end;
    lForm.ActiveControl := lGrid;
    lForm.Show;
    if aTrigger = grNested then
    begin
      lProbe.fPrior := lForm.WindowProc;
      lForm.WindowProc := lProbe.WindowProc;
    end;
    if aUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;

    lGrid.SetFocus;
    lEditorWindow := 0;
    if aTrigger = grEditorOpen then
    begin
      lGrid.EditorMode := True;
      Assert.IsTrue(lGrid.EditorMode);
      lEditorWindow := GetFocus;
      Assert.IsTrue(IsChild(lGrid.Handle, lEditorWindow), 'The editor must be open and own focus.');
    end;
    case aFocus of
      gfGrid:
        if aTrigger <> grEditorOpen then
        begin
          Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
        end;
      gfEdit:
        begin
          lEdit.SetFocus;
          Assert.AreEqual<HWND>(lEdit.Handle, GetFocus);
        end;
      gfNone:
        begin
          Winapi.Windows.SetFocus(0);
          Assert.AreEqual<HWND>(0, GetFocus);
        end;
    end;
    if lEditorWindow <> 0 then
    begin
      // A focus transfer can hide the editor. Keep the same editor HWND visible for this case.
      lFocusBefore := GetFocus;
      ShowWindow(lEditorWindow, SW_SHOWNOACTIVATE);
      Assert.IsTrue(IsWindowVisible(lEditorWindow), 'The editor must still be open at recreation.');
      Assert.AreEqual<HWND>(lFocusBefore, GetFocus, 'Showing the editor must preserve the case focus.');
    end;
    lOldHwnd := lGrid.Handle;
    lApi.RecordFocusProviders(lEvents);
    case aTrigger of
      grGrid, grEditorOpen, grRepeated:
        TWinControlAccess(lGrid).RecreateWnd;
      grParent:
        TWinControlAccess(lPanel).RecreateWnd;
      grForm, grNested:
        TWinControlAccess(lForm).RecreateWnd;
      grMouse:
        begin
          lGrid.OnMouseDown := lProbe.MouseDown;
          lRect := lGrid.CellRect(1, 0);
          lPoint := MakeLParam((lRect.Left + lRect.Right) div 2, (lRect.Top + lRect.Bottom) div 2);
          try
            lGrid.Perform(WM_LBUTTONDOWN, MK_LBUTTON, lPoint);
          finally
            lGrid.Perform(WM_LBUTTONUP, 0, lPoint);
          end;
        end;
      grKey:
        begin
          lGrid.OnSelectCell := lProbe.SelectCell;
          lGrid.Perform(WM_KEYDOWN, VK_RIGHT, 0);
          Assert.AreEqual(1, lGrid.Col, 'Navigation must reach the second cell.');
        end;
      grEnter:
        begin
          lGrid.OnEnter := lProbe.Enter;
          if aFocus in [gfGrid, gfNone] then
          begin
            lGrid.Perform(CM_ENTER, 0, 0);
          end else begin
            lGrid.SetFocus;
          end;
        end;
    end;
    if aTrigger in [grMouse, grKey, grEnter, grNested] then
    begin
      Assert.AreEqual(1, lProbe.fRecreations, 'The trigger must reach its recreation callback.');
    end;
    CheckCycle;
    if aTrigger = grRepeated then
    begin
      TWinControlAccess(lGrid).RecreateWnd;
      CheckCycle;
    end;
  finally
    lApi.RecordFocusProviders(nil);
    ResetManager;
    lForm.Free;
    lProbe.Free;
    lEvents.Free;
  end;
end;

procedure TGridRecreationMatrixProbe.Run;
begin
  if Runs = 0 then
  begin
    Inc(Runs);
    if GridWithScrollBars <> nil then
    begin
      GridWithScrollBars.ScrollBars := ssNone;
    end else begin
      TWinControlAccess(Target).RecreateWnd;
    end;
    if Assigned(AfterRun) then
    begin
      AfterRun;
    end;
  end;
end;

procedure TGridRecreationMatrixProbe.SelectCell(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
begin
  Run;
end;

procedure TGridRecreationMatrixProbe.Enter(aSender: TObject);
begin
  Run;
end;

procedure TGridRecreationMatrixProbe.KeyDown(aSender: TObject; var aKey: Word; aShift: TShiftState);
begin
  if aKey = VK_F2 then
  begin
    Run;
  end;
end;

procedure TGridRecreationMatrixProbe.MouseDown(aSender: TObject; aButton: TMouseButton; aShift: TShiftState;
  aX, aY: Integer);
begin
  Run;
end;

procedure TGridRecreationMatrixProbe.WindowProc(var aMessage: TMessage);
var
  lOldHwnd: HWND;
begin
  Prior(aMessage);
  if aMessage.Msg = CM_RECREATEWND then
  begin
    lOldHwnd := NestedGrid.Handle;
    TWinControlAccess(NestedGrid).RecreateWnd;
    Assert.AreNotEqual<HWND>(lOldHwnd, NestedGrid.Handle, 'The inner call must replace the grid again.');
  end;
end;

procedure TAccessibilityManagerTests.HostedGridRecreationTracksEachReplacedWindow(aUseTms: Boolean;
  aTarget: TGridRecreationTarget);
type
  TGridSlot = (gsA, gsB, gsPopup);
  TInitialFocus = (ifGridA, ifGridB, ifEdit, ifOtherForm, ifNone, ifPopup);
  TTrigger = (trDirect, trMouse, trKey, trEnter, trOpenEditor, trSelect);
const
  cGridClass: array[Boolean] of string = ('TStringGrid', 'TAdvStringGrid');
  cReplaced: array[TGridRecreationTarget] of set of TGridSlot = (
    [gsA], [gsB], [gsA], [gsB], [gsA, gsB], [gsA, gsB, gsPopup], [gsA, gsB], [gsA]);
var
  lFailures: TStringList;
  lInitial: TInitialFocus;
  lTrigger: TTrigger;

  procedure RunCase(aInitial: TInitialFocus; aTrigger: TTrigger; aInput: TGridSlot = gsA;
    aRestorePopup: Boolean = False);
  var
    lApi: IManagerTestUiaApi;
    lEditorHwnd: HWND;
    lEdit, lOtherEdit: TEdit;
    lEvents: TList<IRawElementProviderSimple>;
    lFocusHwnd: HWND;
    lForeign, lMain: TForm;
    lGrids: array[TGridSlot] of TStringGrid;
    lInputGrid: TStringGrid;
    lOld: array[TGridSlot] of HWND;
    lPanels: array[gsA..gsB] of TPanel;
    lPoint: LPARAM;
    lProbe: TGridRecreationMatrixProbe;
    lRect: TRect;
    lSlot: TGridSlot;

    procedure InstallForm(aForm: TForm);
    begin
      if aUseTms then
      begin
        TAccessibilityManager.Install(aForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
      end else begin
        TAccessibilityManager.Install(aForm);
      end;
    end;

    procedure NewGrid(aSlot: TGridSlot; aForm: TForm; aParent: TWinControl);
    var
      lGrid: TStringGrid;
    begin
      if aUseTms then
      begin
        lGrid := TAdvStringGrid.Create(aForm);
      end else begin
        lGrid := TStringGrid.Create(aForm);
      end;
      lGrids[aSlot] := lGrid;
      lGrid.Parent := aParent;
      lGrid.Align := alClient;
      lGrid.FixedCols := 0;
      lGrid.FixedRows := 0;
      lGrid.Cells[0, 0] := 'Grid ' + IntToStr(Ord(aSlot)) + ' first cell';
      lGrid.Cells[1, 0] := 'Grid ' + IntToStr(Ord(aSlot)) + ' second cell';
    end;

    procedure CheckCycle;
    var
      lCount: Integer;
      lExpectedGrid: TStringGrid;
      lFocus: HWND;
      lGrid: TStringGrid;
      lGridRoot: IRawElementProviderFragmentRoot;
      lItem: IRawElementProviderFragment;
      lProvider: IRawElementProviderSimple;
      lResolved: IRawElementProviderFragment;
      lSlot: TGridSlot;
      lValue: OleVariant;
    begin
      Application.ProcessMessages;
      lFocus := GetFocus;
      if not aUseTms and (aTarget = gtForm) and (aTrigger = trOpenEditor) and
        (aInitial in [ifOtherForm, ifNone]) then
      begin
        Assert.IsFalse(IsWindow(lEditorHwnd), 'Form recreation must retire the original editor.');
        Assert.IsTrue(IsChild(lGrids[gsA].Handle, lFocus),
          'VCL must restore keyboard focus to the replacement editor.');
        Assert.AreEqual<NativeInt>(0, lEvents.Count, 'The native editor must receive focus without a framework event.');
        Assert.AreEqual<LRESULT>(2468, SendMessage(lGrids[gsA].Handle, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));
        Assert.IsTrue(Supports(lApi.ReturnedProvider, IRawElementProviderFragmentRoot, lGridRoot));
        Assert.AreEqual(S_OK, lGridRoot.GetFocus(lResolved));
        Assert.AreEqual(cGridClass[aUseTms] + 'Cell', ProviderStringProperty(lResolved, UIA_ClassNamePropertyId));
        Assert.AreEqual(S_OK, (lResolved as IRawElementProviderSimple).GetPropertyValue(
          UIA_HasKeyboardFocusPropertyId, lValue));
        Assert.IsTrue(Boolean(lValue));
      end;
      lExpectedGrid := nil;
      for lSlot := Low(TGridSlot) to High(TGridSlot) do
      begin
        lGrid := lGrids[lSlot];
        if lGrid = nil then
        begin
          Continue;
        end;
        Assert.IsTrue(lGrid.HandleAllocated, 'The visible grid must have a live HWND.');
        Assert.AreEqual(lSlot in cReplaced[aTarget], lOld[lSlot] <> lGrid.Handle,
          'HWND replacement for grid ' + IntToStr(Ord(lSlot)));
        if (lOld[lSlot] <> lGrid.Handle) and (lFocus = lGrid.Handle) then
        begin
          lExpectedGrid := lGrid;
        end;
        lOld[lSlot] := lGrid.Handle;
      end;
      if (aInitial = ifGridA) and (((aTarget = gtGridB) and (aTrigger in [trDirect, trKey])) or
        ((aTarget = gtPanelB) and (aTrigger = trDirect))) then
      begin
        Assert.AreEqual<HWND>(lGrids[gsA].Handle, lFocus, 'The three bystander cases must leave focus on A.');
        Assert.IsNull(lExpectedGrid, 'The bystander cases must publish zero grid-item events.');
      end;
      if (aTarget = gtPopupOwner) and (aInitial = ifPopup) then
      begin
        if aRestorePopup then
        begin
          Assert.IsTrue(lExpectedGrid = lGrids[gsPopup], 'Focus must finish on the replaced popup grid.');
        end else begin
          Assert.AreEqual<HWND>(lEdit.Handle, lFocus, 'Owner recreation must leave focus on the main edit.');
          Assert.IsNull(lExpectedGrid, 'The owner/popup case must publish zero grid-item events.');
        end;
      end;
      if (lExpectedGrid = nil) and (lFocus = lInputGrid.Handle) and
        ((aTrigger = trSelect) or ((aTrigger = trMouse) and (lFocusHwnd <> lFocus))) then
      begin
        // An unchanged grid still publishes ordinary navigation or mouse entry.
        lExpectedGrid := lInputGrid;
      end;

      lCount := 0;
      for lProvider in lEvents do
      begin
        lItem := FragmentFromSimple(lProvider);
        if not ProviderStringProperty(lItem, UIA_ClassNamePropertyId).StartsWith(cGridClass[aUseTms]) then
        begin
          Continue;
        end;
        Inc(lCount);
        Assert.IsNotNull(lExpectedGrid, 'Unexpected grid item focus event: ' +
          ProviderStringProperty(lItem, UIA_NamePropertyId));
        Assert.AreEqual(cGridClass[aUseTms] + 'Cell', ProviderStringProperty(lItem, UIA_ClassNamePropertyId));
        Assert.AreEqual(lExpectedGrid.Cells[lExpectedGrid.Col, lExpectedGrid.Row],
          ProviderStringProperty(lItem, UIA_NamePropertyId));
        Assert.AreEqual<LRESULT>(2468, SendMessage(lExpectedGrid.Handle, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));
        Assert.IsTrue(Supports(lApi.ReturnedProvider, IRawElementProviderFragmentRoot, lGridRoot));
        Assert.AreEqual(S_OK, lGridRoot.GetFocus(lResolved));
        Assert.IsTrue(lResolved = lItem, 'The event must target the final focused item.');
      end;
      Assert.AreEqual<Integer>(Ord(lExpectedGrid <> nil), lCount, 'Grid item focus event count');
      lEvents.Clear;
    end;

  begin
    ResetManager;
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lEvents := TList<IRawElementProviderSimple>.Create;
    lProbe := TGridRecreationMatrixProbe.Create;
    lMain := TForm.Create(nil);
    lForeign := TForm.Create(nil);
    try
      lGrids[gsPopup] := nil;
      for lSlot := gsA to gsB do
      begin
        lPanels[lSlot] := TPanel.Create(lMain);
        lPanels[lSlot].Parent := lMain;
        lPanels[lSlot].Align := alTop;
        lPanels[lSlot].Height := 80;
        NewGrid(lSlot, lMain, lPanels[lSlot]);
      end;
      lEdit := TEdit.Create(lMain);
      lEdit.Parent := lMain;
      lEdit.Align := alBottom;
      lMain.ActiveControl := lEdit;
      lOtherEdit := TEdit.Create(lForeign);
      lOtherEdit.Parent := lForeign;
      lOtherEdit.Align := alBottom;
      lForeign.ActiveControl := lOtherEdit;
      lMain.Show;
      if aTarget = gtPopupOwner then
      begin
        lForeign.PopupMode := pmExplicit;
        lForeign.PopupParent := lMain;
        NewGrid(gsPopup, lForeign, lForeign);
        lForeign.ActiveControl := lGrids[gsPopup];
      end;
      lForeign.Show;
      lInputGrid := lGrids[aInput];
      if aRestorePopup then
      begin
        lProbe.AfterRun := procedure begin lGrids[gsPopup].SetFocus; end;
      end;
      case aTarget of
        gtGridA, gtRepeated: lProbe.Target := lGrids[gsA];
        gtGridB: lProbe.GridWithScrollBars := lGrids[gsB];
        gtPanelA: lProbe.Target := lPanels[gsA];
        gtPanelB: lProbe.Target := lPanels[gsB];
        gtForm, gtPopupOwner, gtNested: lProbe.Target := lMain;
      end;
      if aTarget = gtNested then
      begin
        lProbe.NestedGrid := lGrids[gsA];
        lProbe.Prior := lMain.WindowProc;
        lMain.WindowProc := lProbe.WindowProc;
      end;
      InstallForm(lMain);
      InstallForm(lForeign);
      lEditorHwnd := 0;
      if aTrigger = trOpenEditor then
      begin
        lGrids[gsA].Options := lGrids[gsA].Options + [goEditing];
        lGrids[gsA].SetFocus;
        lGrids[gsA].EditorMode := True;
        lEditorHwnd := GetFocus;
        Assert.IsTrue(IsChild(lGrids[gsA].Handle, lEditorHwnd), 'The native grid editor must open.');
      end;
      case aInitial of
        ifGridA:
          if lEditorHwnd = 0 then
          begin
            lGrids[gsA].SetFocus;
          end;
        ifGridB: lGrids[gsB].SetFocus;
        ifEdit: lEdit.SetFocus;
        ifOtherForm: lOtherEdit.SetFocus;
        ifNone: Winapi.Windows.SetFocus(0);
        ifPopup: lGrids[gsPopup].SetFocus;
      end;
      lFocusHwnd := GetFocus;
      case aInitial of
        ifGridA:
          if lEditorHwnd = 0 then
          begin
            Assert.AreEqual<HWND>(lGrids[gsA].Handle, lFocusHwnd);
          end else begin
            Assert.AreEqual<HWND>(lEditorHwnd, lFocusHwnd);
          end;
        ifGridB: Assert.AreEqual<HWND>(lGrids[gsB].Handle, lFocusHwnd);
        ifEdit: Assert.AreEqual<HWND>(lEdit.Handle, lFocusHwnd);
        ifOtherForm: Assert.AreEqual<HWND>(lOtherEdit.Handle, lFocusHwnd);
        ifNone: Assert.AreEqual<HWND>(0, lFocusHwnd);
        ifPopup: Assert.AreEqual<HWND>(lGrids[gsPopup].Handle, lFocusHwnd);
      end;
      if lEditorHwnd <> 0 then
      begin
        ShowWindow(lEditorHwnd, SW_SHOWNOACTIVATE);
        Assert.IsTrue(IsWindowVisible(lEditorHwnd));
        Assert.AreEqual<HWND>(lFocusHwnd, GetFocus);
      end;
      for lSlot := Low(TGridSlot) to High(TGridSlot) do
      begin
        if lGrids[lSlot] <> nil then
        begin
          lOld[lSlot] := lGrids[lSlot].Handle;
        end;
      end;
      lApi.RecordFocusProviders(lEvents);
      case aTrigger of
        trDirect, trOpenEditor:
          lProbe.Run;
        trMouse:
          begin
            lInputGrid.OnMouseDown := lProbe.MouseDown;
            lRect := lInputGrid.CellRect(0, 0);
            lPoint := MakeLParam((lRect.Left + lRect.Right) div 2, (lRect.Top + lRect.Bottom) div 2);
            try
              lInputGrid.Perform(WM_LBUTTONDOWN, MK_LBUTTON, lPoint);
            finally
              lInputGrid.Perform(WM_LBUTTONUP, 0, lPoint);
            end;
          end;
        trKey:
          begin
            lInputGrid.OnKeyDown := lProbe.KeyDown;
            lInputGrid.Perform(WM_KEYDOWN, VK_F2, 0);
          end;
        trEnter:
          begin
            lInputGrid.OnEnter := lProbe.Enter;
            lInputGrid.Perform(CM_ENTER, 0, 0);
          end;
        trSelect:
          begin
            lInputGrid.OnSelectCell := lProbe.SelectCell;
            lInputGrid.Perform(WM_KEYDOWN, VK_RIGHT, 0);
            Assert.AreEqual(1, lInputGrid.Col, 'The arrow move must select the second cell.');
          end;
      end;
      Assert.AreEqual(1, lProbe.Runs, 'The selected trigger must recreate its target.');
      CheckCycle;
      if aTarget = gtRepeated then
      begin
        lProbe.Runs := 0;
        lProbe.Run;
        CheckCycle;
      end;
    finally
      lApi.RecordFocusProviders(nil);
      ResetManager;
      lForeign.Free;
      lMain.Free;
      lProbe.Free;
      lEvents.Free;
    end;
  end;

begin
  lFailures := TStringList.Create;
  try
    for lTrigger := Low(TTrigger) to trOpenEditor do
    begin
      for lInitial := ifGridA to ifNone do
      begin
        try
          RunCase(lInitial, lTrigger);
        except
          on E: Exception do
          begin
            lFailures.Add(Format('%s from %s: %s', [GetEnumName(TypeInfo(TTrigger), Ord(lTrigger)),
              GetEnumName(TypeInfo(TInitialFocus), Ord(lInitial)), E.Message]));
          end;
        end;
      end;
    end;
    if aTarget = gtPopupOwner then
    begin
      RunCase(ifPopup, trDirect);
      RunCase(ifPopup, trKey, gsPopup, True);
      RunCase(ifPopup, trSelect, gsPopup, True);
    end;
    if aTarget in [gtGridA, gtGridB] then
    begin
      RunCase(ifGridA, trSelect);
      RunCase(ifGridB, trSelect, gsB);
      RunCase(ifGridB, trKey, gsB);
    end;
    Assert.IsTrue(lFailures.Count = 0, lFailures.Text);
  finally
    lFailures.Free;
  end;
end;

procedure TDeferredGridTestApi.FailNextFocus;
begin
  fFailNextFocus := True;
end;

function TDeferredGridTestApi.RaiseAutomationEvent(const aProvider: IRawElementProviderSimple; aEventId: EVENTID): HRESULT;
begin
  if fFailNextFocus and (aEventId = UIA_AutomationFocusChangedEventId) then
  begin
    fFailNextFocus := False;
    raise EInvalidOperation.Create('Intentional focus publication failure');
  end;
  Result := inherited RaiseAutomationEvent(aProvider, aEventId);
end;

procedure TDeferredGridFocusProbe.CaptureDeliveryException(aSender: TObject; aError: Exception);
begin
  Failure := aError.Message;
end;

procedure TDeferredGridFocusProbe.FilterMessage(var aMessage: TMsg; var aHandled: Boolean);
begin
  if aMessage.message = SwallowedMessage then
  begin
    Inc(SwallowedCount);
    aHandled := True;
  end;
end;

procedure TDeferredGridFocusProbe.GridWindowProc(var aMessage: TMessage);
begin
  Prior(aMessage);
  if (aMessage.Msg = WM_CREATE) and Assigned(AfterCreate) then
  begin
    AfterCreate;
  end else if (aMessage.Msg = WM_SETFOCUS) and Assigned(AfterFocus) then
  begin
    AfterFocus;
  end;
end;

procedure TDeferredGridFocusProbe.ModalTimer(aSender: TObject);
begin
  Timer.Enabled := False;
  try
    try
      ModalBody;
    except
      on E: Exception do
      begin
        Failure := E.ClassName + ': ' + E.Message;
      end;
    end;
  finally
    Dialog.ModalResult := mrOk;
  end;
end;

procedure TDeferredGridFocusProbe.OpenModal(aSender: TObject);
begin
  Dialog.ShowModal;
end;

procedure TDeferredGridFocusProbe.OpenModalOnKey(aSender: TObject; var aKey: Word; aShift: TShiftState);
begin
  if aKey = VK_F4 then
  begin
    OpenModal(aSender);
  end;
end;

procedure TDeferredGridFocusProbe.RaiseAfterRecreation(var aMessage: TMessage);
begin
  Prior(aMessage);
  if aMessage.Msg = CM_RECREATEWND then
  begin
    raise EInvalidOperation.Create('Intentional recreation failure');
  end;
end;

procedure InstallDeferredGridTestForm(aForm: TForm; aUseTms: Boolean);
begin
  if aUseTms then
  begin
    TAccessibilityManager.Install(aForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
  end else begin
    TAccessibilityManager.Install(aForm);
  end;
end;

function DeferredGridEventCount(const aEvents: TList<IRawElementProviderSimple>): Integer;
var
  lClass: string;
  lProvider: IRawElementProviderSimple;
begin
  Result := 0;
  for lProvider in aEvents do
  begin
    lClass := ProviderStringProperty(FragmentFromSimple(lProvider), UIA_ClassNamePropertyId);
    if (lClass = 'TStringGridCell') or (lClass = 'TAdvStringGridCell') then
    begin
      Inc(Result);
    end;
  end;
end;

procedure ClickDeferredGridTestCell(aGrid: TStringGrid; aCol, aRow: Integer; aDoubleClick: Boolean = False);
var
  lPoint: LPARAM;
  lRect: TRect;
begin
  lRect := aGrid.CellRect(aCol, aRow);
  lPoint := MakeLParam((lRect.Left + lRect.Right) div 2, (lRect.Top + lRect.Bottom) div 2);
  aGrid.Perform(WM_LBUTTONDOWN, MK_LBUTTON, lPoint);
  aGrid.Perform(WM_LBUTTONUP, 0, lPoint);
  if aDoubleClick then
  begin
    aGrid.Perform(WM_LBUTTONDBLCLK, MK_LBUTTON, lPoint);
    aGrid.Perform(WM_LBUTTONUP, 0, lPoint);
  end;
end;

procedure RecreateDeferredTestGrid(aGrid: TStringGrid; aRecreate: TWinControl);
var
  lOld: HWND;
begin
  lOld := aGrid.Handle;
  Assert.AreEqual<HWND>(lOld, GetFocus, 'Setup must give the grid native keyboard focus.');
  TWinControlAccess(aRecreate).RecreateWnd;
  Assert.AreNotEqual<HWND>(lOld, aGrid.Handle, 'The native grid window must be replaced.');
  Assert.AreEqual<HWND>(aGrid.Handle, GetFocus, 'The replacement must own native keyboard focus.');
end;

function ReadQueuedDeferredGridCheck(aCheckMessageId: UINT; out aMessage: TMsg; aRemove: UINT): Boolean;
begin
  Result := PeekMessage(aMessage, 0, aCheckMessageId, aCheckMessageId, aRemove) or
    PeekMessage(aMessage, 0, WM_APP + 1, WM_APP + 1, aRemove);
end;

procedure TAccessibilityManagerTests.HostedGridDeferredFocusChecksReplacement(aUseTms: Boolean; aScenario: Integer);
const
  cModalKey = 0;
  cModalDoubleClick = 1;
  cEmbeddedForm = 2;
  cFrame = 3;
  cRaise = 4;
  cDestroyGrid = 5;
  cDestroyForm = 6;
  cUninstall = 7;
  cPump = 8;
  cPumpAfterFocus = 9;
  cRaiseDelivery = 10;
  cApplicationMessage = 11;
  cLostRight = 12;
  cLostEntry = 13;
  cLostClick = 14;
  cLateCheck = 15;
  cApplicationMessageId = WM_APP + 1;
var
  lCheckMessageId: UINT;
  lQueuedCheck: TMsg;
  lTimerMessage: TMsg;
  lPriorMessageFilter: TMessageEvent;
  lApi: IDeferredGridTestApi;
  lDeadline: UInt64;
  lEdit: TEdit;
  lEvents: TList<IRawElementProviderSimple>;
  lFocusBeforeDispatch: HWND;
  lFocusMessagesAfterPump: Integer;
  lGrid, lDialogGrid: TStringGrid;
  lOldGrid: HWND;
  lHost, lEmbedded: TForm;
  lParent: TWinControl;
  lPostFocusEdit: TEdit;
  lPriorException: TExceptionEvent;
  lProbe: TDeferredGridFocusProbe;
  lPumped: Boolean;
  lRaised: Boolean;

  procedure CheckRecoveredFocus(const aCellName: string);
  begin
    Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'One item focus event when the next action settles the check.');
    Assert.AreEqual(aCellName, ProviderStringProperty(FragmentFromSimple(lEvents.Last), UIA_NamePropertyId));
    Application.ProcessMessages;
    Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'A later pump must not publish the item again.');
    lEvents.Clear;
  end;

  procedure ExerciseCheckDelivery;
  begin
    if aScenario in [cLostEntry, cLostClick] then
    begin
      lPostFocusEdit.SetFocus;
      lEvents.Clear;
    end;
    Assert.IsTrue(ReadQueuedDeferredGridCheck(lCheckMessageId, lQueuedCheck, PM_NOREMOVE), 'A deferred check must be queued.');
    lPriorMessageFilter := Application.OnMessage;
    try
      Application.OnMessage := lProbe.FilterMessage;
      if aScenario = cApplicationMessage then
      begin
        lProbe.SwallowedMessage := cApplicationMessageId;
        Assert.IsTrue(PostMessage(lHost.Handle, cApplicationMessageId, 0, 0));
        Application.ProcessMessages;
        Assert.AreEqual(1, lProbe.SwallowedCount, 'The filter must receive only the application message.');
        CheckRecoveredFocus('First cell');
        Exit;
      end;
      if aScenario <> cLateCheck then
      begin
        lProbe.SwallowedMessage := lQueuedCheck.message;
        Application.ProcessMessages;
        Assert.AreEqual(1, lProbe.SwallowedCount, 'The application filter must consume the deferred check.');
        Assert.AreEqual(0, DeferredGridEventCount(lEvents), 'The discarded check must not publish.');
      end;
    finally
      Application.OnMessage := lPriorMessageFilter;
    end;
    case aScenario of
      cLostEntry:
        begin
          lGrid.SetFocus;
          CheckRecoveredFocus('First cell');
        end;
      cLostClick:
        begin
          ClickDeferredGridTestCell(lGrid, 0, 1);
          CheckRecoveredFocus('Click target');
        end;
    else
      if aScenario = cLateCheck then
      begin
        Assert.IsTrue(ReadQueuedDeferredGridCheck(lCheckMessageId, lQueuedCheck, PM_REMOVE), 'Save the original check for late delivery.');
      end;
      lGrid.Perform(WM_KEYDOWN, VK_RIGHT, 0);
      CheckRecoveredFocus('Second cell');
      if aScenario = cLateCheck then
      begin
        DispatchMessage(lQueuedCheck);
        Assert.AreEqual(0, DeferredGridEventCount(lEvents), 'Late delivery must not publish the item again.');
      end;
      lPostFocusEdit.SetFocus;
      lEvents.Clear;
      lGrid.SetFocus;
      CheckRecoveredFocus('Second cell');
      ClickDeferredGridTestCell(lGrid, 0, 1);
      CheckRecoveredFocus('Click target');
    end;
  end;

  function NewGrid(aParent: TWinControl): TStringGrid;
  begin
    if aUseTms then
    begin
      Result := TAdvStringGrid.Create(aParent);
    end else begin
      Result := TStringGrid.Create(aParent);
    end;
    Result.Parent := aParent;
    Result.Align := alTop;
    Result.FixedRows := 0;
    Result.FixedCols := 0;
    Result.Cells[0, 0] := 'First cell';
    Result.Cells[1, 0] := 'Second cell';
    Result.Cells[2, 0] := 'Third cell';
    Result.Cells[0, 1] := 'Click target';
  end;

  procedure RunModal;
  begin
    lProbe.Dialog := TForm.Create(lHost);
    lEdit := TEdit.Create(lProbe.Dialog);
    lEdit.Parent := lProbe.Dialog;
    lEdit.Align := alBottom;
    lProbe.Dialog.ActiveControl := lEdit;
    lDialogGrid := NewGrid(lProbe.Dialog);
    lProbe.Timer := TTimer.Create(lProbe.Dialog);
    lProbe.Timer.Interval := 50;
    lProbe.ModalBody := procedure
      begin
        InstallDeferredGridTestForm(lProbe.Dialog, aUseTms);
        lEvents.Clear;
        lDialogGrid.SetFocus;
        Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'Ordinary entry into the modal grid');
        lEvents.Clear;
        lDialogGrid.Perform(WM_KEYDOWN, VK_RIGHT, 0);
        Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'Ordinary Right before recreation');
        lEvents.Clear;
        RecreateDeferredTestGrid(lDialogGrid, lDialogGrid);
        Application.ProcessMessages;
        Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'Replacement focus must publish inside the modal loop.');
        lEvents.Clear;
        lDialogGrid.Perform(WM_KEYDOWN, VK_RIGHT, 0);
        Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'Right after recreation');
        lEvents.Clear;
        ClickDeferredGridTestCell(lDialogGrid, 0, 1);
        Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'Click after recreation');
        lEdit.SetFocus;
        lEvents.Clear;
        lDialogGrid.SetFocus;
        Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'Keyboard re-entry after recreation');
      end;
    lProbe.Timer.OnTimer := lProbe.ModalTimer;
    if aScenario = cModalDoubleClick then
    begin
      lGrid.OnDblClick := lProbe.OpenModal;
      ClickDeferredGridTestCell(lGrid, 0, 0, True);
    end else begin
      lGrid.OnKeyDown := lProbe.OpenModalOnKey;
      lGrid.Perform(WM_KEYDOWN, VK_F4, 0);
    end;
    Assert.IsFalse(lProbe.Timer.Enabled, 'The modal body must run.');
    Assert.AreEqual('', lProbe.Failure);
  end;

begin
  ResetManager;
  lApi := TDeferredGridTestApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lEvents := TList<IRawElementProviderSimple>.Create;
  lHost := TForm.Create(nil);
  lProbe := TDeferredGridFocusProbe.Create;
  lPostFocusEdit := nil;
  try
    lCheckMessageId := RegisterWindowMessage('MaxLogic.Accessibility.HostedGridFocusCheck');
    Assert.IsTrue(lCheckMessageId >= $C000);
    lParent := lHost;
    if aScenario = cEmbeddedForm then
    begin
      lEmbedded := TForm.Create(lHost);
      lEmbedded.BorderStyle := bsNone;
      lEmbedded.Parent := lHost;
      lEmbedded.Align := alClient;
      lEmbedded.Visible := True;
      lParent := lEmbedded;
    end else if aScenario = cFrame then
    begin
      lParent := TFrame.Create(lHost);
      lParent.Parent := lHost;
      lParent.Align := alClient;
    end;
    lGrid := NewGrid(lParent);
    if (aUseTms and (aScenario in [cDestroyGrid, cDestroyForm])) or
      (aScenario in [cLostRight, cLostEntry, cLostClick, cLateCheck]) then
    begin
      lPostFocusEdit := TEdit.Create(lHost);
      lPostFocusEdit.Parent := lHost;
      lPostFocusEdit.Align := alBottom;
    end;
    lHost.Show;
    InstallDeferredGridTestForm(lHost, aUseTms);
    lGrid.SetFocus;
    Application.ProcessMessages;
    lApi.RecordFocusProviders(lEvents);
    if aScenario in [cModalKey, cModalDoubleClick] then
    begin
      RunModal;
      Exit;
    end;

    if aScenario = cRaise then
    begin
      lProbe.Prior := lHost.WindowProc;
      lHost.WindowProc := lProbe.RaiseAfterRecreation;
      lRaised := False;
      try
        try
          TWinControlAccess(lHost).RecreateWnd;
        except
          on E: EInvalidOperation do
          begin
            lRaised := E.Message = 'Intentional recreation failure';
          end;
        end;
      finally
        lHost.WindowProc := lProbe.Prior;
      end;
      Assert.IsTrue(lRaised, 'The recreation dispatch must raise.');
    end else if aScenario = cPump then
    begin
      lPumped := False;
      lProbe.Prior := lGrid.WindowProc;
      lProbe.AfterCreate := procedure
        begin
          if csRecreating in lGrid.ControlState then
          begin
            lPumped := True;
            Application.ProcessMessages;
            Assert.AreEqual(0, DeferredGridEventCount(lEvents), 'A nested pump must not publish during native recreation.');
          end;
        end;
      lGrid.WindowProc := lProbe.GridWindowProc;
      try
        RecreateDeferredTestGrid(lGrid, lGrid);
      finally
        lGrid.WindowProc := lProbe.Prior;
      end;
      Assert.IsTrue(lPumped, 'The nested pump must run while the grid is recreating.');
    end else if aScenario = cPumpAfterFocus then
    begin
      lPumped := False;
      lFocusMessagesAfterPump := 0;
      lOldGrid := lGrid.Handle;
      lProbe.Prior := lGrid.WindowProc;
      lProbe.AfterFocus := procedure
        begin
          if lPumped then
          begin
            Inc(lFocusMessagesAfterPump);
          end else if csRecreating in lGrid.ControlState then
          begin
            if (lGrid.Handle <> lOldGrid) and (GetFocus = lGrid.Handle) then
            begin
              lPumped := True;
              Application.ProcessMessages;
              Assert.AreEqual(0, DeferredGridEventCount(lEvents), 'The replacement already owns focus during the pump.');
            end;
          end;
        end;
      lGrid.WindowProc := lProbe.GridWindowProc;
      try
        RecreateDeferredTestGrid(lGrid, lHost);
      finally
        lGrid.WindowProc := lProbe.Prior;
      end;
      Assert.IsTrue(lPumped, 'Pump after focus reaches the replacement, while the form is still recreating.');
      Assert.AreEqual(0, lFocusMessagesAfterPump, 'The timer case must have no later focus message to re-arm it.');
    end else if aScenario in [cDestroyGrid, cDestroyForm, cUninstall] then
    begin
      RecreateDeferredTestGrid(lGrid, lGrid);
      Application.ProcessMessages;
      Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'Control recreation must publish when dispatch is allowed.');
      lEvents.Clear;
      lProbe.Prior := lGrid.WindowProc;
      lProbe.AfterCreate := procedure
        begin
          Assert.IsTrue(ReadQueuedDeferredGridCheck(lCheckMessageId, lQueuedCheck, PM_REMOVE), 'The check must be posted during recreation.');
          DispatchMessage(lQueuedCheck);
          Assert.AreEqual(0, DeferredGridEventCount(lEvents), 'Dispatch during recreation must park the check.');
        end;
      lGrid.WindowProc := lProbe.GridWindowProc;
      try
        RecreateDeferredTestGrid(lGrid, lGrid);
      finally
        lGrid.WindowProc := lProbe.Prior;
      end;
    end else begin
      RecreateDeferredTestGrid(lGrid, lGrid);
    end;

    lFocusBeforeDispatch := GetFocus;
    Assert.AreEqual(0, DeferredGridEventCount(lEvents), 'Replacement must wait for the posted check.');
    if aScenario in [cApplicationMessage, cLostRight, cLostEntry, cLostClick, cLateCheck] then
    begin
      ExerciseCheckDelivery;
      Exit;
    end;
    if lPostFocusEdit <> nil then
    begin
      // TMS native focus loss reads cell storage that may already be freed during grid destruction.
      // Transfer HWND focus synchronously, leaving the manager check queued until after teardown.
      lPostFocusEdit.SetFocus;
      Assert.AreEqual<HWND>(lPostFocusEdit.Handle, GetFocus);
    end;
    if aScenario = cRaiseDelivery then
    begin
      lPriorException := Application.OnException;
      Application.OnException := lProbe.CaptureDeliveryException;
      try
        lApi.FailNextFocus;
        Application.ProcessMessages;
      finally
        Application.OnException := lPriorException;
      end;
      Assert.AreEqual('Intentional focus publication failure', lProbe.Failure);
      Assert.AreEqual(0, DeferredGridEventCount(lEvents));
      lGrid.Perform(WM_KEYDOWN, VK_RIGHT, 0);
      Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'The failed dispatch must release the pending token.');
      Exit;
    end;
    if aScenario in [cDestroyGrid, cDestroyForm, cUninstall] then
    begin
      Assert.IsTrue(ReadQueuedDeferredGridCheck(lCheckMessageId, lQueuedCheck, PM_NOREMOVE), 'A real check must be queued at teardown.');
      lDeadline := GetTickCount64 + 1000;
      while not PeekMessage(lTimerMessage, lQueuedCheck.hwnd, WM_TIMER, WM_TIMER, PM_REMOVE) do
      begin
        Assert.IsTrue(GetTickCount64 < lDeadline, 'The parked check must have armed the retry timer.');
        Sleep(10);
      end;
      case aScenario of
        cDestroyGrid: FreeAndNil(lGrid);
        cDestroyForm: FreeAndNil(lHost);
        cUninstall:
          begin
            // Keep a covering application hook so uninstall must passivate the grid hook.
            lProbe.AfterCreate := nil;
            lProbe.Prior := lGrid.WindowProc;
            lGrid.WindowProc := lProbe.GridWindowProc;
            TAccessibilityManager.Uninstall;
          end;
      end;
      Assert.IsFalse(PeekMessage(lTimerMessage, 0, lQueuedCheck.message, lQueuedCheck.message, PM_NOREMOVE),
        'Teardown must remove the queued check.');
      // A recipient may have already taken the check out of the queue before teardown.
      lPriorException := Application.OnException;
      Application.OnException := lProbe.CaptureDeliveryException;
      try
        DispatchMessage(lQueuedCheck);
      finally
        Application.OnException := lPriorException;
      end;
      Assert.AreEqual('', lProbe.Failure, 'A stale check must not access the torn-down grid.');
      // Pumping first would allow an abandoned timer to turn itself off.
      Sleep(60);
      Assert.IsFalse(PeekMessage(lTimerMessage, lQueuedCheck.hwnd, WM_TIMER, WM_TIMER, PM_NOREMOVE),
        'The dispatcher retry timer must be disarmed at teardown.');
    end;
    Application.ProcessMessages;
    if aScenario = cPumpAfterFocus then
    begin
      lDeadline := GetTickCount64 + 1000;
      while (DeferredGridEventCount(lEvents) = 0) and (GetTickCount64 < lDeadline) do
      begin
        Sleep(10);
        Application.ProcessMessages;
      end;
    end;
    if aScenario in [cDestroyGrid, cDestroyForm, cUninstall] then
    begin
      Assert.AreEqual(0, DeferredGridEventCount(lEvents), 'Torn-down installs must discard pending checks.');
    end else begin
      Assert.AreEqual<HWND>(lGrid.Handle, lFocusBeforeDispatch);
      Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'One focus event after the replacement settles');
      lEvents.Clear;
      lGrid.Perform(WM_KEYDOWN, VK_RIGHT, 0);
      Assert.AreEqual(1, DeferredGridEventCount(lEvents), 'Subsequent navigation must publish synchronously.');
    end;
  finally
    lApi.RecordFocusProviders(nil);
    ResetManager;
    lHost.Free;
    lProbe.Free;
    lEvents.Free;
  end;
end;

procedure TAccessibilityManagerTests.FormRecreationIsSafeWhenAChildIsDestroyedDuringTheTransaction;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridProvider: IRawElementProviderSimple;
  lMessage: TMessage;
  lProbe: TDestroyControlOnRecreateProbe;
  lRootProvider: IRawElementProviderSimple;
  lValue: OleVariant;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  lProbe := TDestroyControlOnRecreateProbe.Create;
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lGridProvider := SimpleProvider(FirstChildFragment(FragmentFromSimple(lRootProvider)));
    lProbe.Control := lGrid;
    lProbe.Prior := lForm.WindowProc;
    lForm.WindowProc := lProbe.WindowProc;

    TWinControlAccess(lForm).RecreateWnd;
    lForm.HandleNeeded;

    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lGridProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(Integer(lForm.Handle),
      Integer(ProviderNativeWindowHandle(FragmentFromSimple(lRootProvider))));
    lForm.WindowProc := lProbe.Prior;
    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lForm.WindowProc(lMessage);
    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.IsTrue(lApi.ReturnedProvider = lRootProvider);
  finally
    if (lForm <> nil) and Assigned(lProbe.Prior) then
    begin
      lForm.WindowProc := lProbe.Prior;
    end;
    lForm.Free;
    lProbe.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ContainerRecreationDoesNotOverwriteFormRootHandle;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lMessage: TMessage;
  lPanel: TPanel;
  lRootProvider: IRawElementProviderSimple;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.TabStop := False;
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.Caption := 'Panel content';
    lForm.HandleNeeded;
    lPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));

    TWinControlAccess(lPanel).RecreateWnd;
    lPanel.HandleNeeded;

    Assert.AreEqual(Integer(lForm.Handle),
      Integer(ProviderNativeWindowHandle(FragmentFromSimple(lRootProvider))));
    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lForm.WindowProc(lMessage);
    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.IsTrue(lApi.ReturnedProvider = lRootProvider);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeButtonCaptionPublishesNameChangeOnce;
var
  lApi: IManagerTestUiaApi;
  lButton: TButton;
  lButtonProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lForm: TForm;
  lRootProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Caption := 'Initial action';
    lForm.HandleNeeded;
    lButton.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lButtonProvider := SimpleProvider(FirstChildFragment(FragmentFromSimple(lRootProvider)));

    lButton.Caption := 'Updated action';
    if Assigned(Application.OnIdle) then
    begin
      lDone := True;
      Application.OnIdle(Application, lDone);
    end;

    Assert.AreEqual('Updated action',
      ProviderStringProperty(FragmentFromSimple(lButtonProvider), UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_NamePropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.AreEqual('Initial action', string(lApi.LastPropertyChangedOldValue));
    Assert.AreEqual('Updated action', string(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lButtonProvider);
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_NAMECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lButton.Handle, lWinEvents.LastHwnd);

    lButton.Caption := 'Updated action';
    if Assigned(Application.OnIdle) then
    begin
      lDone := True;
      Application.OnIdle(Application, lDone);
    end;
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);

    TAccessibilityManager.Uninstall;
    lButton.Caption := 'After uninstall';
    if Assigned(Application.OnIdle) then
    begin
      lDone := True;
      Application.OnIdle(Application, lDone);
    end;
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeNonWindowedHintPublishesHelpTextChangeOnce;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean;
  lForm: TForm;
  lLabel: TLabel;
  lLabelProvider: IRawElementProviderSimple;
  lRootProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := 'Status';
    lLabel.Hint := 'Initial status help';
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lLabelProvider := SimpleProvider(FirstChildFragment(FragmentFromSimple(lRootProvider)));

    lLabel.Hint := 'Updated status help';
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual('Updated status help',
      ProviderStringProperty(FragmentFromSimple(lLabelProvider), UIA_HelpTextPropertyId));
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_HelpTextPropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.AreEqual('Initial status help', string(lApi.LastPropertyChangedOldValue));
    Assert.AreEqual('Updated status help', string(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lLabelProvider);
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_DESCRIPTIONCHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lForm.Handle, lWinEvents.LastHwnd);

    lLabel.Hint := 'Updated status help';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeMaskingProtectsOldAndNewEditPayloadsAndKeepsNativeRoutes;
const
  cOldMarker = 'SyntheticOldMaskedMarker';
  cNewMarker = 'SyntheticNewMaskedMarker';
var
  lApi: IManagerTestUiaApi;
  lBefore: TMsaaControlSnapshot;
  lCalls: Integer;
  lDone: Boolean;
  lEdit: TEdit;
  lExposed: Boolean;
  lForm: TForm;
  lMessage: TMessage;
begin
  ResetManager;
  lExposed := TAccessibilityEditProtection.ProcessAllowsReadback;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Name := 'ProtectedEdit';
    lEdit.Text := cOldMarker;
    lForm.HandleNeeded;
    lEdit.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    lCalls := lApi.PropertyChangedCalls;
    lEdit.PasswordChar := '*';
    lEdit.HandleNeeded;
    lEdit.Text := cNewMarker;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(lExposed, Pos(cOldMarker, VarToStr(lApi.LastPropertyChangedOldValue)) > 0);
    Assert.AreEqual(lExposed, Pos(cNewMarker, VarToStr(lApi.LastPropertyChangedNewValue)) > 0);
    if not lExposed then
    begin
      Assert.AreEqual(lCalls + 1, lApi.PropertyChangedCalls);
      Assert.AreEqual(UIA_NamePropertyId, lApi.LastPropertyChangedPropertyId);
      Assert.AreEqual('', VarToStr(lApi.LastPropertyChangedOldValue));
      Assert.AreEqual('ProtectedEdit', VarToStr(lApi.LastPropertyChangedNewValue));
    end;

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 31;
    lMessage.LParam := UiaRootObjectId;
    lEdit.WindowProc(lMessage);
    Assert.AreEqual(0, lApi.ReturnCalls);
    lBefore := CaptureNativeMsaaSnapshot(lEdit);
    Assert.AreEqual<HWND>(lEdit.Handle, lBefore.fHwnd);

    lCalls := lApi.PropertyChangedCalls;
    lEdit.PasswordChar := #0;
    lEdit.Text := 'Ordinary value';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsTrue(lApi.PropertyChangedCalls > lCalls);
    Assert.AreEqual('Ordinary value', VarToStr(lApi.LastPropertyChangedNewValue));
    Assert.AreEqual(lExposed, Pos(cNewMarker, VarToStr(lApi.LastPropertyChangedOldValue)) > 0);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeMaskedEditPublishesAssociatedLabelNameChanges;
var
  lApi: IManagerTestUiaApi;
  lCalls: Integer;
  lDone: Boolean;
  lEdit: TEdit;
  lEditProvider: IRawElementProviderSimple;
  lForm: TForm;
  lLabel: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lNewName: string;
  lOldName: string;
  lRoot: IRawElementProviderSimple;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.CreateNew(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := 'Password';
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.PasswordChar := '*';
    lEdit.Text := 'SyntheticLabelEventMaskedMarker';
    lLabel.FocusControl := lEdit;
    lForm.HandleNeeded;
    lEdit.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lEditProvider));
    lCalls := 0;
    lApi.WatchPropertyChanges(
      procedure(aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID; aOldValue, aNewValue: OleVariant)
      begin
        if (aProvider = lEditProvider) and (aPropertyId = UIA_NamePropertyId) then
        begin
          Inc(lCalls);
          lOldName := VarToStr(aOldValue);
          lNewName := VarToStr(aNewValue);
        end;
      end);

    lLabel.Caption := 'New password';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lCalls, 'The masked edit publishes NameChanged');
    Assert.AreEqual('Password', lOldName);
    Assert.AreEqual('New password', lNewName);

    lEdit.PasswordChar := #0;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lCalls, 'Unmasking does not change the associated name');
  finally
    lApi.WatchPropertyChanges(nil);
    lForm.Free;
    ResetManager;
  end;
end;

procedure TMatrixEdit.CreateParams(var aParams: TCreateParams);
begin
  inherited CreateParams(aParams);
  if fStyle then
  begin
    aParams.Style := aParams.Style or ES_PASSWORD;
  end;
end;

procedure TMatrixEdit.WndProc(var aMessage: TMessage);
begin
  if fReply and (aMessage.Msg = EM_GETPASSWORDCHAR) then
  begin
    aMessage.Result := Ord('*');
    Exit;
  end;
  inherited WndProc(aMessage);
end;

function TMatrixWrapper.ReadText: string;
begin
  if fEdit <> nil then
  begin
    Exit(fEdit.Text);
  end;
  Result := fText;
end;

const
  cMatrixGetterExceptionMarker = 'MatrixMaskedGetterFailure26X';

constructor TMatrixItems.Create(aOwner: TComponent);
begin
  inherited;
  fItems := TStringList.Create;
end;

destructor TMatrixItems.Destroy;
begin
  fItems.Free;
  inherited;
end;

function TMatrixThrowingText.ReadText: string;
begin
  raise EInvalidOperation.Create(cMatrixGetterExceptionMarker);
end;

function TMatrixThrowingText.ReadPassword: Boolean;
begin
  Result := True;
end;

function TMatrixEditText.ReadEditText: string;
begin
  Result := fEdit.Text;
end;

procedure TMatrixWrapper.WriteText(const aValue: string);
begin
  if fEdit <> nil then
  begin
    fEdit.Text := aValue;
  end else begin
    fText := aValue;
  end;
  Perform(CM_TEXTCHANGED, 0, 0);
end;

constructor TMatrixPanel.Create(aOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle - [csAcceptsControls];
  fEdit := TEdit.Create(Self);
  fEdit.Parent := Self;
end;

function TMatrixPanel.ReadText: string;
begin
  Result := fEdit.Text;
end;

procedure TMatrixPanel.WriteText(const aValue: string);
begin
  fEdit.Text := aValue;
end;

function TMatrixComposite.ReadPassword: Boolean;
begin
  Result := fEdit.PasswordChar <> #0;
end;

procedure TMatrixComposite.WritePassword(aValue: Boolean);
begin
  if aValue then
  begin
    fEdit.PasswordChar := '*';
  end else begin
    fEdit.PasswordChar := #0;
  end;
end;

function TMatrixPublicChar.ReadPasswordChar: Char;
begin
  Result := fEdit.PasswordChar;
end;

procedure TMatrixPublicChar.WritePasswordChar(aValue: Char);
begin
  fEdit.PasswordChar := aValue;
end;

function CreateMatrixControl(aForm: TForm; const aShape: string): TWinControl;
var
  lContainer: TWinControl;
  lWrapper: TMatrixWrapper;
begin
  if aShape = 'edit' then
  begin
    Result := TEdit.Create(aForm);
  end else if aShape = 'memo' then
  begin
    Result := TMemo.Create(aForm);
  end else if aShape = 'combonative' then
  begin
    Result := TComboBox.Create(aForm);
  end else if aShape = 'comboex' then
  begin
    Result := TComboBoxEx.Create(aForm);
    Result.TabStop := False;
  end else if aShape = 'curvy' then
  begin
    Result := TCurvyEdit.Create(aForm);
  end else if (aShape = 'combotext') or (aShape = 'comboitem') then
  begin
    Result := TMatrixCombo.Create(aForm);
  end else if (aShape = 'native') or (aShape = 'style') or (aShape = 'message') then
  begin
    Result := TMatrixEdit.Create(aForm);
  end else if (aShape = 'containerstyle') or (aShape = 'containernative') or
    (aShape = 'containerchar') or (aShape = 'containerboolean') then
  begin
    Result := TMatrixContainerEdit.Create(aForm);
    Result.ControlStyle := Result.ControlStyle + [csAcceptsControls];
  end else begin
    if aShape = 'char' then
    begin
      lWrapper := TMatrixChar.Create(aForm);
      lWrapper.ControlStyle := lWrapper.ControlStyle + [csAcceptsControls];
    end else if aShape = 'wide' then
    begin
      lWrapper := TMatrixWide.Create(aForm);
    end else if aShape = 'ansi' then
    begin
      lWrapper := TMatrixAnsi.Create(aForm);
    end else if aShape = 'string' then
    begin
      lWrapper := TMatrixString.Create(aForm);
    end else if aShape = 'boolean' then
    begin
      lWrapper := TMatrixBoolean.Create(aForm);
    end else if aShape = 'ispassword' then
    begin
      lWrapper := TMatrixIsPassword.Create(aForm);
    end else if aShape = 'mode' then
    begin
      lWrapper := TMatrixMode.Create(aForm);
    end else if aShape = 'composite' then
    begin
      lWrapper := TMatrixComposite.Create(aForm);
    end else if aShape = 'public' then
    begin
      lWrapper := TMatrixPublicChar.Create(aForm);
    end else if aShape = 'itemschild' then
    begin
      lWrapper := TMatrixItems.Create(aForm);
    end else begin
      lWrapper := TMatrixWrapper.Create(aForm);
    end;
    if (aShape = 'char') or (aShape = 'composite') or (aShape = 'public') or (aShape = 'nested') or
      (aShape = 'itemschild') then
    begin
      lContainer := lWrapper;
      if aShape = 'nested' then
      begin
        lContainer := TCustomControl.Create(aForm);
        lContainer.Parent := lWrapper;
      end;
      lWrapper.fEdit := TEdit.Create(aForm);
      lWrapper.fEdit.Parent := lContainer;
    end;
    Result := lWrapper;
  end;
  Result.Parent := aForm;
  Result.Name := 'MatrixInput';
  Result.Hint := 'Safe matrix help';
  Result.ShowHint := True;
end;

procedure SetMatrixText(aControl: TWinControl; const aShape, aText: string);
var
  lCombo: TComboBox;
begin
  if aControl is TCurvyEdit then
  begin
    (aControl as TCurvyEdit).Text := aText;
  end else if aControl is TComboBoxEx then
  begin
    aControl.HandleNeeded;
    (aControl as TComboBoxEx).Text := aText;
  end else if aControl is TComboBox then
  begin
    lCombo := aControl as TComboBox;
    if aShape = 'comboitem' then
    begin
      if lCombo.Items.Count = 0 then
      begin
        lCombo.Items.Add(aText);
      end else begin
        lCombo.Items[0] := aText;
      end;
      lCombo.ItemIndex := 0;
    end else begin
      lCombo.Text := aText;
    end;
  end else if aControl is TMatrixWrapper then
  begin
    TMatrixWrapper(aControl).Text := aText;
  end else begin
    TCustomEdit(aControl).Text := aText;
  end;
end;

procedure SetMatrixMask(aControl: TWinControl; const aShape: string; aMasked: Boolean);
var
  ch: Char;
  lComboInfo: TComboBoxInfo;
  lNative: HWND;
  lStyle: NativeInt;
begin
  ch := #0;
  if aMasked then
  begin
    ch := '*';
  end;
  if (aShape = 'style') or (aShape = 'containerstyle') then
  begin
    TMatrixEdit(aControl).fStyle := aMasked;
    if aControl.HandleAllocated then
    begin
      lStyle := GetWindowLongPtr(aControl.Handle, GWL_STYLE) and not ES_PASSWORD;
      if aMasked then
      begin
        lStyle := lStyle or ES_PASSWORD;
      end else begin
        SendMessage(aControl.Handle, EM_SETPASSWORDCHAR, 0, 0);
      end;
      SetWindowLongPtr(aControl.Handle, GWL_STYLE, lStyle);
    end;
  end else if aShape = 'message' then
  begin
    TMatrixEdit(aControl).fReply := aMasked;
  end else if aShape = 'native' then
  begin
    SendMessage(aControl.Handle, EM_SETPASSWORDCHAR, Ord(ch), 0);
  end else if aShape = 'containernative' then
  begin
    SendMessage(aControl.Handle, EM_SETPASSWORDCHAR, Ord(ch), 0);
    // Isolate the native password character from the native password style.
    lStyle := GetWindowLongPtr(aControl.Handle, GWL_STYLE) and not ES_PASSWORD;
    SetWindowLongPtr(aControl.Handle, GWL_STYLE, lStyle);
    Assert.AreEqual<NativeInt>(Ord(ch), SendMessage(aControl.Handle, EM_GETPASSWORDCHAR, 0, 0));
  end else if aShape = 'curvy' then
  begin
    (aControl as TCurvyEdit).PasswordChar := ch;
  end else if aShape = 'comboex' then
  begin
    lNative := HWND(SendMessage(aControl.Handle, CBEM_GETEDITCONTROL, 0, 0));
    Assert.AreNotEqual<HWND>(0, lNative);
    SendMessage(lNative, EM_SETPASSWORDCHAR, Ord(ch), 0);
    Assert.AreEqual<LRESULT>(Ord(ch), SendMessage(lNative, EM_GETPASSWORDCHAR, 0, 0));
  end else if aShape = 'richchild' then
  begin
    lNative := GetWindow(aControl.Handle, GW_CHILD);
    if lNative = 0 then
    begin
      lNative := CreateWindowEx(0, 'RICHEDIT50W', PChar(TMatrixWrapper(aControl).Text), WS_CHILD,
        0, 0, 100, 24, aControl.Handle, 0, HInstance, nil);
    end;
    Assert.AreNotEqual<HWND>(0, lNative);
    SendMessage(lNative, EM_SETPASSWORDCHAR, Ord(ch), 0);
    Assert.AreEqual<LRESULT>(Ord(ch), SendMessage(lNative, EM_GETPASSWORDCHAR, 0, 0));
  end else if aShape = 'combonative' then
  begin
    lComboInfo := Default(TComboBoxInfo);
    lComboInfo.cbSize := SizeOf(lComboInfo);
    Assert.IsTrue(GetComboBoxInfo(aControl.Handle, lComboInfo));
    Assert.AreNotEqual<HWND>(0, lComboInfo.hwndItem);
    SendMessage(lComboInfo.hwndItem, EM_SETPASSWORDCHAR, Ord(ch), 0);
  end else if (aShape = 'combotext') or (aShape = 'comboitem') then
  begin
    (aControl as TMatrixCombo).PasswordChar := ch;
  end else if (aShape = 'edit') or (aShape = 'memo') or (aShape = 'containerchar') then
  begin
    TMatrixEdit(aControl).PasswordChar := ch;
  end else if aShape = 'containerboolean' then
  begin
    (aControl as TMatrixContainerEdit).Password := aMasked;
  end else if aShape = 'char' then
  begin
    TMatrixChar(aControl).PasswordChar := ch;
    TMatrixChar(aControl).fEdit.PasswordChar := ch;
  end else if aShape = 'wide' then
  begin
    TMatrixWide(aControl).PasswordChar := ch;
  end else if aShape = 'ansi' then
  begin
    TMatrixAnsi(aControl).PasswordChar := AnsiChar(ch);
  end else if aShape = 'string' then
  begin
    TMatrixString(aControl).PasswordChar := ch;
  end else if aShape = 'composite' then
  begin
    TMatrixComposite(aControl).Password := aMasked;
  end else if aShape = 'public' then
  begin
    TMatrixPublicChar(aControl).PasswordChar := ch;
    // PasswordChar can recreate a hidden edit's HWND. Exercise the allocated composite route.
    TMatrixPublicChar(aControl).fEdit.HandleNeeded;
  end else if (aShape = 'nested') or (aShape = 'itemschild') then
  begin
    TMatrixWrapper(aControl).fEdit.PasswordChar := ch;
    TMatrixWrapper(aControl).fEdit.HandleNeeded;
  end else if (aShape = 'childwindow') or (aShape = 'childstyle') then
  begin
    lNative := GetWindow(aControl.Handle, GW_CHILD);
    if lNative = 0 then
    begin
      lNative := CreateWindowEx(0, 'EDIT', nil, WS_CHILD, 0, 0, 0, 0, aControl.Handle, 0, HInstance, nil);
    end;
    Assert.AreNotEqual<HWND>(0, lNative);
    if aShape = 'childstyle' then
    begin
      lStyle := GetWindowLongPtr(lNative, GWL_STYLE) and not ES_PASSWORD;
      if aMasked then
      begin
        lStyle := lStyle or ES_PASSWORD;
      end;
      SetWindowLongPtr(lNative, GWL_STYLE, lStyle);
    end else begin
      SendMessage(lNative, EM_SETPASSWORDCHAR, Ord(ch), 0);
    end;
  end else begin
    TMatrixWrapper(aControl).fMasked := aMasked;
  end;
end;

function MatrixBridgeRequest(const aBody: string): string;
var
  lJson: TJSONValue;
begin
  Result := TAccessibilityAgentBridge.Execute('{' + aBody + '}');
  lJson := TJSONObject.ParseJSONValue(Result);
  try
    Assert.IsNotNull(lJson, 'Bridge returned invalid JSON');
    Assert.IsTrue(lJson.GetValue<Boolean>('ok'), 'Bridge rejected ' + aBody);
  finally
    lJson.Free;
  end;
end;

procedure CheckMatrixChannel(aProblems: TStrings; const aChannel, aText, aMarker: string; aExpect: Boolean);
begin
  if (Pos(aMarker, aText) > 0) <> aExpect then
  begin
    aProblems.Add(aChannel);
  end;
end;

procedure CheckMatrixBridge(aForm: TForm; aProblems: TStrings; const aMarker: string; aExpect: Boolean);
var
  i: Integer;
  lCommand: string;
  lControl: TJSONValue;
  lJson: TJSONValue;
  lRef: string;
  lRequest: string;
  lTarget: string;
begin
  lTarget := ',"target":"handle","handle":' + UIntToStr(NativeUInt(aForm.Handle));
  lRequest := '"cmd":"form.map"' + lTarget;
  lJson := TJSONObject.ParseJSONValue(MatrixBridgeRequest(lRequest));
  try
    lRef := '';
    for i := 0 to Pred(lJson.GetValue<TJSONArray>('controls').Count) do
    begin
      lControl := lJson.GetValue<TJSONArray>('controls').Items[i];
      if lControl.GetValue<string>('name') = 'MatrixInput' then
      begin
        lRef := lControl.GetValue<string>('ref');
        Break;
      end;
    end;
    Assert.AreNotEqual('', lRef, 'Bridge target absent from form.map');
  finally
    lJson.Free;
  end;
  for lCommand in TArray<string>.Create('control.info', 'controls.info', 'provider.map', 'form.map') do
  begin
    lRequest := '"cmd":"' + lCommand + '"';
    if lCommand = 'control.info' then
    begin
      lRequest := lRequest + ',"ref":"' + lRef + '"';
    end else if lCommand = 'controls.info' then
    begin
      lRequest := lRequest + ',"refs":["' + lRef + '"]';
    end else begin
      lRequest := lRequest + lTarget;
    end;
    CheckMatrixChannel(aProblems, lCommand, MatrixBridgeRequest(lRequest), aMarker, aExpect);
    CheckMatrixChannel(aProblems, lCommand + ' request opt-in',
      MatrixBridgeRequest(lRequest + ',"includeMaskedText":true'), aMarker, True);
    CheckMatrixChannel(aProblems, lCommand + ' next response', MatrixBridgeRequest(lRequest), aMarker, aExpect);
  end;
end;

procedure CheckMatrixProvider(const aProvider: IRawElementProviderSimple; aProblems: TStrings;
  const aMarker: string; aExpect, aMasked, aHasValue: Boolean; aEchoHint: Boolean = False);
var
  lAcc: IAccessible;
  lPattern: IUnknown;
  lValue: OleVariant;
  lValueProvider: IValueProvider;
  lWide: WideString;
begin
  Assert.AreEqual(S_OK, aProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
  CheckMatrixChannel(aProblems, 'UIA Name', VarToStr(lValue), aMarker, aExpect);
  Assert.AreEqual(S_OK, aProvider.GetPropertyValue(UIA_IsPasswordPropertyId, lValue));
  if aMasked <> (not VarIsEmpty(lValue) and Boolean(lValue)) then
  begin
    aProblems.Add('UIA IsPassword');
  end;
  Assert.AreEqual(S_OK, aProvider.GetPropertyValue(UIA_HelpTextPropertyId, lValue));
  CheckMatrixChannel(aProblems, 'UIA HelpText', VarToStr(lValue), aMarker, aEchoHint);
  aProvider.GetPropertyValue(UIA_ValueValuePropertyId, lValue);
  CheckMatrixChannel(aProblems, 'UIA ValueValue', VarToStr(lValue), aMarker, aExpect and aHasValue);
  aProvider.GetPatternProvider(UIA_ValuePatternId, lPattern);
  Assert.AreEqual(aHasValue, Supports(lPattern, IValueProvider, lValueProvider));
  if lValueProvider <> nil then
  begin
    Assert.AreEqual(S_OK, lValueProvider.Get_Value(lWide));
  end;
  CheckMatrixChannel(aProblems, 'UIA Value pattern', lWide, aMarker, aExpect and aHasValue);
  lAcc := TAccessibilityMsaaBridge.CreateAccessible(aProvider);
  Assert.AreEqual(S_OK, lAcc.Get_accState(CHILDID_SELF, lValue));
  if ((Integer(lValue) and STATE_SYSTEM_PROTECTED) <> 0) <> aMasked then
  begin
    aProblems.Add('MSAA PROTECTED');
  end;
  lAcc.Get_accName(CHILDID_SELF, lWide);
  CheckMatrixChannel(aProblems, 'MSAA Name', lWide, aMarker, aExpect);
  lAcc.Get_accValue(CHILDID_SELF, lWide);
  CheckMatrixChannel(aProblems, 'MSAA Value', lWide, aMarker, aExpect and aHasValue);
  lAcc.Get_accDescription(CHILDID_SELF, lWide);
  CheckMatrixChannel(aProblems, 'MSAA description', lWide, aMarker, aEchoHint);
end;

procedure RunMaskedTextMatrix(const aShape: string; aMaskStage: Integer; aProblems: TStrings);
const
  cOldMarker = 'MatrixPreviousValue19X';
  cMarker = 'MatrixProtectedValue19X';
var
  lAccessible: IAccessible;
  lApi: IManagerTestUiaApi;
  lDescription: WideString;
  lControl: TWinControl;
  lDone: Boolean;
  lExposed: Boolean;
  lForm: TForm;
  lHasValue: Boolean;
  lCanShow: Boolean;
  lHintInfo: Vcl.Controls.THintInfo;
  lHintText: string;
  lLogFile: string;
  lLogText: string;
  lLookup: IAccessibilityVclProviderLookup;
  lNode: IAccessibilityScanNode;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderSimple;
  lPayloads: TStringList;
  lNotifications: TList<string>;
  lValue: OleVariant;
  lEchoNode: IAccessibilityScanNode;
  lRichEditModule: HMODULE;
begin
  ResetManager;
  lExposed := TAccessibilityEditProtection.ProcessAllowsReadback;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lPayloads := TStringList.Create;
  lNotifications := TList<string>.Create;
  lForm := TForm.Create(nil);
  lLogFile := TPath.GetTempFileName;
  lRichEditModule := 0;
  try
    if aShape = 'richchild' then
    begin
      lRichEditModule := LoadLibrary('Msftedit.dll');
      Assert.AreNotEqual<HMODULE>(0, lRichEditModule);
    end;
    TAccessibilityDiagnostics.Configure(lLogFile);
    lControl := CreateMatrixControl(lForm, aShape);
    lHasValue := (lControl is TCustomEdit) or (lControl is TCustomComboBox);
    SetMatrixText(lControl, aShape, cMarker);
    if aMaskStage = 0 then
    begin
      SetMatrixMask(lControl, aShape, True);
    end;
    lForm.HandleNeeded;
    lControl.HandleNeeded;
    if (lControl is TMatrixWrapper) and (TMatrixWrapper(lControl).fEdit <> nil) then
    begin
      TMatrixWrapper(lControl).fEdit.HandleNeeded;
    end;
    lNode := TAccessibilityScanner.ScanForm(lForm).FindNode(lControl);
    Assert.IsNotNull(lNode, 'Missing retained scanner node');
    if aMaskStage = 1 then
    begin
      lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm).RawElementProvider;
      Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
      Assert.IsTrue(lLookup.TryFindProviderForControl(lControl, lProvider));
      SetMatrixMask(lControl, aShape, True);
      CheckMatrixProvider(lProvider, aProblems, cMarker, lExposed, True, lHasValue);
    end;
    if aMaskStage = 2 then
    begin
      SetMatrixText(lControl, aShape, cOldMarker);
    end;
    TAccessibilityManager.Install(Application);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lControl, lProvider));
    lDone := True;
    Application.OnIdle(Application, lDone);
    lApi.RecordNotificationTexts(lNotifications);
    lApi.WatchPropertyChanges(
      procedure(aProvider: IRawElementProviderSimple; aPropertyId: PROPERTYID; aOldValue, aNewValue: OleVariant)
      begin
        if (aPropertyId = UIA_NamePropertyId) or (aPropertyId = UIA_ValueValuePropertyId) or
          (aPropertyId = UIA_HelpTextPropertyId) then
        begin
          lPayloads.Add(VarToStr(aOldValue));
          lPayloads.Add(VarToStr(aNewValue));
        end;
      end);
    if aMaskStage = 2 then
    begin
      SetMatrixMask(lControl, aShape, True);
    end;
    SetMatrixText(lControl, aShape, cMarker);
    lControl.Perform(CM_ENTER, 0, 0);
    lHintInfo := Default(Vcl.Controls.THintInfo);
    lHintInfo.HintControl := lControl;
    lHintText := 'Safe matrix help';
    lCanShow := True;
    Application.OnShowHint(lHintText, lCanShow, lHintInfo);
    lDone := True;
    Application.OnIdle(Application, lDone);

    CheckMatrixChannel(aProblems, 'retained scanner Name', lNode.Name, cMarker, lExposed);
    CheckMatrixChannel(aProblems, 'fresh scanner Name',
      TAccessibilityTextExtractor.Extract(lControl).Name, cMarker, lExposed);
    CheckMatrixProvider(lProvider, aProblems, cMarker, lExposed, True, lHasValue);
    CheckMatrixBridge(lForm, aProblems, cMarker, lExposed);
    CheckMatrixProvider(lProvider, aProblems, cMarker, lExposed, True, lHasValue);
    if not lExposed then
    begin
      CheckMatrixChannel(aProblems, 'old change-event payload', lPayloads.Text, cOldMarker, False);
      CheckMatrixChannel(aProblems, 'new change-event payload', lPayloads.Text, cMarker, False);
      CheckMatrixChannel(aProblems, 'focus/hint notification payload',
        string.Join(sLineBreak, lNotifications.ToArray), cMarker, False);
    end;
    Assert.Contains(string.Join(sLineBreak, lNotifications.ToArray), 'Safe matrix help',
      'Expected a notification from the real hint controller');
    if (lControl is TMatrixWrapper) and (TMatrixWrapper(lControl).fEdit = nil) then
    begin
      CheckMatrixChannel(aProblems, 'focus announcement',
        string.Join(sLineBreak, lNotifications.ToArray), cMarker, lExposed);
    end;

    lControl.Hint := 'Echo: ' + cMarker;
    lHintText := lControl.Hint;
    lNotifications.Clear;
    Application.OnShowHint(lHintText, lCanShow, lHintInfo);
    lEchoNode := TAccessibilityScanner.ScanForm(lForm).FindNode(lControl);
    Assert.IsNotNull(lEchoNode);
    CheckMatrixChannel(aProblems, 'scanner echo HelpText', lEchoNode.HelpText, cMarker, lExposed);
    Assert.AreEqual(S_OK, lProvider.GetPropertyValue(UIA_HelpTextPropertyId, lValue));
    CheckMatrixChannel(aProblems, 'UIA echo HelpText', VarToStr(lValue), cMarker, lExposed);
    lAccessible := TAccessibilityMsaaBridge.CreateAccessible(lProvider);
    lAccessible.Get_accDescription(CHILDID_SELF, lDescription);
    CheckMatrixChannel(aProblems, 'MSAA echo description', lDescription, cMarker, lExposed);
    CheckMatrixBridge(lForm, aProblems, cMarker, lExposed);
    CheckMatrixChannel(aProblems, 'shown echo hint', string.Join(sLineBreak, lNotifications.ToArray),
      cMarker, lExposed);
    lDone := True;
    Application.OnIdle(Application, lDone);
    if not lExposed then
    begin
      CheckMatrixChannel(aProblems, 'echo hint change-event payload', lPayloads.Text, cMarker, False);
    end;

    RequireDiagnosticsFlush('Expected flushed diagnostic output.');
    TAccessibilityDiagnostics.Disable;
    lLogText := TFile.ReadAllText(lLogFile, TEncoding.UTF8);
    Assert.Contains(lLogText, 'Installed form hook', 'Expected application lifecycle diagnostics');
    CheckMatrixChannel(aProblems, 'diagnostic log', lLogText, cMarker, False);

    lControl.Hint := 'Safe matrix help';
    SetMatrixMask(lControl, aShape, False);
    SetMatrixText(lControl, aShape, cMarker);
    lDone := True;
    Application.OnIdle(Application, lDone);
    CheckMatrixChannel(aProblems, 'unmasked scanner Name', TAccessibilityTextExtractor.Extract(lControl).Name,
      cMarker, True);
    CheckMatrixProvider(lProvider, aProblems, cMarker, True, False, lHasValue);
    CheckMatrixBridge(lForm, aProblems, cMarker, True);
  finally
    lApi.RecordNotificationTexts(nil);
    lApi.WatchPropertyChanges(nil);
    TAccessibilityDiagnostics.Disable;
    lForm.Free;
    ResetManager;
    lNotifications.Free;
    lPayloads.Free;
    TFile.Delete(lLogFile);
    if lRichEditModule <> 0 then
    begin
      FreeLibrary(lRichEditModule);
    end;
  end;
end;

procedure TAccessibilityManagerTests.MaskedTextChannelMatrix(const aShape: string);
var
  i: Integer;
  lProblems: TStringList;
begin
  lProblems := TStringList.Create;
  try
    for i := 0 to 2 do
    begin
      RunMaskedTextMatrix(aShape, i, lProblems);
    end;
    Assert.AreEqual('', lProblems.CommaText, 'Incorrect disclosure for ' + aShape);
  finally
    lProblems.Free;
  end;
end;

procedure TAccessibilityManagerTests.MaskedControlSurvey(const aShape: string);
begin
  MaskedTextChannelMatrix(aShape);
end;

procedure TAccessibilityManagerTests.CompositeWithForwardedMaskedText(aFnc: Boolean);
const
  cMarker = 'CompositePasswordMarker26X';
var
  lCommand: string;
  lControl: TWinControl;
  lExposed: Boolean;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lMasked: Boolean;
  lNode: IAccessibilityScanNode;
  lProblems: TStringList;
  lProvider: IRawElementProviderSimple;
  lRequest: string;
  lRoot: IAccessibilityProviderNode;
begin
  lForm := TForm.CreateNew(nil);
  lProblems := TStringList.Create;
  try
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
    if aFnc then
    begin
      var lFnc := TTMSFNCEditButton.Create(lForm);
      lFnc.Parent := lForm;
      lFnc.Text := cMarker;
      lFnc.Edit.PasswordChar := '*';
      lFnc.Edit.HandleNeeded;
      lControl := lFnc;
    end else
{$ENDIF}
    begin
      var lPanel := TMatrixPanel.Create(lForm);
      lPanel.Parent := lForm;
      lPanel.Text := cMarker;
      lPanel.fEdit.PasswordChar := '*';
      lPanel.fEdit.HandleNeeded;
      lControl := lPanel;
    end;
    lControl.Name := 'MatrixInput';
    lControl.TabStop := False;
    lControl.Hint := 'Echo: ' + cMarker;
    lControl.HandleNeeded;
    Assert.AreEqual(aFnc, csAcceptsControls in lControl.ControlStyle);
    lMasked := TAccessibilityEditProtection.IsMasked(lControl);
    if not lMasked then
    begin
      lProblems.Add('scanner IsMasked');
    end;
    lExposed := TAccessibilityEditProtection.ProcessAllowsReadback;
    lNode := TAccessibilityScanner.ScanForm(lForm).FindNode(lControl);
    Assert.IsNotNull(lNode, 'Expected a retained scanner node for ' + lControl.ClassName);
    if not lExposed then
    begin
      CheckMatrixChannel(lProblems, 'scanner Name', lNode.Name, cMarker, False);
    end;
    CheckMatrixChannel(lProblems, 'scanner HelpText', lNode.HelpText, cMarker, lExposed);
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lRoot.RawElementProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lControl, lProvider));
    CheckMatrixProvider(lProvider, lProblems, cMarker, lExposed and aFnc, True, False, lExposed);
    for lCommand in TArray<string>.Create('form.map', 'provider.map') do
    begin
      lRequest := '"cmd":"' + lCommand + '","target":"handle","handle":' +
        UIntToStr(NativeUInt(lForm.Handle));
      CheckMatrixChannel(lProblems, lCommand, MatrixBridgeRequest(lRequest), cMarker, lExposed);
      CheckMatrixChannel(lProblems, lCommand + ' request opt-in',
        MatrixBridgeRequest(lRequest + ',"includeMaskedText":true'), cMarker, True);
    end;
    Assert.AreEqual('', lProblems.CommaText, 'Incorrect disclosure for ' + lControl.ClassName);
  finally
    lProblems.Free;
    lForm.Free;
  end;
end;

function CreateSurveyControl(aOwner: TComponent; const aClassName: string): TWinControl;
var
  lClass: TWinControlClass;
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
  lEditLink: IVTEditLink;
  lStringLink: TStringEditLink;
  lTree: TVirtualStringTree;
{$ENDIF}
begin
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
  if aClassName = 'TVTEdit' then
  begin
    lTree := TVirtualStringTree.Create(aOwner);
    lTree.Parent := aOwner as TWinControl;
    lTree.RootNodeCount := 1;
    lStringLink := TStringEditLink.Create;
    lEditLink := lStringLink;
    // PrepareEdit replaces the initial editor, which holds a reference to the link.
    Assert.IsTrue(lEditLink.PrepareEdit(lTree, lTree.GetFirst, VirtualTrees.Types.NoColumn));
    Result := lStringLink.Edit;
    aOwner.InsertComponent(Result);
    Result.Visible := True;
    Exit;
  end;
{$ENDIF}
  for lClass in TArray<TWinControlClass>.Create(
    TCustomEdit, TEdit, TMaskEdit, TLabeledEdit, TButtonedEdit, TDBEdit,
    TAdvEdit, TAdvMaskEdit, TAdvEditBtn, TAdvIPEdit, TAdvSmoothEdit, TAdvSmoothEditBtn,
    TAdvDirectoryEdit, TAdvFileNameEdit, TAdvCustomPDFViewer, TAdvPDFViewer, TAdvListBox,
    TAdvSmoothListBox, TAdvSmoothComboBox, TAdvTreeView
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
    , TAdvChartEdit, TAdvCloudLookupEdit,
    TVrStrEdit, TVrNumEdit, TTMSFNCEdit, TTMSFNCListBox,
    TTMSFNCWXCustomPDFViewer, TTMSFNCWXPDFViewer, TAbCustomZipOutline, TAbZipOutline
{$ENDIF}
  ) do
  begin
    if lClass.ClassNameIs(aClassName) then
    begin
      Exit(lClass.Create(aOwner));
    end;
  end;
  raise EArgumentException.Create('Unknown mask survey class ' + aClassName);
end;

procedure TAccessibilityManagerTests.InstalledMaskPropertySurvey(const aClassName: string; aMasked: Boolean);
var
  lControl: TWinControl;
  lEdit: TCustomEdit;
  lExposed: Boolean;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lMarker: string;
  lNode: IAccessibilityScanNode;
  lPasswordChar: PPropInfo;
  lProblems: TStringList;
  lProvider: IRawElementProviderSimple;
  lRoot: IAccessibilityProviderNode;
begin
  lControl := nil;
  lForm := TForm.CreateNew(nil);
  lProblems := TStringList.Create;
  try
    lControl := CreateSurveyControl(lForm, aClassName);
    lControl.Parent := lForm;
    lControl.Name := 'MatrixInput';
    lControl.HandleNeeded;
    lMarker := 'SurveyMaskMarker48X';
    if aMasked then
    begin
      lEdit := lControl as TCustomEdit;
      if lControl is TAdvIPEdit then
      begin
        lMarker := '127.0.0.1';
      end;
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
      if lControl is TVrNumEdit then
      begin
        lMarker := '4839';
      end;
{$ENDIF}
      lEdit.Text := lMarker;
      Assert.AreNotEqual('', lEdit.Text, aClassName + ' must have real edit text.');
      lMarker := lEdit.Text;
      if (lControl is TAdvDirectoryEdit) or (lControl is TAdvFileNameEdit) then
      begin
        Assert.AreEqual<NativeInt>(0, GetOrdProp(lControl, 'PasswordChar'), 'The Byte property is read-only.');
        Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lControl), 'The Byte property is a placeholder.');
      end;
      lPasswordChar := GetPropInfo(lEdit, 'PasswordChar', [tkChar, tkWChar]);
      if lPasswordChar = nil then
      begin
        // TEdit publishes the TCustomEdit property. Use that inherited setter
        // when a descendant does not publish it or hides it behind a dummy Byte.
        lPasswordChar := GetPropInfo(TEdit, 'PasswordChar');
      end;
      Assert.IsTrue(lPasswordChar <> nil, 'The edit must have a password character setter.');
      SetOrdProp(lEdit, lPasswordChar, Ord('*'));
      Assert.AreEqual<NativeInt>(Ord('*'), GetOrdProp(lEdit, lPasswordChar));
    end else begin
      // These controls have a document/archive password. Their visible text is independent of it.
      if lControl is TAdvCustomPDFViewer then
      begin
        TMaskSurveyPdfAccess(lControl).Password := 'SurveyDocumentPassword';
      end else if lControl is TAdvListBox then
      begin
        (lControl as TAdvListBox).Items.Add.Text := lMarker;
        (lControl as TAdvListBox).ItemIndex := 0;
      end else if lControl is TAdvSmoothListBox then
      begin
        (lControl as TAdvSmoothListBox).Items.Add.Caption := lMarker;
        (lControl as TAdvSmoothListBox).SelectedItemIndex := 0;
        if lControl is TAdvSmoothComboBox then
        begin
          Assert.IsFalse(TAccessibilityEditProtection.MustCheckStoredName(lControl),
            'The smooth combo follows its multi-item list ancestor.');
        end;
      end else if lControl is TAdvTreeView then
      begin
        (lControl as TAdvTreeView).AddNode.Text[0] := lMarker;
{$IFDEF A11Y_EXTENDED_MASK_SURVEY}
      end else if lControl is TTMSFNCListBox then
      begin
        (lControl as TTMSFNCListBox).Items.Add.Text := lMarker;
        (lControl as TTMSFNCListBox).ItemIndex := 0;
      end else if lControl is TTMSFNCWXCustomPDFViewer then
      begin
        TMaskSurveyWxPdfAccess(lControl).Password := 'SurveyDocumentPassword';
      end else if lControl is TAbCustomZipOutline then
      begin
        TMaskSurveyZipAccess(lControl).Password := 'SurveyArchivePassword';
{$ENDIF}
      end;
      lControl.TabStop := False;
      lControl.Hint := lMarker + '|Ordinary survey help';
    end;
    Assert.AreEqual(aMasked, TAccessibilityEditProtection.IsMasked(lControl), aClassName);
    lExposed := not aMasked or TAccessibilityEditProtection.ProcessAllowsReadback;
    lNode := TAccessibilityScanner.ScanForm(lForm).FindNode(lControl);
    Assert.IsNotNull(lNode, aClassName + ' scanner node');
    CheckMatrixChannel(lProblems, 'retained scanner Name', lNode.Name, lMarker, lExposed);
    CheckMatrixChannel(lProblems, 'fresh scanner Name',
      TAccessibilityTextExtractor.Extract(lControl).Name, lMarker, lExposed);
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lRoot.RawElementProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lControl, lProvider), aClassName + ' provider');
    CheckMatrixProvider(lProvider, lProblems, lMarker, lExposed, aMasked, aMasked);
    CheckMatrixBridge(lForm, lProblems, lMarker, lExposed);
    Assert.AreEqual('', lProblems.CommaText, 'Incorrect disclosure for ' + aClassName);
  finally
    lRoot := nil;
    lLookup := nil;
    lProvider := nil;
    lNode := nil;
    lProblems.Free;
    if lControl is TAdvCustomControl then
    begin
      // TMS TAdvCustomControl creates its check box and radio button bitmaps in CreateWnd and frees them only in
      // DestroyGraphicElements, never in its destructor (AdvCustomControl.pas, TMS VCL UI Pack).
      TMaskSurveyTmsControlAccess(lControl).DestroyGraphicElements;
    end;
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.UnmaskedComboListStyle(aStyle: TComboBoxStyle);
const
  cMarker = 'ComboListSelection38X';
var
  lCombo: TComboBox;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lNode: IAccessibilityScanNode;
  lProblems: TStringList;
  lProvider: IRawElementProviderSimple;
  lRoot: IAccessibilityProviderNode;
begin
  lForm := TForm.CreateNew(nil);
  lProblems := TStringList.Create;
  try
    lCombo := TComboBox.Create(lForm);
    lCombo.Parent := lForm;
    lCombo.Name := 'MatrixInput';
    lCombo.Style := aStyle;
    lCombo.Items.Add(cMarker);
    lCombo.ItemIndex := 0;
    lCombo.HandleNeeded;
    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lCombo));
    lNode := TAccessibilityScanner.ScanForm(lForm).FindNode(lCombo);
    Assert.IsNotNull(lNode);
    CheckMatrixChannel(lProblems, 'retained scanner Name', lNode.Name, cMarker, True);
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm);
    Assert.IsTrue(Supports(lRoot.RawElementProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lCombo, lProvider));
    CheckMatrixProvider(lProvider, lProblems, cMarker, True, False, True);
    CheckMatrixBridge(lForm, lProblems, cMarker, True);
    Assert.AreEqual('', lProblems.CommaText, 'The selected item must remain readable.');
  finally
    lProblems.Free;
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.AcceptingContainerProtectsOnlyExactNonEmptyMatch;
const
  cMarker = 'ContainerEqualityMarker29X';
var
  lEdit: TEdit;
  lForm: TForm;
  lPanel: TAdvPanel;
begin
  lForm := TForm.CreateNew(nil);
  try
    lPanel := TAdvPanel.Create(lForm);
    lPanel.Parent := lForm;
    Assert.IsTrue(csAcceptsControls in lPanel.ControlStyle);
    lEdit := TEdit.Create(lPanel);
    lEdit.Parent := lPanel;
    lEdit.PasswordChar := '*';
    lEdit.Text := cMarker;
    lEdit.HandleNeeded;
    for var lText in TArray<string>.Create('', LowerCase(cMarker), Copy(cMarker, 1, Length(cMarker) - 1), cMarker) do
    begin
      lPanel.Text := lText;
      Assert.AreEqual(lText = cMarker, TAccessibilityEditProtection.IsMasked(lPanel), lText);
    end;
    lEdit.Text := '';
    lPanel.Text := '';
    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lPanel), 'Empty text must not mask the container.');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.AcceptingContainerKeepsTextMatchingOnlyUnmaskedEdit;
const
  cCaption = 'ReadableContainerText29X';
var
  lForm: TForm;
  lMaskedEdit: TEdit;
  lPanel: TAdvPanel;
  lPlainEdit: TEdit;
begin
  lForm := TForm.CreateNew(nil);
  try
    lPanel := TAdvPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Text := cCaption;
    lMaskedEdit := TEdit.Create(lPanel);
    lMaskedEdit.Parent := lPanel;
    lMaskedEdit.PasswordChar := '*';
    lMaskedEdit.Text := 'DifferentMaskedText27X';
    lMaskedEdit.HandleNeeded;
    lPlainEdit := TEdit.Create(lPanel);
    lPlainEdit.Parent := lPanel;
    lPlainEdit.Text := cCaption;
    lPlainEdit.HandleNeeded;

    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lPanel), 'Only the unmasked edit matches.');
    Assert.AreEqual(cCaption, TAccessibilityTextExtractor.Extract(lPanel).Name);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.MaskedDescendantsPreserveContainerAndSiblingText(const aShape: string);
const
  cForm = 'MatrixFormCaption24X';
  cGroup = 'MatrixGroupCaption24X';
  cPanel = 'MatrixPanelCaption24X';
  cTab = 'MatrixTabCaption24X';
  cSibling = 'MatrixSiblingValue24X';
  cPassword = 'MatrixMaskedValue24X';
  cContainer = 'MatrixTextContainerCaption24X';
var
  lContainer: TWinControl;
  lCustomContainer: TMatrixTextContainer;
  lForm: TForm;
  lGroup: TGroupBox;
  lLookup: IAccessibilityVclProviderLookup;
  lOfficePage: TAdvOfficePage;
  lOfficePager: TAdvOfficePager;
  lPageControl: TPageControl;
  lPanel: TPanel;
  lPassword: TEdit;
  lProblems: TStringList;
  lRoot: IRawElementProviderSimple;
  lSibling: TEdit;
  lTab: TTabSheet;
  lTree: IAccessibilityScanTree;

  procedure CheckVisible(aControl: TControl; const aMarker: string; aHasValue: Boolean);
  var
    lNode: IAccessibilityScanNode;
    lProvider: IRawElementProviderSimple;
  begin
    lNode := lTree.FindNode(aControl);
    Assert.IsNotNull(lNode, aMarker + ' scanner node');
    CheckMatrixChannel(lProblems, aMarker + ' scanner Name', lNode.Name, aMarker, True);
    lProvider := lRoot;
    if aControl <> lForm then
    begin
      Assert.IsTrue(lLookup.TryFindProviderForControl(aControl, lProvider), aMarker + ' provider');
    end;
    Assert.IsNotNull(lProvider);
    CheckMatrixProvider(lProvider, lProblems, aMarker, True, False, aHasValue);
  end;

  procedure CheckMap(const aCommand, aOptions: string; aExpose: Boolean);
  var
    lJson: TJSONValue;
    lMap: string;
    lMarker: string;
  begin
    lMap := MatrixBridgeRequest('"cmd":"' + aCommand + '","target":"handle","handle":' +
      UIntToStr(NativeUInt(lForm.Handle)) + ',"maxDepth":8' + aOptions);
    if aCommand = 'form.map' then
    begin
      lJson := TJSONObject.ParseJSONValue(lMap);
      try
        CheckMatrixChannel(lProblems, aCommand + ' root caption',
          lJson.GetValue<string>('form.caption'), cForm, True);
      finally
        lJson.Free;
      end;
    end;
    for lMarker in TArray<string>.Create(cForm, cGroup, cPanel, cTab, cSibling) do
    begin
      CheckMatrixChannel(lProblems, aCommand + aOptions + ' ' + lMarker, lMap, lMarker, True);
    end;
    if aShape <> 'vcl' then
    begin
      CheckMatrixChannel(lProblems, aCommand + aOptions + ' text container', lMap, cContainer, True);
    end;
    CheckMatrixChannel(lProblems, aCommand + aOptions + ' password', lMap, cPassword, aExpose);
  end;

begin
  lProblems := TStringList.Create;
  lForm := TForm.CreateNew(nil);
  try
    lForm.Caption := cForm;
    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lTab := TTabSheet.Create(lForm);
    lTab.PageControl := lPageControl;
    lTab.Caption := cTab;
    lGroup := TGroupBox.Create(lForm);
    lGroup.Parent := lTab;
    lGroup.Caption := cGroup;
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lGroup;
    lPanel.Caption := cPanel;
    lContainer := lPanel;
    lOfficePager := nil;
    if aShape = 'custom' then
    begin
      lCustomContainer := TMatrixTextContainer.Create(lForm);
      lCustomContainer.ControlStyle := lCustomContainer.ControlStyle + [csAcceptsControls];
      lCustomContainer.Parent := lPanel;
      lCustomContainer.Text := 'Independent container text';
      lCustomContainer.Caption := cContainer;
      lContainer := lCustomContainer;
    end else if aShape = 'office' then
    begin
      lOfficePager := TAdvOfficePager.Create(lForm);
      lOfficePager.Name := 'MatrixOfficePager';
      lOfficePager.Parent := lPanel;
      lOfficePage := TAdvOfficePage.Create(lForm);
      lOfficePage.AdvOfficePager := lOfficePager;
      lOfficePage.Caption := cContainer;
      lOfficePage.Text := 'Independent office page text';
      lOfficePager.ActivePage := lOfficePage;
      lContainer := lOfficePage;
    end else if aShape = 'advpanel' then
    begin
      var lAdvPanel := TAdvPanel.Create(lForm);
      lAdvPanel.Parent := lPanel;
      lAdvPanel.Text := cContainer;
      lContainer := lAdvPanel;
    end;
    lSibling := TEdit.Create(lForm);
    lSibling.Parent := lContainer;
    lSibling.Text := cSibling;
    lPassword := TEdit.Create(lForm);
    lPassword.Parent := lContainer;
    lPassword.PasswordChar := '*';
    lPassword.Text := cPassword;
    lSibling.HandleNeeded;
    lPassword.HandleNeeded;
    lTree := TAccessibilityScanner.ScanForm(lForm);
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm).RawElementProvider;
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    CheckVisible(lForm, cForm, False);
    CheckVisible(lGroup, cGroup, False);
    CheckVisible(lPanel, cPanel, False);
    CheckVisible(lTab, cTab, False);
    CheckVisible(lSibling, cSibling, True);
    if aShape <> 'vcl' then
    begin
      CheckVisible(lContainer, cContainer, False);
    end;
    if lOfficePager <> nil then
    begin
      CheckVisible(lOfficePager, lOfficePager.Name, False);
    end;
    CheckMap('form.map', '', TAccessibilityEditProtection.ProcessAllowsReadback);
    CheckMap('provider.map', '', TAccessibilityEditProtection.ProcessAllowsReadback);
    CheckMap('form.map', ',"includeMaskedText":true', True);
    CheckMap('provider.map', ',"includeMaskedText":true', True);
    Assert.AreEqual('', lProblems.CommaText, 'Incorrect collateral disclosure');
  finally
    lForm.Free;
    lProblems.Free;
  end;
end;

procedure TAccessibilityManagerTests.UnmaskedTextWrapperKeepsFallbackScannerInclusion;
var
  lForm: TForm;
  lWrapper: TMatrixBoolean;
begin
  lForm := TForm.CreateNew(nil);
  try
    lWrapper := TMatrixBoolean.Create(lForm);
    lWrapper.Parent := lForm;
    lWrapper.Name := 'MaskableFallbackWrapper';
    lWrapper.Text := 'Ordinary wrapper value';
    lWrapper.TabStop := True;
    Assert.IsNull(TAccessibilityScanner.ScanForm(lForm).FindNode(lWrapper),
      'An unmasked, unregistered focusable control keeps the original scanner fallback');
    lWrapper.fMasked := True;
    Assert.IsNotNull(TAccessibilityScanner.ScanForm(lForm).FindNode(lWrapper),
      'A masked wrapper retains a scanner node for its protected semantics');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.MaskedGetterExceptionDoesNotEchoItsMessage;
var
  lControl: TMatrixThrowingText;
  lForm: TForm;
  lJson: TJSONValue;
  lResponse: string;
begin
  lForm := TForm.CreateNew(nil);
  try
    lControl := TMatrixThrowingText.Create(lForm);
    lControl.Parent := lForm;
    lControl.Name := 'ThrowingMaskedText';
    lResponse := TAccessibilityAgentBridge.Execute('{"cmd":"form.map","target":"handle","handle":' +
      UIntToStr(NativeUInt(lForm.Handle)) + ',"includeMaskedText":true}');
    lJson := TJSONObject.ParseJSONValue(lResponse);
    try
      Assert.IsNotNull(lJson);
      Assert.IsFalse(lJson.GetValue<Boolean>('ok'));
      Assert.AreEqual('exception', lJson.GetValue<string>('errorCode'));
      Assert.AreEqual(0, Pos(cMatrixGetterExceptionMarker, lResponse));
    finally
      lJson.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.MaskedGetterExceptionReleasesPartialControlInfo(const aCommand: string);
var
  i: Integer;
  lControl: TMatrixThrowingText;
  lControls: TJSONArray;
  lForm: TForm;
  lJson: TJSONValue;
  lMap: TJSONValue;
  lRef: string;
  lRequest: string;
begin
  lForm := TForm.CreateNew(nil);
  try
    lControl := TMatrixThrowingText.Create(lForm);
    lControl.Parent := lForm;
    lControl.Name := 'ThrowingMaskedText';
    // A geometry map reads no application property, so it succeeds and returns the control's ref.
    lMap := TJSONObject.ParseJSONValue(TAccessibilityAgentBridge.Execute('{"cmd":"form.map","target":"handle",' +
      '"handle":' + UIntToStr(NativeUInt(lForm.Handle)) + ',"detail":"geometry"}'));
    try
      Assert.IsNotNull(lMap);
      lRef := '';
      lControls := lMap.GetValue<TJSONArray>('controls');
      for i := 0 to Pred(lControls.Count) do
      begin
        if lControls.Items[i].GetValue<string>('name') = lControl.Name then
        begin
          lRef := lControls.Items[i].GetValue<string>('ref');
        end;
      end;
    finally
      lMap.Free;
    end;
    Assert.AreNotEqual('', lRef, 'The geometry map must list the throwing control.');

    if aCommand = 'controls.info' then
    begin
      lRequest := '{"cmd":"controls.info","refs":["' + lRef + '"],"includeMaskedText":true}';
    end else begin
      lRequest := '{"cmd":"control.info","ref":"' + lRef + '","includeMaskedText":true}';
    end;
    lJson := TJSONObject.ParseJSONValue(TAccessibilityAgentBridge.Execute(lRequest));
    try
      Assert.IsNotNull(lJson);
      Assert.IsFalse(lJson.GetValue<Boolean>('ok'));
      Assert.AreEqual('exception', lJson.GetValue<string>('errorCode'));
    finally
      lJson.Free;
    end;
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.CompositeReadsSilentInnerEditMask(aDepth: Integer);
const
  cMarker = 'MatrixSilentAlias24X';
var
  i: Integer;
  lChild: TMatrixEdit;
  lComposite: TMatrixWrapper;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lPanel: TPanel;
  lParent: TWinControl;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderSimple;
  lValue: OleVariant;
begin
  lForm := TForm.CreateNew(nil);
  try
    lComposite := TMatrixWrapper.Create(lForm);
    lComposite.Parent := lForm;
    lParent := lComposite;
    for i := 2 to aDepth do
    begin
      lPanel := TPanel.Create(lForm);
      lPanel.Parent := lParent;
      lParent := lPanel;
    end;
    lChild := TMatrixEdit.Create(lForm);
    lChild.Parent := lParent;
    lComposite.fEdit := lChild;
    lComposite.Text := cMarker;
    lChild.HandleNeeded;
    lRoot := TAccessibilityVclProviderBuilder.BuildForm(lForm).RawElementProvider;
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lComposite, lProvider));
    Assert.AreEqual(S_OK, lProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(cMarker, VarToStr(lValue));

    // The inner edit changes its EM_GETPASSWORDCHAR reply without notifying the form.
    lChild.fReply := True;
    Assert.AreEqual(S_OK, lProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual((aDepth > 2) or TAccessibilityEditProtection.ProcessAllowsReadback,
      VarToStr(lValue) = cMarker, 'Name must follow the supported inner mask immediately');
    Assert.AreEqual(S_OK, lProvider.GetPropertyValue(UIA_IsPasswordPropertyId, lValue));
    Assert.AreEqual(aDepth <= 2, not VarIsEmpty(lValue) and Boolean(lValue));

    lChild.fReply := False;
    Assert.AreEqual(S_OK, lProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(cMarker, VarToStr(lValue), 'Unmasking restores the name immediately');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.CompositeStopsAtChildLimit;
const
  cMaxCompositeChildren = 16;
var
  i: Integer;
  lChild: TEdit;
  lComposite: TMatrixWrapper;
  lForm: TForm;
  lLabel: TLabel;
begin
  lForm := TForm.CreateNew(nil);
  try
    lComposite := TMatrixWrapper.Create(lForm);
    lComposite.Parent := lForm;
    lChild := TEdit.Create(lComposite);
    lChild.Parent := lComposite;
    lChild.PasswordChar := '*';
    lComposite.fEdit := lChild;
    for i := 2 to cMaxCompositeChildren do
    begin
      lLabel := TLabel.Create(lComposite);
      lLabel.Parent := lComposite;
    end;
    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lComposite), 'No descendant check without a child HWND');
    Assert.IsFalse(lComposite.HandleAllocated, 'Checking protection does not allocate a window');
    lChild.HandleNeeded;
    Assert.IsTrue(TAccessibilityEditProtection.IsMasked(lComposite), 'A mask is found at the child limit');
    lLabel := TLabel.Create(lComposite);
    lLabel.Parent := lComposite;
    Assert.IsFalse(TAccessibilityEditProtection.IsMasked(lComposite),
      'A mask found in an over-limit control does not qualify');
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.CompositeEditTextProtectsEchoingHintAndSupportsOptIn;
const
  cMarker = 'MatrixEditTextMarker24X';
var
  lComposite: TMatrixEditText;
  lForm: TForm;
  lRequest: string;

  procedure CheckMap(const aOptions: string; aExpose: Boolean);
  var
    lControl: TJSONValue;
    lJson: TJSONValue;
  begin
    lJson := TJSONObject.ParseJSONValue(MatrixBridgeRequest(lRequest + aOptions));
    try
      Assert.IsNotNull(lJson);
      lControl := lJson.GetValue<TJSONArray>('controls').Items[0];
      Assert.AreEqual('MatrixComposite', lControl.GetValue<string>('name'));
      Assert.IsTrue(lControl.GetValue<Boolean>('isPassword'));
      if aExpose then
      begin
        Assert.AreEqual(cMarker, lControl.GetValue<string>('value'));
      end else begin
        Assert.AreEqual('', lControl.GetValue<string>('value'));
      end;
      Assert.AreEqual(TAccessibilityEditProtection.ProcessAllowsReadback,
        Pos(cMarker, lControl.GetValue<string>('hint')) > 0);
    finally
      lJson.Free;
    end;
  end;

begin
  lForm := TForm.CreateNew(nil);
  try
    lComposite := TMatrixEditText.Create(lForm);
    lComposite.Name := 'MatrixComposite';
    lComposite.Parent := lForm;
    lComposite.fEdit := TEdit.Create(lForm);
    lComposite.fEdit.Parent := lComposite;
    lComposite.fEdit.PasswordChar := '*';
    lComposite.fEdit.Text := cMarker;
    lComposite.Hint := 'Echo: ' + cMarker;
    lComposite.fEdit.HandleNeeded;
    Assert.IsTrue(TAccessibilityEditProtection.IsMasked(lComposite));
    Assert.AreEqual(TAccessibilityEditProtection.ProcessAllowsReadback,
      Pos(cMarker, TAccessibilityEditProtection.SafeHint(lComposite, lComposite.Hint)) > 0);
    lRequest := '"cmd":"form.map","target":"handle","handle":' + UIntToStr(NativeUInt(lForm.Handle));
    CheckMap('', TAccessibilityEditProtection.ProcessAllowsReadback);
    CheckMap(',"includeMaskedText":true', True);
    CheckMap('', TAccessibilityEditProtection.ProcessAllowsReadback);
  finally
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeEditTextPublishesValueChangeOnce;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean;
  lEdit: TEdit;
  lEditProvider: IRawElementProviderSimple;
  lForm: TForm;
  lLabel: TLabel;
  lRootProvider: IRawElementProviderSimple;
  lValue: WideString;
  lValuePattern: IValueProvider;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Initial value';
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := 'Task name';
    lLabel.FocusControl := lEdit;
    lForm.HandleNeeded;
    lEdit.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lEditProvider := SimpleProvider(FirstChildFragment(FragmentFromSimple(lRootProvider)));
    Assert.IsTrue(Supports(ProviderPattern(FragmentFromSimple(lEditProvider), UIA_ValuePatternId),
      IValueProvider, lValuePattern));

    lEdit.Text := 'Updated value';
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual(S_OK, lValuePattern.Get_Value(lValue));
    Assert.AreEqual('Updated value', string(lValue));
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_ValueValuePropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.AreEqual('Initial value', string(lApi.LastPropertyChangedOldValue));
    Assert.AreEqual('Updated value', string(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lEditProvider);
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_VALUECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lEdit.Handle, lWinEvents.LastHwnd);

    lEdit.Text := 'Updated value';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeEnabledChangePublishesStateOnce;
var
  lApi: IManagerTestUiaApi;
  lButton: TButton;
  lButtonProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lForm: TForm;
  lRootProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Caption := 'Run';
    lForm.HandleNeeded;
    lButton.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lButtonProvider := SimpleProvider(FirstChildFragment(FragmentFromSimple(lRootProvider)));
    Assert.AreNotEqual(0,
      ProviderIntProperty(FragmentFromSimple(lButtonProvider), UIA_IsEnabledPropertyId));

    lButton.Enabled := False;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual(0,
      ProviderIntProperty(FragmentFromSimple(lButtonProvider), UIA_IsEnabledPropertyId));
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_IsEnabledPropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.IsTrue(Boolean(lApi.LastPropertyChangedOldValue));
    Assert.IsFalse(Boolean(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lButtonProvider);
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_STATECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lButton.Handle, lWinEvents.LastHwnd);

    lButton.Enabled := False;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeVisibilityPublishesOffscreenOnce;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean;
  lForm: TForm;
  lLabel: TLabel;
  lLabelProvider: IRawElementProviderSimple;
  lRootProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := 'Current status';
    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lLabelProvider := SimpleProvider(FirstChildFragment(FragmentFromSimple(lRootProvider)));
    Assert.AreEqual(0,
      ProviderIntProperty(FragmentFromSimple(lLabelProvider), UIA_IsOffscreenPropertyId));

    lLabel.Visible := False;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreNotEqual(0,
      ProviderIntProperty(FragmentFromSimple(lLabelProvider), UIA_IsOffscreenPropertyId));
    Assert.AreEqual(2, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_IsOffscreenPropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.IsFalse(Boolean(lApi.LastPropertyChangedOldValue));
    Assert.IsTrue(Boolean(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lLabelProvider);
    Assert.AreEqual(2, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_STATECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lForm.Handle, lWinEvents.LastHwnd);

    lLabel.Visible := False;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(2, lApi.PropertyChangedCalls);
    Assert.AreEqual(2, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeMovePublishesBoundingRectangleOnce;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean;
  lForm: TForm;
  lLabel: TLabel;
  lLabelFragment: IRawElementProviderFragment;
  lNewRect: UiaRect;
  lNewValue: OleVariant;
  lOldRect: UiaRect;
  lOldValue: OleVariant;
  lRootProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := 'Current status';
    lLabel.SetBounds(10, 12, 100, 20);
    lForm.Show;
    Application.ProcessMessages;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lLabelFragment := FirstChildFragment(FragmentFromSimple(lRootProvider));
    Assert.AreEqual(S_OK, lLabelFragment.Get_BoundingRectangle(lOldRect));

    lLabel.Left := lLabel.Left + 30;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual(S_OK, lLabelFragment.Get_BoundingRectangle(lNewRect));
    Assert.AreEqual(Double(lOldRect.Left + 30), Double(lNewRect.Left));
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_BoundingRectanglePropertyId, lApi.LastPropertyChangedPropertyId);
    lOldValue := lApi.LastPropertyChangedOldValue;
    lNewValue := lApi.LastPropertyChangedNewValue;
    Assert.IsTrue(VarIsArray(lOldValue));
    Assert.IsTrue(VarIsArray(lNewValue));
    Assert.AreEqual(lOldRect.Left, Double(lOldValue[0]));
    Assert.AreEqual(lOldRect.Top, Double(lOldValue[1]));
    Assert.AreEqual(lOldRect.Width, Double(lOldValue[2]));
    Assert.AreEqual(lOldRect.Height, Double(lOldValue[3]));
    Assert.AreEqual(lNewRect.Left, Double(lNewValue[0]));
    Assert.AreEqual(lNewRect.Top, Double(lNewValue[1]));
    Assert.AreEqual(lNewRect.Width, Double(lNewValue[2]));
    Assert.AreEqual(lNewRect.Height, Double(lNewValue[3]));
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_LOCATIONCHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lForm.Handle, lWinEvents.LastHwnd);

    lLabel.Left := lLabel.Left;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeSpecializedProvidersPublishChanges;
var
  lAdvGrid: TAdvStringGrid;
  lAdvGridProvider: IRawElementProviderSimple;
  lApi: IManagerTestUiaApi;
  lDone: Boolean;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lRootProvider: IRawElementProviderSimple;
  lStatusBar: TStatusBar;
  lStatusProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.Caption := 'Runtime properties';
    lForm.Hint := 'Form|Initial form help';
    lStatusBar := TStatusBar.Create(lForm);
    lStatusBar.Parent := lForm;
    lStatusBar.SimpleText := 'Ready';
    lStatusBar.Hint := 'Status|Initial status help';
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.Hint := 'Orders|Initial grid help';
    lAdvGrid := TAdvStringGrid.Create(lForm);
    lAdvGrid.Parent := lForm;
    lAdvGrid.Hint := 'Advanced orders|Initial advanced grid help';
    lForm.HandleNeeded;
    lStatusBar.HandleNeeded;
    lGrid.HandleNeeded;
    lAdvGrid.HandleNeeded;
    TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lStatusBar, lStatusProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lAdvGrid, lAdvGridProvider));
    Assert.AreEqual('Ready', ProviderStringProperty(FragmentFromSimple(lStatusProvider),
      UIA_NamePropertyId));
    Assert.AreEqual('Orders', ProviderStringProperty(FragmentFromSimple(lGridProvider),
      UIA_NamePropertyId));
    Assert.AreEqual('Advanced orders', ProviderStringProperty(FragmentFromSimple(lAdvGridProvider),
      UIA_NamePropertyId));

    lForm.Hint := 'Form|Updated form help';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_HelpTextPropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.AreEqual('Initial form help', string(lApi.LastPropertyChangedOldValue));
    Assert.AreEqual('Updated form help', string(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lRootProvider);
    Assert.AreEqual(EVENT_OBJECT_DESCRIPTIONCHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lForm.Handle, lWinEvents.LastHwnd);

    lStatusBar.Hint := 'Status|Updated status help';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(2, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_HelpTextPropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lStatusProvider);
    Assert.AreEqual(EVENT_OBJECT_DESCRIPTIONCHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lStatusBar.Handle, lWinEvents.LastHwnd);

    lGrid.Hint := 'Orders|Updated grid help';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(3, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_HelpTextPropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lGridProvider);
    Assert.AreEqual(EVENT_OBJECT_DESCRIPTIONCHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lGrid.Handle, lWinEvents.LastHwnd);

    lAdvGrid.Hint := 'Advanced orders|Updated advanced grid help';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(4, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_HelpTextPropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lAdvGridProvider);
    Assert.AreEqual(EVENT_OBJECT_DESCRIPTIONCHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lAdvGrid.Handle, lWinEvents.LastHwnd);

    lGrid.Hint := 'Current orders|Updated grid help';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(5, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_NamePropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.AreEqual('Orders', string(lApi.LastPropertyChangedOldValue));
    Assert.AreEqual('Current orders', string(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lGridProvider);
    Assert.AreEqual(EVENT_OBJECT_NAMECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lGrid.Handle, lWinEvents.LastHwnd);

    lAdvGrid.Hint := 'Current advanced orders|Updated advanced grid help';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(6, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_NamePropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.AreEqual('Advanced orders', string(lApi.LastPropertyChangedOldValue));
    Assert.AreEqual('Current advanced orders', string(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lAdvGridProvider);
    Assert.AreEqual(EVENT_OBJECT_NAMECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lAdvGrid.Handle, lWinEvents.LastHwnd);

    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(6, lApi.PropertyChangedCalls);
    Assert.AreEqual(6, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeDisconnectedChildPublishesNoPropertyChanges;
var
  lApi: IManagerTestUiaApi;
  lButton: TButton;
  lButtonProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lForm: TForm;
  lRootProvider: IRawElementProviderSimple;
  lValue: OleVariant;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Caption := 'Temporary action';
    lForm.HandleNeeded;
    lButton.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lButtonProvider := SimpleProvider(FirstChildFragment(FragmentFromSimple(lRootProvider)));

    lButton.Free;
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lButtonProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual(0, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(StructureChangeType_ChildrenInvalidated, lApi.LastStructureChangeType);
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_REORDER, lWinEvents.LastEvent);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeIdleReplacementAllowsReinstall;
var
  lApi: IManagerTestUiaApi;
  lButton: TButton;
  lButtonProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lFirstForm: TForm;
  lOriginalIdle: TIdleEvent;
  lProbe: TIdleProbe;
  lRootProvider: IRawElementProviderSimple;
  lSecondForm: TForm;
begin
  ResetManager;
  lOriginalIdle := Application.OnIdle;
  lProbe := TIdleProbe.Create;
  lFirstForm := TForm.Create(nil);
  lSecondForm := nil;
  try
    TAccessibilityManager.Install(lFirstForm);
    lProbe.Prior := Application.OnIdle;
    Application.OnIdle := lProbe.HandleIdle;
    TAccessibilityManager.Uninstall;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lProbe.Calls, 'External idle handler was not retained after uninstall.');

    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lSecondForm := TForm.Create(nil);
    lButton := TButton.Create(lSecondForm);
    lButton.Parent := lSecondForm;
    lButton.Caption := 'Initial action';
    lSecondForm.HandleNeeded;
    lButton.HandleNeeded;
    TAccessibilityManager.Install(lSecondForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lSecondForm,
      lRootProvider));
    lButtonProvider := SimpleProvider(FirstChildFragment(FragmentFromSimple(lRootProvider)));

    lButton.Caption := 'Updated action';
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual(2, lProbe.Calls, 'External idle handler was not chained after reinstall.');
    Assert.AreEqual(1, lApi.PropertyChangedCalls,
      'Runtime synchronization was not reattached after reinstall.');
    Assert.AreEqual(UIA_NamePropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lButtonProvider);

    TAccessibilityManager.Uninstall;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(3, lProbe.Calls, 'External idle handler was not restored after final uninstall.');
  finally
    ResetManager;
    Application.OnIdle := lOriginalIdle;
    lSecondForm.Free;
    lFirstForm.Free;
    lProbe.Free;
  end;
end;

function CreateIdleSyncForm(out aButton: TButton): TForm;
begin
  Result := TForm.Create(nil);
  aButton := TButton.Create(Result);
  aButton.Parent := Result;
  aButton.Caption := 'Initial action';
  Result.HandleNeeded;
  aButton.HandleNeeded;
end;

procedure RealizeIdleSyncProvider(aForm: TForm);
var
  lButtonProvider: IRawElementProviderSimple;
  lRootProvider: IRawElementProviderSimple;
begin
  Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(aForm, lRootProvider),
    'The form must be installed before its runtime properties are synchronized.');
  lButtonProvider := SimpleProvider(FirstChildFragment(FragmentFromSimple(lRootProvider)));
  Assert.IsTrue(lButtonProvider <> nil, 'The button provider must exist before its caption changes.');
end;

procedure DispatchApplicationIdle;
var
  lDone: Boolean;
begin
  lDone := True;
  Application.OnIdle(Application, lDone);
end;

procedure DispatchIdleMaintenanceTimer;
const
  cWatchdogMs = 5000;
  cWatchdogId = $A191;
var
  lMessage: TMsg;
  lWatchdog: UIntPtr;
  lWindow: HWND;
begin
  lWindow := TAccessibilityManagerInternals.ListMaintenanceWindow;
  Assert.IsTrue(lWindow <> 0, 'Installation must create the maintenance window.');
  // A second timer bounds the wait without consuming any other window's timer messages.
  lWatchdog := SetTimer(lWindow, cWatchdogId, cWatchdogMs, nil);
  Assert.IsTrue(lWatchdog <> 0, 'Could not arm the test watchdog.');
  try
    Assert.IsTrue(Integer(GetMessage(lMessage, lWindow, WM_TIMER, WM_TIMER)) > 0);
    Assert.IsTrue(lMessage.wParam <> lWatchdog, 'Native list navigation did not arm maintenance.');
    DispatchMessage(lMessage); //PALOFF WARN44 dispatch result is irrelevant to observing the callback
  finally
    KillTimer(lWindow, lWatchdog); //PALOFF WARN44 the test watchdog is no longer needed
  end;
end;

procedure TAccessibilityManagerTests.RuntimeIdlePropertyCallbackCanRetireProvider(aTarget: TIdleTeardownTarget;
  aUseTimer: Boolean);
var
  lApi: IManagerTestUiaApi;
  lCallsBefore: Integer;
  lChildHook: TComponent;
  lEdit: TEdit;
  lForm: TForm;
  lFormHook: TComponent;
  lHookHeld: Boolean;
  lHookProbe: TActionMenuHookLifetimeProbe;
  lList: TListBox;
  lOriginal: TWndMethod;
  lRoot: IRawElementProviderSimple;
  lTeardown: TProc;
  lToreDown: Boolean;
  lWinCallsAtReturn: Integer;
  lWinEvents: IWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents);
  lHookProbe := TActionMenuHookLifetimeProbe.Create(nil);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Initial value';
    lList := TListBox.Create(lForm);
    lList.Parent := lForm;
    lList.Items.Add('First');
    lList.Items.Add('Second');
    lForm.HandleNeeded;
    lEdit.HandleNeeded;
    lList.HandleNeeded;
    lList.ItemIndex := 0;
    lOriginal := lForm.WindowProc;
    TAccessibilityManager.Install(lForm);
    TAccessibilityManagerInternals.ReadInstalledWindowHooks(lForm, nil, lFormHook, lChildHook);
    Assert.IsTrue(lFormHook <> nil);
    lHookProbe.Watch(lFormHook);
    lHookHeld := False;
    lToreDown := False;
    lWinCallsAtReturn := -1;
    lTeardown :=
      procedure
      begin
        if lToreDown then
        begin
          Exit;
        end;
        lToreDown := True;
        if aTarget = TIdleTeardownTarget.ittControl then
        begin
          FreeAndNil(lEdit);
        end else begin
          TAccessibilityManager.Uninstall;
        end;
        lWinCallsAtReturn := lWinEvents.CallCount;
        lHookHeld := lHookProbe.Hook <> nil;
      end;

    lEdit.Hint := 'Updated hint';
    lEdit.Text := 'Updated value';
    if aUseTimer then
    begin
      lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
    end;
    lCallsBefore := lApi.PropertyChangedCalls;
    if aTarget = TIdleTeardownTarget.ittListener then
    begin
      lApi.WatchActionMenu(0, TActionMenuReentryPoint.rpListener, lTeardown);
    end else begin
      lApi.SetIdleObserver(
        procedure(const aKind: string; aHwnd: HWND; const aProvider: IRawElementProviderSimple)
        begin
          if aKind = cIdlePropertyCallout then
          begin
            lTeardown;
          end;
        end);
    end;
    if aUseTimer then
    begin
      DispatchIdleMaintenanceTimer;
    end else begin
      DispatchApplicationIdle;
    end;

    Assert.IsTrue(lToreDown, 'The synchronization callout must run.');
    Assert.IsTrue(lHookHeld, 'The current form hook must outlive the callback.');
    if aTarget = TIdleTeardownTarget.ittControl then
    begin
      Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
      Assert.AreEqual(0, lHookProbe.ReleaseCount);
    end else begin
      Assert.IsFalse(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
      Assert.IsTrue((TMethod(lOriginal).Code = TMethod(lForm.WindowProc).Code) and
        (TMethod(lOriginal).Data = TMethod(lForm.WindowProc).Data));
      Assert.AreEqual(1, lHookProbe.ReleaseCount, 'Release the detached hook once its pass ends.');
    end;
    Assert.AreEqual(lWinCallsAtReturn, lWinEvents.CallCount, 'Do not publish a WinEvent after teardown.');
    if aTarget = TIdleTeardownTarget.ittListener then
    begin
      Assert.AreEqual(lCallsBefore, lApi.PropertyChangedCalls, 'Do not raise UIA after listener lookup retires the hook.');
    end else begin
      Assert.AreEqual(lCallsBefore + 1, lApi.PropertyChangedCalls, 'Stop at the property event that runs teardown.');
    end;

    lApi.SetIdleObserver(nil);
    lApi.WatchActionMenu(0, TActionMenuReentryPoint.rpListener, nil);
    lApi.ResetClientsAreListeningCalls;
    TAccessibilityProviderEvents.BeginEventBatch;
    try
      Assert.IsTrue(TAccessibilityProviderEvents.ClientsAreListening(lApi));
      Assert.AreEqual(1, lApi.ClientsAreListeningCalls, 'The next batch must query its own listener state.');
    finally
      TAccessibilityProviderEvents.EndEventBatch;
    end;
  finally
    lApi.SetIdleObserver(nil);
    lApi.WatchActionMenu(0, TActionMenuReentryPoint.rpListener, nil);
    // The closures share one frame that holds lTeardown, a reference to itself; clear it to break the cycle.
    lTeardown := nil;
    lForm.Free;
    lHookProbe.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeIdleCallbackStopsEventsAfterUninstall(aFromWinEvent, aStructure: Boolean);
var
  lApi: IManagerTestUiaApi;
  lButton: TButton;
  lCalloutKind: string;
  lForm: TForm;
  lHost: TWindowProcProbe;
  lLabel: TLabel;
  lRoot: IRawElementProviderSimple;
  lTeardown: TProc;
  lToreDown: Boolean;
  lUiaCallsAtReturn: Integer;
  lWinCallsAtReturn: Integer;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  lForm := CreateIdleSyncForm(lButton);
  lHost := TWindowProcProbe.Create;
  try
    TAccessibilityManager.Install(lForm);
    TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
    lToreDown := False;
    lUiaCallsAtReturn := -1;
    lWinCallsAtReturn := -1;
    lTeardown :=
      procedure
      begin
        if lToreDown then
        begin
          Exit;
        end;
        lToreDown := True;
        TAccessibilityManager.Uninstall;
        lUiaCallsAtReturn := lApi.PropertyChangedCalls;
        lWinCallsAtReturn := lWinEvents.Calls;
      end;

    lButton.Caption := 'Updated action';
    lButton.Hint := 'Updated hint';
    if aFromWinEvent then
    begin
      lWinEvents.OnEvent := lTeardown;
    end else begin
      lHost.Prior := lForm.WindowProc;
      lForm.WindowProc := lHost.WindowProc;
      lCalloutKind := cIdlePropertyCallout;
      if aStructure then
      begin
        lCalloutKind := cIdleStructureCallout;
        lLabel := TLabel.Create(lForm);
        lLabel.Caption := 'Added at runtime';
        lLabel.Parent := lForm;
      end;
      lApi.SetIdleObserver(
        procedure(const aKind: string; aHwnd: HWND; const aProvider: IRawElementProviderSimple)
        begin
          if aKind = lCalloutKind then
          begin
            lTeardown;
          end;
        end);
    end;

    DispatchApplicationIdle;
    Assert.IsTrue(lToreDown, 'The configured event callout must uninstall the manager.');
    Assert.IsFalse(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.AreEqual(lWinCallsAtReturn, lWinEvents.Calls, 'Do not publish a WinEvent after uninstall.');
    Assert.AreEqual(lUiaCallsAtReturn, lApi.PropertyChangedCalls, 'Do not publish a UIA property event after uninstall.');
  finally
    lApi.SetIdleObserver(nil);
    lWinEvents.OnEvent := nil;
    // The closures share one frame that holds lTeardown, a reference to itself; clear it to break the cycle.
    lTeardown := nil;
    lForm.Free;
    lHost.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ActionMenuWinEventFailureIsLoggedAndLeavesNextSelectionUsable;
var
  lCallsBefore: Integer;
  lFixture: TActionMenuHookFixture;
  lLogFile: string;
  lLogText: string;
begin
  lFixture := TActionMenuHookFixture.Create;
  try
    lLogFile := TPath.GetTempFileName;
    try
      TAccessibilityDiagnostics.Configure(lLogFile);
      lFixture.fApi.WatchActionMenu(lFixture.fMenuBar.Handle, TActionMenuReentryPoint.rpNotification,
        procedure
        begin
          raise EInvalidOperation.Create('Synthetic WinEvent notification failure.');
        end);
      lCallsBefore := lFixture.fApi.NotificationCalls;
      lFixture.DispatchSelection(1);
      Assert.AreEqual(lCallsBefore + 1, lFixture.fApi.NotificationCalls);

      lFixture.fApi.WatchActionMenu(0, TActionMenuReentryPoint.rpNotification, nil);
      lFixture.DispatchSelection(0);
      Assert.AreEqual(lCallsBefore + 2, lFixture.fApi.NotificationCalls);
      Assert.AreEqual('File', lFixture.fApi.LastNotificationText);
      RequireDiagnosticsFlush;
      TAccessibilityDiagnostics.Disable;
      lLogText := TFile.ReadAllText(lLogFile);
      Assert.Contains(lLogText, 'Action menu WinEvent callback failed: EInvalidOperation');
      Assert.Contains(lLogText, 'Synthetic WinEvent notification failure.');
    finally
      TAccessibilityDiagnostics.Disable;
      if TFile.Exists(lLogFile) then
      begin
        TFile.Delete(lLogFile);
      end;
    end;
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.FormGetObjectExceptionFallsBackAndKeepsBothRoutesUsable;
var
  lAccessible: IAccessible;
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lPrior: TWindowProcProbe;
  lPriorCalls: Integer;
  lRaised: Boolean;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  lPrior := TWindowProcProbe.Create;
  try
    lForm.HandleNeeded;
    lPrior.Prior := lForm.WindowProc;
    lForm.WindowProc := lPrior.WindowProc;
    TAccessibilityManager.Install(lForm);
    lRaised := False;
    lApi.WatchActionMenu(lForm.Handle, TActionMenuReentryPoint.rpUia,
      procedure
      begin
        lRaised := True;
        raise EInvalidOperation.Create('Synthetic UIA window handout failure.');
      end);
    lPriorCalls := lPrior.GetObjectCalls;
    lForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId);
    Assert.IsTrue(lRaised);
    Assert.AreEqual(lPriorCalls + 1, lPrior.GetObjectCalls, 'The previous WindowProc must receive the failed request.');
    lApi.WatchActionMenu(0, TActionMenuReentryPoint.rpUia, nil);

    Assert.AreEqual<LRESULT>(2468, lForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId));
    lAccessible := AccessibleFromLResult(lForm.Perform(WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)), 0);
    Assert.IsNotNull(lAccessible);
  finally
    lApi.WatchActionMenu(0, TActionMenuReentryPoint.rpUia, nil);
    lForm.Free;
    lPrior.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeStateProbeLogsProviderFailureOnce;
var
  lFailures: Integer;
  lForm: TForm;
  lLogFile: string;
  lPanel: TPanel;
  lRegistry: IAccessibilityAdapterRegistry;
begin
  ResetManager;
  lLogFile := TPath.GetTempFileName;
  lForm := TForm.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.HandleNeeded;
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
    lRegistry.RegisterAdapter(TPanel, TStateFailurePanelAdapter.Create);
    TAccessibilityManager.Install(lForm, lRegistry);
    TAccessibilityDiagnostics.Configure(lLogFile);

    lPanel.Perform(WM_LBUTTONUP, 0, 0);
    RequireDiagnosticsFlush;
    TAccessibilityDiagnostics.Disable;
    lFailures := 0;
    for var lLine in TFile.ReadAllLines(lLogFile) do
    begin
      if lLine.Contains('Manager Get_ToggleState failed: HRESULT $8000FFFF') then
      begin
        Inc(lFailures);
      end;
    end;
    Assert.AreEqual(1, lFailures);
  finally
    TAccessibilityDiagnostics.Disable;
    ResetManager;
    lForm.Free;
    TFile.Delete(lLogFile);
  end;
end;

procedure TAccessibilityManagerTests.RuntimeIdleStructureCallbackCanChangeLaterForms(aDestroy: Boolean);
var
  lActivated: Boolean;
  lApi: IManagerTestUiaApi;
  lFirst: TForm;
  lFirstRoot: IRawElementProviderSimple;
  lLater: TForm;
  lLaterRoot: IRawElementProviderSimple;
  lSurvivor: TForm;
  lSurvivorRoot: IRawElementProviderSimple;
  lStructureEvents: TList<IRawElementProviderSimple>;

  procedure AddLabel(aForm: TForm);
  var
    lLabel: TLabel;
  begin
    lLabel := TLabel.Create(aForm);
    lLabel.Caption := 'Added at runtime';
    lLabel.Parent := aForm;
  end;

begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lStructureEvents := TList<IRawElementProviderSimple>.Create;
  lFirst := TForm.Create(nil);
  lLater := TForm.Create(nil);
  lSurvivor := TForm.Create(nil);
  try
    lFirst.HandleNeeded;
    lLater.HandleNeeded;
    lSurvivor.HandleNeeded;
    TAccessibilityManager.Install(lFirst);
    TAccessibilityManager.Install(lLater);
    TAccessibilityManager.Install(lSurvivor);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lFirst, lFirstRoot));
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lLater, lLaterRoot));
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lSurvivor, lSurvivorRoot));
    AddLabel(lFirst);
    AddLabel(lLater);
    AddLabel(lSurvivor);

    lActivated := False;
    lApi.SetIdleObserver(
      procedure(const aKind: string; aHwnd: HWND; const aProvider: IRawElementProviderSimple)
      begin
        if aKind <> cIdleStructureCallout then
        begin
          Exit;
        end;
        lStructureEvents.Add(aProvider);
        if (aProvider = lFirstRoot) and (lStructureEvents.Count = 1) then
        begin
          if aDestroy then
          begin
            FreeAndNil(lLater);
          end else begin
            lActivated := lLater.SetFocusedControl(lLater) and (Screen.CustomForms[0] = lLater);
          end;
        end;
      end);
    DispatchApplicationIdle;
    if aDestroy then
    begin
      Assert.IsTrue(lLater = nil);
      Assert.AreEqual<NativeInt>(2, lStructureEvents.Count);
      Assert.IsFalse(lStructureEvents.Contains(lLaterRoot), 'Skip the retired registration.');
    end else begin
      Assert.IsTrue(lActivated, 'Activation must move the later form to the front of Screen.CustomForms.');
      Assert.AreEqual<NativeInt>(3, lStructureEvents.Count);
      Assert.IsTrue(lStructureEvents.Contains(lLaterRoot), 'Reconcile the activated form in this pass.');
    end;
    Assert.IsTrue(lStructureEvents[0] = lFirstRoot);
    Assert.IsTrue(lStructureEvents.Last = lSurvivorRoot, 'Finish the surviving form in the same pass.');
    DispatchApplicationIdle;
    Assert.AreEqual<NativeInt>(3 - Ord(aDestroy), lStructureEvents.Count, 'Do not repeat any completed reconciliation.');
  finally
    lApi.SetIdleObserver(nil);
    lSurvivor.Free;
    lLater.Free;
    lFirst.Free;
    lStructureEvents.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.ApplicationDiscoversActiveFormUnderReplacement(aForward: Boolean);
var
  lCallsBefore: Integer;
  lDone: Boolean;
  lForm: TForm;
  lIdle: TIdleEvent;
  lInactiveForm: TForm;
  lOriginal: TNotifyEvent;
  lPrior: TActiveFormChangeProbe;
  lPriorCallsBefore: Integer;
  lRecorder: IFormInstallRecorder;
  lReplacement: TChainedActiveFormChangeProbe;
  lReplacementHandler: TNotifyEvent;
begin
  ResetManager;
  lOriginal := Screen.OnActiveFormChange;
  lPrior := TActiveFormChangeProbe.Create;
  lReplacement := TChainedActiveFormChangeProbe.Create;
  lForm := nil;
  lInactiveForm := nil;
  try
    Screen.OnActiveFormChange := lPrior.HandleActiveFormChange;
    lRecorder := TFormInstallRecorder.Create;
    TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
    TAccessibilityManager.Install(Application);
    if aForward then
    begin
      lReplacement.Prior := Screen.OnActiveFormChange;
    end;
    lReplacementHandler := lReplacement.HandleActiveFormChange;
    Screen.OnActiveFormChange := lReplacementHandler;

    lInactiveForm := TForm.Create(nil);
    lForm := TForm.Create(nil);
    lCallsBefore := lReplacement.Calls;
    lPriorCallsBefore := lPrior.Calls;
    lForm.Show;
    if Screen.ActiveCustomForm <> lForm then
    begin
      Assert.IsTrue(lForm.SetFocusedControl(lForm));
    end;
    Assert.IsTrue(Screen.ActiveCustomForm = lForm);
    Assert.AreEqual(Succ(lCallsBefore), lReplacement.Calls);
    Assert.AreEqual(lPriorCallsBefore + Ord(aForward), lPrior.Calls);

    if Assigned(Application.OnIdle) then
    begin
      DispatchApplicationIdle;
      DispatchApplicationIdle;
    end;
    Assert.AreEqual(1, lRecorder.CountFor(lForm), 'The newly active form must be installed exactly once.');
    Assert.AreEqual(0, lRecorder.CountFor(lInactiveForm), 'An inactive future form must not be installed by idle.');
    Assert.AreEqual(Succ(lCallsBefore), lReplacement.Calls, 'Idle discovery must not replay the Screen event.');

    lIdle := Application.OnIdle;
    TAccessibilityManager.Uninstall;
    Assert.IsTrue((TMethod(Screen.OnActiveFormChange).Code = TMethod(lReplacementHandler).Code) and
      (TMethod(Screen.OnActiveFormChange).Data = TMethod(lReplacementHandler).Data));
    Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);

    Assert.IsTrue(lInactiveForm.SetFocusedControl(lInactiveForm));
    lDone := True;
    lIdle(Application, lDone);
    Assert.AreEqual(0, lRecorder.CountFor(lInactiveForm), 'Uninstall must disable idle discovery.');
  finally
    Screen.OnActiveFormChange := lPrior.HandleActiveFormChange;
    ResetManager;
    Screen.OnActiveFormChange := lOriginal;
    HideTestForm(lForm);
    lForm.Free;
    lInactiveForm.Free;
    lReplacement.Free;
    lPrior.Free;
  end;
end;

procedure TAccessibilityManagerTests.ActiveFormHandlerReplacedDuringInstall(aUninstall: Boolean);
var
  lFutureForm: TForm;
  lOriginal: TNotifyEvent;
  lOuterForm: TForm;
  lPrior: TActiveFormChangeProbe;
  lRecorder: IFormInstallRecorder;
  lRecorderObject: TFormInstallRecorder;
  lReplacement: TChainedActiveFormChangeProbe;
  lReplacementHandler: TNotifyEvent;
begin
  ResetManager;
  lOriginal := Screen.OnActiveFormChange;
  lPrior := TActiveFormChangeProbe.Create;
  lReplacement := TChainedActiveFormChangeProbe.Create;
  lFutureForm := nil;
  lOuterForm := nil;
  lRecorderObject := TFormInstallRecorder.Create;
  lRecorder := lRecorderObject;
  try
    Screen.OnActiveFormChange := lPrior.HandleActiveFormChange;
    TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
    TAccessibilityManager.Install(Application);

    lOuterForm := TForm.Create(nil);
    lReplacementHandler := lReplacement.HandleActiveFormChange;
    lRecorderObject.fOnInstall :=
      procedure(aForm: TCustomForm)
      begin
        if aForm <> lOuterForm then
        begin
          Exit;
        end;
        Screen.OnActiveFormChange := lReplacementHandler;
        lFutureForm := TForm.Create(nil);
        Assert.IsTrue(lFutureForm.SetFocusedControl(lFutureForm));
        Assert.IsTrue(Screen.ActiveCustomForm = lFutureForm);
        if Assigned(Application.OnIdle) then
        begin
          DispatchApplicationIdle;
        end;
        Assert.AreEqual(0, lRecorder.CountFor(lFutureForm), 'Idle must respect the in-flight install.');
        if aUninstall then
        begin
          TAccessibilityManager.Uninstall;
        end;
      end;

    TAccessibilityManager.Install(lOuterForm);
    Assert.IsNotNull(lFutureForm, 'The install callout did not run.');
    Assert.AreEqual(1, lReplacement.Calls);
    Assert.AreEqual(1 - Ord(aUninstall), lRecorder.CountFor(lFutureForm));
    Assert.AreEqual(not aUninstall, TAccessibilityManagerInternals.ApplicationInstalled);
    if aUninstall then
    begin
      Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);
    end;
    Assert.IsTrue((TMethod(Screen.OnActiveFormChange).Code = TMethod(lReplacementHandler).Code) and
      (TMethod(Screen.OnActiveFormChange).Data = TMethod(lReplacementHandler).Data));
  finally
    lRecorderObject.fOnInstall := nil;
    Screen.OnActiveFormChange := lPrior.HandleActiveFormChange;
    ResetManager;
    Screen.OnActiveFormChange := lOriginal;
    lFutureForm.Free;
    lOuterForm.Free;
    lReplacement.Free;
    lPrior.Free;
  end;
end;

function IsIdleHandler(const aHandler: TIdleEvent; aProbe: TIdleProbe): Boolean;
var
  lExpected: TIdleEvent;
begin
  lExpected := aProbe.HandleIdle;
  Result := (TMethod(aHandler).Code = TMethod(lExpected).Code) and (TMethod(aHandler).Data = TMethod(lExpected).Data);
end;

// Leaves no idle chain state behind: an uninstall with the framework's predecessor on top clears the chain.
procedure ResetIdleChain(aPrevious: TIdleProbe; const aOriginalIdle: TIdleEvent);
begin
  Application.OnIdle := aPrevious.HandleIdle;
  ResetManager;
  Application.OnIdle := aOriginalIdle;
end;

procedure TAccessibilityManagerTests.IdleNonForwardingReplacementKeepsRuntimeSync;
var
  lApi: IManagerTestUiaApi;
  lBase: TIdleProbe;
  lFirstButton: TButton;
  lFirstForm: TForm;
  lMine: TIdleProbe;
  lOriginalIdle: TIdleEvent;
  lSecondButton: TButton;
  lSecondForm: TForm;
begin
  ResetManager;
  lOriginalIdle := Application.OnIdle;
  lBase := TIdleProbe.Create;
  lMine := TIdleProbe.Create;
  lFirstForm := nil;
  lSecondForm := nil;
  try
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    Application.OnIdle := lBase.HandleIdle;
    lFirstForm := CreateIdleSyncForm(lFirstButton);
    TAccessibilityManager.Install(lFirstForm);
    // The application replaces OnIdle without forwarding, as a main form's OnCreate often does.
    Application.OnIdle := lMine.HandleIdle;

    lSecondForm := CreateIdleSyncForm(lSecondButton);
    TAccessibilityManager.Install(lSecondForm);
    Assert.IsFalse(IsIdleHandler(Application.OnIdle, lMine), 'A form install must put the framework back on top.');
    RealizeIdleSyncProvider(lSecondForm);
    lSecondButton.Caption := 'Updated action';
    DispatchApplicationIdle;
    Assert.AreEqual(1, lMine.Calls, 'The non-forwarding replacement must be called once per idle event.');
    Assert.AreEqual(0, lBase.Calls, 'A handler replaced without forwarding must not be called again.');
    Assert.AreEqual(1, lApi.PropertyChangedCalls, 'Runtime synchronization must run again after the form install.');

    lSecondButton.Caption := 'Second update';
    DispatchApplicationIdle;
    Assert.AreEqual(2, lMine.Calls, 'The replacement must be called once on the next idle event.');
    Assert.AreEqual(0, lBase.Calls, 'The replaced handler must stay dropped on the next idle event.');
    Assert.AreEqual(2, lApi.PropertyChangedCalls, 'Runtime synchronization must run on the next idle event.');

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleHandler(Application.OnIdle, lMine), 'Uninstall must hand OnIdle back to the replacement.');
    DispatchApplicationIdle;
    Assert.AreEqual(3, lMine.Calls, 'The restored replacement must be called once.');
    Assert.AreEqual(0, lBase.Calls, 'The restored replacement does not forward, so the replaced handler is not called.');

    TAccessibilityManager.Install(lSecondForm);
    Assert.IsFalse(IsIdleHandler(Application.OnIdle, lMine), 'A re-install must put the framework back on top.');
    DispatchApplicationIdle;
    Assert.AreEqual(4, lMine.Calls, 'After a re-install the replacement must be called exactly once.');
    Assert.AreEqual(0, lBase.Calls, 'After a re-install the replaced handler must not be called.');

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleHandler(Application.OnIdle, lMine), 'The final uninstall must leave the replacement on top.');
  finally
    ResetIdleChain(lBase, lOriginalIdle);
    lSecondForm.Free;
    lFirstForm.Free;
    lMine.Free;
    lBase.Free;
  end;
end;

procedure TAccessibilityManagerTests.IdleCoveringHandlersAreEachCalledOnce;
var
  lApi: IManagerTestUiaApi;
  lBase: TIdleProbe;
  lFirstButton: TButton;
  lFirstForm: TForm;
  lFourthButton: TButton;
  lFourthForm: TForm;
  lInner: TIdleProbe;
  lMine: TIdleProbe;
  lOriginalIdle: TIdleEvent;
  lOuter: TIdleProbe;
  lSecondButton: TButton;
  lSecondForm: TForm;
  lThirdButton: TButton;
  lThirdForm: TForm;
begin
  ResetManager;
  lOriginalIdle := Application.OnIdle;
  lBase := TIdleProbe.Create;
  lInner := TIdleProbe.Create;
  lOuter := TIdleProbe.Create;
  lMine := TIdleProbe.Create;
  lFirstForm := nil;
  lSecondForm := nil;
  lThirdForm := nil;
  lFourthForm := nil;
  try
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    Application.OnIdle := lBase.HandleIdle;
    lFirstForm := CreateIdleSyncForm(lFirstButton);
    TAccessibilityManager.Install(lFirstForm);

    // A forwarding handler covers the framework, then a form install retakes the top.
    lInner.Prior := Application.OnIdle;
    Application.OnIdle := lInner.HandleIdle;
    lSecondForm := CreateIdleSyncForm(lSecondButton);
    TAccessibilityManager.Install(lSecondForm);
    RealizeIdleSyncProvider(lSecondForm);
    lSecondButton.Caption := 'Updated action';
    DispatchApplicationIdle;
    Assert.AreEqual(1, lInner.Calls, 'The forwarding cover must be called once.');
    Assert.AreEqual(1, lBase.Calls, 'The predecessor must be called once under a forwarding cover.');
    Assert.AreEqual(1, lApi.PropertyChangedCalls, 'Runtime synchronization must run once under a forwarding cover.');

    // A second forwarding cover: both covers stay in the chain, each called once.
    lOuter.Prior := Application.OnIdle;
    Application.OnIdle := lOuter.HandleIdle;
    lThirdForm := CreateIdleSyncForm(lThirdButton);
    TAccessibilityManager.Install(lThirdForm);
    DispatchApplicationIdle;
    Assert.AreEqual(1, lOuter.Calls, 'The second cover must be called once.');
    Assert.AreEqual(2, lInner.Calls, 'The first cover must still be called once per idle event.');
    Assert.AreEqual(2, lBase.Calls, 'The predecessor must still be called once per idle event.');

    // Uninstall hands the top back to the latest cover; the framework handler stays a passive forwarder below it.
    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleHandler(Application.OnIdle, lOuter), 'Uninstall must hand OnIdle back to the latest cover.');
    DispatchApplicationIdle;
    Assert.AreEqual(2, lOuter.Calls, 'After uninstall the latest cover must be called once.');
    Assert.AreEqual(3, lInner.Calls, 'After uninstall the first cover must be reached once through the framework.');
    Assert.AreEqual(3, lBase.Calls, 'After uninstall the predecessor must be reached once through the framework.');

    // A re-install after the covered uninstall must not chain the framework handler to itself.
    TAccessibilityManager.Install(lSecondForm);
    Assert.IsFalse(IsIdleHandler(Application.OnIdle, lOuter), 'A re-install must put the framework back on top.');
    DispatchApplicationIdle;
    Assert.AreEqual(3, lOuter.Calls, 'After a re-install the latest cover must be called once.');
    Assert.AreEqual(4, lInner.Calls, 'After a re-install the first cover must be called once.');
    Assert.AreEqual(4, lBase.Calls, 'After a re-install the predecessor must be called once.');

    // A non-forwarding replacement drops every handler below it, the framework's original predecessor included.
    Application.OnIdle := lMine.HandleIdle;
    lFourthForm := CreateIdleSyncForm(lFourthButton);
    TAccessibilityManager.Install(lFourthForm);
    DispatchApplicationIdle;
    DispatchApplicationIdle;
    Assert.AreEqual(2, lMine.Calls, 'The non-forwarding replacement must be called once per idle event.');
    Assert.AreEqual(3, lOuter.Calls, 'A cover replaced without forwarding must not be called again.');
    Assert.AreEqual(4, lInner.Calls, 'A cover below a replaced cover must not be called again.');
    Assert.AreEqual(4, lBase.Calls, 'The original predecessor below a non-forwarding replacement must not be called.');

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleHandler(Application.OnIdle, lMine), 'The final uninstall must leave the replacement on top.');
  finally
    ResetIdleChain(lBase, lOriginalIdle);
    lFourthForm.Free;
    lThirdForm.Free;
    lSecondForm.Free;
    lFirstForm.Free;
    lMine.Free;
    lOuter.Free;
    lInner.Free;
    lBase.Free;
  end;
end;

function IsIdleMethod(const aHandler, aExpected: TIdleEvent): Boolean;
begin
  Result := (TMethod(aHandler).Code = TMethod(aExpected).Code) and (TMethod(aHandler).Data = TMethod(aExpected).Data);
end;

procedure TAccessibilityManagerTests.IdleCoveringHandlerExceptionLeavesChainUsable;
var
  lApi: IManagerTestUiaApi;
  lBase: TIdleProbe;
  lCover: TIdleActionProbe;
  lFirstButton: TButton;
  lFirstForm: TForm;
  lOriginalIdle: TIdleEvent;
  lSecondButton: TButton;
  lSecondForm: TForm;
begin
  ResetManager;
  lOriginalIdle := Application.OnIdle;
  lBase := TIdleProbe.Create;
  lCover := TIdleActionProbe.Create;
  lFirstForm := nil;
  lSecondForm := nil;
  try
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    Application.OnIdle := lBase.HandleIdle;
    lFirstForm := CreateIdleSyncForm(lFirstButton);
    TAccessibilityManager.Install(lFirstForm);
    lCover.Prior := Application.OnIdle;
    Application.OnIdle := lCover.HandleIdle;
    lSecondForm := CreateIdleSyncForm(lSecondButton);
    TAccessibilityManager.Install(lSecondForm);
    RealizeIdleSyncProvider(lSecondForm);

    lCover.RaiseNext := True;
    Assert.WillRaise(
      procedure
      begin
        DispatchApplicationIdle;
      end, EIdleProbeFailure, 'The covering handler''s exception must reach the caller.');
    Assert.AreEqual(1, lCover.Calls, 'The raising cover must be called once.');
    Assert.AreEqual(0, lBase.Calls, 'The cover raised before forwarding, so the predecessor is not called.');

    lSecondButton.Caption := 'Updated action';
    DispatchApplicationIdle;
    Assert.AreEqual(2, lCover.Calls, 'The next idle event must call the cover once.');
    Assert.AreEqual(1, lBase.Calls, 'The raised dispatch must not drop the predecessor.');
    Assert.AreEqual(1, lApi.PropertyChangedCalls, 'Runtime synchronization must run on the next idle event.');
    DispatchApplicationIdle;
    Assert.AreEqual(3, lCover.Calls, 'Each later idle event must call the cover once.');
    Assert.AreEqual(2, lBase.Calls, 'Each later idle event must call the predecessor once.');

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleMethod(Application.OnIdle, lCover.HandleIdle), 'Uninstall must hand OnIdle back to the cover.');
  finally
    ResetIdleChain(lBase, lOriginalIdle);
    lSecondForm.Free;
    lFirstForm.Free;
    lCover.Free;
    lBase.Free;
  end;
end;

procedure TAccessibilityManagerTests.IdleCoveringHandlerCanReinstallDuringDispatch;
var
  lApi: IManagerTestUiaApi;
  lBase: TIdleProbe;
  lCover: TIdleActionProbe;
  lFirstButton: TButton;
  lFirstForm: TForm;
  lOriginalIdle: TIdleEvent;
  lSecondButton: TButton;
  lSecondForm: TForm;
begin
  ResetManager;
  lOriginalIdle := Application.OnIdle;
  lBase := TIdleProbe.Create;
  lCover := TIdleActionProbe.Create;
  lFirstForm := nil;
  lSecondForm := nil;
  try
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    Application.OnIdle := lBase.HandleIdle;
    lFirstForm := CreateIdleSyncForm(lFirstButton);
    TAccessibilityManager.Install(lFirstForm);
    lCover.Prior := Application.OnIdle;
    Application.OnIdle := lCover.HandleIdle;
    lSecondForm := CreateIdleSyncForm(lSecondButton);
    TAccessibilityManager.Install(lSecondForm);

    // The cover uninstalls and re-installs the second form while the framework's handler is dispatching to it.
    lCover.BeforeForward :=
      procedure
      begin
        TAccessibilityManager.Uninstall;
        TAccessibilityManager.Install(lSecondForm);
      end;
    DispatchApplicationIdle;
    Assert.AreEqual(1, lCover.Calls, 'The cover must be called once.');
    Assert.AreEqual(1, lBase.Calls, 'The forwarding cover must still reach the predecessor once.');
    Assert.IsFalse(IsIdleMethod(Application.OnIdle, lCover.HandleIdle),
      'The install from inside the dispatch must leave the framework on top.');
    Assert.AreEqual(1, TAccessibilityManagerInternals.InstalledFormCount,
      'Only the re-installed form must be installed after the dispatch.');

    RealizeIdleSyncProvider(lSecondForm);
    lSecondButton.Caption := 'Updated action';
    DispatchApplicationIdle;
    Assert.AreEqual(2, lCover.Calls, 'The next idle event must call the cover once.');
    Assert.AreEqual(2, lBase.Calls, 'The next idle event must call the predecessor once.');
    Assert.AreEqual(1, lApi.PropertyChangedCalls, 'Runtime synchronization must run for the re-installed form.');

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleMethod(Application.OnIdle, lCover.HandleIdle), 'Uninstall must hand OnIdle back to the cover.');
  finally
    ResetIdleChain(lBase, lOriginalIdle);
    lSecondForm.Free;
    lFirstForm.Free;
    lCover.Free;
    lBase.Free;
  end;
end;

procedure TAccessibilityManagerTests.IdleRestoredChainHandlerDropsHandlersAboveIt;
var
  lApi: IManagerTestUiaApi;
  lBase: TIdleProbe;
  lButton: TButton;
  lForms: array[0..3] of TForm;
  i: Integer;
  lLater: TIdleProbe;
  lOriginalIdle: TIdleEvent;
  lRestored: TIdleProbe;
begin
  ResetManager;
  lOriginalIdle := Application.OnIdle;
  lBase := TIdleProbe.Create;
  lRestored := TIdleProbe.Create;
  lLater := TIdleProbe.Create;
  for i := Low(lForms) to High(lForms) do
  begin
    lForms[i] := nil;
  end;
  try
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    Application.OnIdle := lBase.HandleIdle;
    lForms[0] := CreateIdleSyncForm(lButton);
    TAccessibilityManager.Install(lForms[0]);
    // Two forwarding covers, each displaced by a form install: the chain is base, restored, later.
    lRestored.Prior := Application.OnIdle;
    Application.OnIdle := lRestored.HandleIdle;
    lForms[1] := CreateIdleSyncForm(lButton);
    TAccessibilityManager.Install(lForms[1]);
    lLater.Prior := Application.OnIdle;
    Application.OnIdle := lLater.HandleIdle;
    lForms[2] := CreateIdleSyncForm(lButton);
    TAccessibilityManager.Install(lForms[2]);

    // The application puts the earlier cover back, as it would before freeing the later cover's owner.
    Application.OnIdle := lRestored.HandleIdle;
    DispatchApplicationIdle;
    Assert.AreEqual(1, lRestored.Calls, 'The restored cover must be called once.');
    Assert.AreEqual(1, lBase.Calls, 'The restored cover forwards, so the base handler must be called once.');
    Assert.AreEqual(0, lLater.Calls, 'The later cover is no longer reachable and must not be called.');

    // The next form install retakes the top above the restored cover; the later cover must stay out of the chain.
    lForms[3] := CreateIdleSyncForm(lButton);
    TAccessibilityManager.Install(lForms[3]);
    Assert.IsFalse(IsIdleHandler(Application.OnIdle, lRestored), 'A form install must put the framework back on top.');
    RealizeIdleSyncProvider(lForms[3]);
    lButton.Caption := 'Updated action';
    DispatchApplicationIdle;
    Assert.AreEqual(0, lLater.Calls, 'The handler above the restored cover must never be called again.');
    Assert.AreEqual(2, lRestored.Calls, 'The restored cover must be called once per idle event.');
    Assert.AreEqual(2, lBase.Calls, 'The base handler must be called once per idle event.');
    Assert.AreEqual(1, lApi.PropertyChangedCalls, 'Runtime synchronization must run once.');

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleHandler(Application.OnIdle, lRestored), 'Uninstall must hand OnIdle back to the restored cover.');
    DispatchApplicationIdle;
    Assert.AreEqual(0, lLater.Calls, 'After uninstall the dropped cover must not be called.');
    Assert.AreEqual(3, lRestored.Calls, 'After uninstall the restored cover must be called once.');
    Assert.AreEqual(3, lBase.Calls, 'After uninstall the base handler must be reached once.');
  finally
    ResetIdleChain(lBase, lOriginalIdle);
    for i := High(lForms) downto Low(lForms) do
    begin
      lForms[i].Free;
    end;
    lLater.Free;
    lRestored.Free;
    lBase.Free;
  end;
end;

procedure TAccessibilityManagerTests.IdleDroppedHandlersStayDroppedAfterUninstall;
var
  lApi: IManagerTestUiaApi;
  lBase: TIdleProbe;
  lButton: TButton;
  lCover: TIdleProbe;
  lForms: array[0..2] of TForm;
  i: Integer;
  lOriginalIdle: TIdleEvent;
  lReplacement: TIdleProbe;
begin
  ResetManager;
  lOriginalIdle := Application.OnIdle;
  lBase := TIdleProbe.Create;
  lCover := TIdleProbe.Create;
  lReplacement := TIdleProbe.Create;
  for i := Low(lForms) to High(lForms) do
  begin
    lForms[i] := nil;
  end;
  try
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    Application.OnIdle := lBase.HandleIdle;
    lForms[0] := CreateIdleSyncForm(lButton);
    TAccessibilityManager.Install(lForms[0]);
    lCover.Prior := Application.OnIdle;
    Application.OnIdle := lCover.HandleIdle;
    lForms[1] := CreateIdleSyncForm(lButton);
    TAccessibilityManager.Install(lForms[1]);
    // A replacement that does not forward covers the forwarding cover and the base handler.
    Application.OnIdle := lReplacement.HandleIdle;
    lForms[2] := CreateIdleSyncForm(lButton);
    TAccessibilityManager.Install(lForms[2]);

    DispatchApplicationIdle;
    Assert.AreEqual(1, lReplacement.Calls, 'The replacement must be called once.');
    Assert.AreEqual(0, lCover.Calls, 'The handlers below a non-forwarding replacement must not be called.');
    Assert.AreEqual(0, lBase.Calls, 'The base handler below a non-forwarding replacement must not be called.');

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleHandler(Application.OnIdle, lReplacement), 'Uninstall must hand OnIdle back to the replacement.');
    DispatchApplicationIdle;
    Assert.AreEqual(2, lReplacement.Calls, 'After uninstall the replacement must be called once.');

    TAccessibilityManager.Install(lForms[2]);
    Assert.IsFalse(IsIdleHandler(Application.OnIdle, lReplacement), 'A re-install must put the framework back on top.');
    DispatchApplicationIdle;
    DispatchApplicationIdle;
    Assert.AreEqual(4, lReplacement.Calls, 'After a re-install the replacement must be called once per idle event.');
    Assert.AreEqual(0, lCover.Calls, 'The dropped cover must never be called again.');
    Assert.AreEqual(0, lBase.Calls, 'The dropped base handler must never be called again.');

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleHandler(Application.OnIdle, lReplacement),
      'The final uninstall must hand OnIdle back to the replacement.');
  finally
    ResetIdleChain(lReplacement, lOriginalIdle);
    for i := High(lForms) downto Low(lForms) do
    begin
      lForms[i].Free;
    end;
    lReplacement.Free;
    lCover.Free;
    lBase.Free;
  end;
end;

procedure TAccessibilityManagerTests.IdleForeignTopInChainIsCalledOnce;
var
  lApi: IManagerTestUiaApi;
  lBase: TIdleProbe;
  lCover: TIdleProbe;
  lFirstButton: TButton;
  lFirstForm: TForm;
  lOriginalIdle: TIdleEvent;
  lSecondButton: TButton;
  lSecondForm: TForm;
begin
  ResetManager;
  lOriginalIdle := Application.OnIdle;
  lBase := TIdleProbe.Create;
  lCover := TIdleProbe.Create;
  lFirstForm := nil;
  lSecondForm := nil;
  try
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    Application.OnIdle := lBase.HandleIdle;
    lFirstForm := CreateIdleSyncForm(lFirstButton);
    TAccessibilityManager.Install(lFirstForm);
    lCover.Prior := Application.OnIdle;
    Application.OnIdle := lCover.HandleIdle;
    lSecondForm := CreateIdleSyncForm(lSecondButton);
    TAccessibilityManager.Install(lSecondForm);

    // The application assigns the displaced cover again: the framework is reached through a top that is in its chain.
    Application.OnIdle := lCover.HandleIdle;
    DispatchApplicationIdle;
    Assert.AreEqual(1, lCover.Calls, 'The foreign top in the chain must be called once per idle event.');
    Assert.AreEqual(1, lBase.Calls, 'The base handler must be called once per idle event.');
    DispatchApplicationIdle;
    Assert.AreEqual(2, lCover.Calls, 'The foreign top must be called once on the next idle event.');
    Assert.AreEqual(2, lBase.Calls, 'The base handler must be called once on the next idle event.');

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleHandler(Application.OnIdle, lCover), 'Uninstall under a foreign top must leave it on top.');
    DispatchApplicationIdle;
    Assert.AreEqual(3, lCover.Calls, 'After uninstall the foreign top must be called once.');
    Assert.AreEqual(3, lBase.Calls, 'After uninstall the base handler must be reached once.');
  finally
    ResetIdleChain(lBase, lOriginalIdle);
    lSecondForm.Free;
    lFirstForm.Free;
    lCover.Free;
    lBase.Free;
  end;
end;

procedure TAccessibilityManagerTests.IdleChainOverflowDropsOldestHandlers;
const
  cCoverCount = 40;
  // The chain holds 32 handlers: the base handler and the first eight covers are dropped.
  cFirstKept = 8;
var
  lApi: IManagerTestUiaApi;
  lBase: TIdleProbe;
  lBaseButton: TButton;
  lBaseForm: TForm;
  lButtons: array[0..Pred(cCoverCount)] of TButton;
  lCovers: array[0..Pred(cCoverCount)] of TIdleProbe;
  lExpected: Integer;
  lForms: array[0..Pred(cCoverCount)] of TForm;
  i: Integer;
  lOriginalIdle: TIdleEvent;
begin
  ResetManager;
  lOriginalIdle := Application.OnIdle;
  lBase := TIdleProbe.Create;
  lBaseForm := nil;
  for i := 0 to Pred(cCoverCount) do
  begin
    lCovers[i] := TIdleProbe.Create;
    lForms[i] := nil;
  end;
  try
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    Application.OnIdle := lBase.HandleIdle;
    lBaseForm := CreateIdleSyncForm(lBaseButton);
    TAccessibilityManager.Install(lBaseForm);
    for i := 0 to Pred(cCoverCount) do
    begin
      lCovers[i].Prior := Application.OnIdle;
      Application.OnIdle := lCovers[i].HandleIdle;
      lForms[i] := CreateIdleSyncForm(lButtons[i]);
      TAccessibilityManager.Install(lForms[i]);
    end;

    DispatchApplicationIdle;
    Assert.AreEqual(0, lBase.Calls, 'The oldest handler past the capacity must be dropped.');
    for i := 0 to Pred(cCoverCount) do
    begin
      if i < cFirstKept then
      begin
        lExpected := 0;
      end else begin
        lExpected := 1;
      end;
      Assert.AreEqual(lExpected, lCovers[i].Calls, Format('Cover %d must be called %d time(s).', [i, lExpected]));
    end;

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(IsIdleHandler(Application.OnIdle, lCovers[Pred(cCoverCount)]),
      'Uninstall must hand OnIdle back to the newest cover.');
    DispatchApplicationIdle;
    Assert.AreEqual(0, lBase.Calls, 'The dropped base handler must not be called after uninstall.');
    Assert.AreEqual(0, lCovers[Pred(cFirstKept)].Calls, 'A dropped cover must not be called after uninstall.');
    Assert.AreEqual(2, lCovers[cFirstKept].Calls, 'The oldest kept cover must be reached once after uninstall.');
    Assert.AreEqual(2, lCovers[Pred(cCoverCount)].Calls, 'The newest cover must be called once after uninstall.');
  finally
    ResetIdleChain(lCovers[cFirstKept], lOriginalIdle);
    for i := Pred(cCoverCount) downto 0 do
    begin
      lForms[i].Free;
      lCovers[i].Free;
    end;
    lBaseForm.Free;
    lBase.Free;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeStringGridCellMutationPublishesNameOnce;
var
  lApi: IManagerTestUiaApi;
  lCellProvider: IRawElementProviderSimple;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lRootProvider: IRawElementProviderSimple;
  lValue: OleVariant;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lGrid.Cells[0, 0] := 'Initial cell';
    lGrid.Col := 0;
    lGrid.Row := 0;
    lForm.ActiveControl := lGrid;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lGridFragment := FirstChildFragment(FragmentFromSimple(lRootProvider));
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(0, 0, lCellProvider));
    Assert.AreEqual('Initial cell', ProviderStringProperty(FragmentFromSimple(lCellProvider), UIA_NamePropertyId));

    lGrid.Cells[0, 0] := 'Updated cell';
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual('Updated cell', ProviderStringProperty(FragmentFromSimple(lCellProvider), UIA_NamePropertyId));
    Assert.AreEqual(0, lGrid.Col);
    Assert.AreEqual(0, lGrid.Row);
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_NamePropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.AreEqual('Initial cell', string(lApi.LastPropertyChangedOldValue));
    Assert.AreEqual('Updated cell', string(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lCellProvider);
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_NAMECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lGrid.Handle, lWinEvents.LastHwnd);

    lGrid.Cells[0, 0] := 'Updated cell';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);

    TAccessibilityManager.Uninstall;
    lGrid.Cells[0, 0] := 'After uninstall';
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lCellProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeAdvStringGridCellMutationPublishesNameOnce;
var
  lApi: IManagerTestUiaApi;
  lCellProvider: IRawElementProviderSimple;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lPattern: IUnknown;
  lRootProvider: IRawElementProviderSimple;
  lValue: OleVariant;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  CreateManagerTmsGridFixture(lForm, lGrid);
  try
    lGrid.GotoCell(1, 1);
    lForm.ActiveControl := lGrid;
    TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lGridFragment := FirstChildFragment(FragmentFromSimple(lRootProvider));
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(1, 1, lCellProvider));
    Assert.AreEqual('Alice', ProviderStringProperty(FragmentFromSimple(lCellProvider), UIA_NamePropertyId));

    lGrid.Cells[1, 1] := '<i>Bob</i>';
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual('Bob', ProviderStringProperty(FragmentFromSimple(lCellProvider), UIA_NamePropertyId));
    Assert.AreEqual(1, lGrid.Col);
    Assert.AreEqual(1, lGrid.Row);
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_NamePropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.AreEqual('Alice', string(lApi.LastPropertyChangedOldValue));
    Assert.AreEqual('Bob', string(lApi.LastPropertyChangedNewValue));
    Assert.IsTrue(lApi.LastPropertyChangedProvider = lCellProvider);
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_NAMECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lGrid.Handle, lWinEvents.LastHwnd);

    lGrid.Cells[1, 1] := '<b>Bob</b>';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);

    TAccessibilityManager.Uninstall;
    lGrid.Cells[1, 1] := 'After uninstall';
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lCellProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeAdvStringGridMasksCachedNameInEvents;
const
  cOld = 'synthetic-grid-old-secret';
  cNew = 'synthetic-grid-new-secret';
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lOptIn: Boolean;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  CreateManagerTmsGridFixture(lForm, lGrid);
  try
    lGrid.Cells[1, 1] := cOld;
    lGrid.GotoCell(1, 1);
    lForm.ActiveControl := lGrid;
    TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);

    lGrid.DefaultEditor := edPassword;
    lGrid.Cells[1, 1] := cNew;
    lDone := True;
    Application.OnIdle(Application, lDone);

    lOptIn := TAccessibilityEditProtection.ProcessAllowsReadback;
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_NamePropertyId, lApi.LastPropertyChangedPropertyId);
    Assert.AreEqual(lOptIn, string(lApi.LastPropertyChangedOldValue).Contains(cOld));
    Assert.AreEqual(lOptIn, string(lApi.LastPropertyChangedNewValue).Contains(cNew));

    lGrid.Cells[1, 1] := cNew + ' updated';
    lDone := True;
    Application.OnIdle(Application, lDone);
    if lOptIn then
    begin
      Assert.AreEqual(2, lApi.PropertyChangedCalls);
      Assert.AreEqual(cNew + ' updated', string(lApi.LastPropertyChangedNewValue));
    end else begin
      Assert.AreEqual(1, lApi.PropertyChangedCalls);
    end;
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeStringGridShapeMutationReconcilesOnce;
var
  lApi: IManagerTestUiaApi;
  lCellRect: TRect;
  lCellProvider: IRawElementProviderSimple;
  lColumnCount: Integer;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lForm: TForm;
  lGrid: TStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lNamedCount: Integer;
  lPattern: IUnknown;
  lPoint: TPoint;
  lRootProvider: IRawElementProviderSimple;
  lRowCount: Integer;
  lValue: OleVariant;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(8, 8, 220, 90);
    lGrid.ColCount := 3;
    lGrid.RowCount := 3;
    lGrid.Cells[2, 2] := 'Removed cell';
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lGridFragment := FirstChildFragment(FragmentFromSimple(lRootProvider));
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(2, 2, lCellProvider));

    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual(S_OK, lGridPattern.Get_ColumnCount(lColumnCount));
    Assert.AreEqual(2, lColumnCount);
    Assert.AreEqual(S_OK, lGridPattern.Get_RowCount(lRowCount));
    Assert.AreEqual(2, lRowCount);
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lCellProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(4, CountManagerGridChildren(lGridFragment, 'Removed cell', lNamedCount));
    Assert.AreEqual(0, lNamedCount);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(StructureChangeType_ChildrenInvalidated, lApi.LastStructureChangeType);
    Assert.IsTrue(lApi.LastStructureChangeProvider = SimpleProvider(lGridFragment));
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_REORDER, lWinEvents.LastEvent);
    Assert.AreEqual(lGrid.Handle, lWinEvents.LastHwnd);

    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);

    lGrid.ColCount := 3;
    lGrid.RowCount := 3;
    lGrid.Cells[2, 2] := 'Added cell';
    lGrid.Col := 2;
    lGrid.Row := 2;
    lForm.ActiveControl := lGrid;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(2, lApi.StructureChangedCalls);
    Assert.AreEqual(2, lWinEvents.Calls);
    Assert.AreEqual(S_OK, lGridPattern.GetItem(2, 2, lCellProvider));
    Assert.AreEqual('Added cell', ProviderStringProperty(FragmentFromSimple(lCellProvider), UIA_NamePropertyId));
    Assert.AreEqual(6, CountManagerGridChildren(lGridFragment, 'Added cell', lNamedCount));
    Assert.AreEqual(1, lNamedCount);
    lCellRect := lGrid.CellRect(2, 2);
    lPoint := lGrid.ClientToScreen(Point((lCellRect.Left + lCellRect.Right) div 2,
      (lCellRect.Top + lCellRect.Bottom) div 2));
    Winapi.Windows.SetFocus(lGrid.Handle);
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus, 'The grid HWND must own keyboard focus.');
    AssertManagerGridCurrentCell(lGridFragment, lPoint, 'Added cell');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeAdvStringGridShapeMutationReconcilesOnce;
var
  lApi: IManagerTestUiaApi;
  lCellRect: TRect;
  lCellProvider: IRawElementProviderSimple;
  lColumnCount: Integer;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lGridFragment: IRawElementProviderFragment;
  lGridPattern: IGridProvider;
  lNamedCount: Integer;
  lPattern: IUnknown;
  lPoint: TPoint;
  lRootProvider: IRawElementProviderSimple;
  lRowCount: Integer;
  lValue: OleVariant;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  CreateManagerTmsGridFixture(lForm, lGrid);
  try
    lGrid.Cells[2, 2] := 'Removed TMS cell';
    TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    lGridFragment := FirstChildFragment(FragmentFromSimple(lRootProvider));
    lPattern := ProviderPattern(lGridFragment, UIA_GridPatternId);
    Assert.IsTrue(Supports(lPattern, IGridProvider, lGridPattern));
    Assert.AreEqual(S_OK, lGridPattern.GetItem(2, 2, lCellProvider));

    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual(S_OK, lGridPattern.Get_ColumnCount(lColumnCount));
    Assert.AreEqual(2, lColumnCount);
    Assert.AreEqual(S_OK, lGridPattern.Get_RowCount(lRowCount));
    Assert.AreEqual(2, lRowCount);
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lCellProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual(4, CountManagerGridChildren(lGridFragment, 'Removed TMS cell', lNamedCount));
    Assert.AreEqual(0, lNamedCount);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(StructureChangeType_ChildrenInvalidated, lApi.LastStructureChangeType);
    Assert.IsTrue(lApi.LastStructureChangeProvider = SimpleProvider(lGridFragment));
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_REORDER, lWinEvents.LastEvent);
    Assert.AreEqual(lGrid.Handle, lWinEvents.LastHwnd);

    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);

    lGrid.ColCount := 3;
    lGrid.RowCount := 3;
    lGrid.Cells[2, 2] := 'Added TMS cell';
    lGrid.GotoCell(2, 2);
    lForm.ActiveControl := lGrid;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(2, lApi.StructureChangedCalls);
    Assert.AreEqual(2, lWinEvents.Calls);
    Assert.AreEqual(S_OK, lGridPattern.GetItem(2, 2, lCellProvider));
    Assert.AreEqual('Added TMS cell',
      ProviderStringProperty(FragmentFromSimple(lCellProvider), UIA_NamePropertyId));
    Assert.AreEqual(9, CountManagerGridChildren(lGridFragment, 'Added TMS cell', lNamedCount));
    Assert.AreEqual(1, lNamedCount);
    lCellRect := lGrid.CellRect(2, 2);
    lPoint := lGrid.ClientToScreen(Point((lCellRect.Left + lCellRect.Right) div 2,
      (lCellRect.Top + lCellRect.Bottom) div 2));
    Winapi.Windows.SetFocus(lGrid.Handle);
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus, 'The grid HWND must own keyboard focus.');
    AssertManagerGridCurrentCell(lGridFragment, lPoint, 'Added TMS cell');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeAddedControlJoinsProviderHierarchy;
var
  lAddedProvider: IRawElementProviderSimple;
  lApi: IManagerTestUiaApi;
  lDone: Boolean;
  lFirstChild: IRawElementProviderFragment;
  lForm: TForm;
  lHit: IRawElementProviderFragment;
  lLabel: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lRootProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderFragmentRoot;
  lPoint: TPoint;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));

    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Runtime status';
    lLabel.Parent := lForm;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lAddedProvider));
    Assert.AreEqual('Runtime status',
      ProviderStringProperty(FragmentFromSimple(lAddedProvider), UIA_NamePropertyId));
    lFirstChild := FirstChildFragment(FragmentFromSimple(lRootProvider));
    Assert.IsTrue(SimpleProvider(lFirstChild) = lAddedProvider);
    Assert.IsTrue(Supports(lRootProvider, IRawElementProviderFragmentRoot, lRoot));
    lPoint := ControlScreenCenter(lLabel);
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsTrue(SimpleProvider(lHit) = lAddedProvider);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(StructureChangeType_ChildrenInvalidated, lApi.LastStructureChangeType);
    Assert.IsTrue(lApi.LastStructureChangeProvider = lRootProvider);
    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_REORDER, lWinEvents.LastEvent);
    Assert.AreEqual(lForm.Handle, lWinEvents.LastHwnd);

    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);

    TAccessibilityManager.Uninstall;
    lLabel.Free;
    lDone := True;
    if Assigned(Application.OnIdle) then
    begin
      Application.OnIdle(Application, lDone);
    end;
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeHierarchyRescanDoesNotReinsertHostedGrid;
var
  lApi: IManagerTestUiaApi;
  lBeforeScans: Integer;
  lCurrentProvider: IRawElementProviderSimple;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lForm: TForm;
  lGrid: TStringGrid;
  lGridProvider: IRawElementProviderSimple;
  lLabel: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lRootProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lForm.HandleNeeded;
    lGrid.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider));

    TAccessibilityDiagnostics.EnableScannerMetrics;
    try
      lBeforeScans := TAccessibilityDiagnostics.ScannerMetrics.SortedChildrenCallCount;
      // Both notifications invalidate the scan, but the label is gone when idle reconciles.
      lLabel := TLabel.Create(lForm);
      try
        lLabel.Parent := lForm;
      finally
        lLabel.Free;
      end;
      lDone := True;
      Application.OnIdle(Application, lDone);
      Assert.IsTrue(TAccessibilityDiagnostics.ScannerMetrics.SortedChildrenCallCount > lBeforeScans,
        'The control changes must trigger a hierarchy scan.');
    finally
      TAccessibilityDiagnostics.DisableScannerMetrics;
    end;

    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lCurrentProvider));
    Assert.IsTrue(lCurrentProvider = lGridProvider, 'The grid must retain its provider.');
    Assert.AreEqual(0, lApi.StructureChangedCalls, 'The unchanged hierarchy must publish no UIA structure events.');
    Assert.AreEqual(0, lWinEvents.Calls, 'The unchanged hierarchy must publish no reorder WinEvents.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeRemovedControlLeavesProviderHierarchy;
var
  lApi: IManagerTestUiaApi;
  lCurrentProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lFirstChild: IRawElementProviderFragment;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lRemovedLabel: TLabel;
  lRemovedNode: IAccessibilityProviderNode;
  lRemovedProvider: IRawElementProviderSimple;
  lRootProvider: IRawElementProviderSimple;
  lSiblingLabel: TLabel;
  lSiblingProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
  lValue: OleVariant;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lRemovedLabel := TLabel.Create(lForm);
    lRemovedLabel.Caption := 'Temporary status';
    lRemovedLabel.Parent := lForm;
    lSiblingLabel := TLabel.Create(lForm);
    lSiblingLabel.Caption := 'Persistent status';
    lSiblingLabel.Parent := lForm;
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lRemovedLabel, lRemovedProvider));
    Assert.IsTrue(Supports(lRemovedProvider, IAccessibilityProviderNode, lRemovedNode));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lSiblingLabel, lSiblingProvider));

    lRemovedLabel.Parent := nil;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.IsFalse(lLookup.TryFindProviderForControl(lRemovedLabel, lRemovedProvider));
    Assert.IsTrue(lRemovedNode.IsDisconnected);
    Assert.AreEqual(UIA_E_ELEMENTNOTAVAILABLE,
      lRemovedNode.RawElementProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lSiblingLabel, lCurrentProvider));
    Assert.IsTrue(lCurrentProvider = lSiblingProvider);
    lFirstChild := FirstChildFragment(FragmentFromSimple(lRootProvider));
    Assert.IsTrue(SimpleProvider(lFirstChild) = lSiblingProvider);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
    lRemovedLabel.Free;
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeFreedControlReconciliationIsSafe;
var
  lApi: IManagerTestUiaApi;
  lComponentCountBeforeInstall: Integer;
  lCurrentProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lEdit: TReleasedControlStorageEdit;
  lForm: TForm;
  lFormHook: TFormWindowHookStorageAccess;
  lLookup: IAccessibilityVclProviderLookup;
  lMarker: TComponent;
  lMessage: TMessage;
  lReleasedAddress: Pointer;
  lRemovedNode: IAccessibilityProviderNode;
  lRemovedProvider: IRawElementProviderSimple;
  lRootProvider: IRawElementProviderSimple;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TReleasedControlStorageEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Temporary runtime value';
    lForm.HandleNeeded;
    lComponentCountBeforeInstall := lForm.ComponentCount;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lRemovedProvider));
    Assert.IsTrue(Supports(lRemovedProvider, IAccessibilityProviderNode, lRemovedNode));
    Assert.IsTrue(lForm.ComponentCount > lComponentCountBeforeInstall, 'installed marker component');
    lMarker := lForm.Components[lComponentCountBeforeInstall];
    lFormHook := TFormWindowHookStorageAccess(
      TInstalledFormMarkerStorageAccess(lMarker).fHook); //PALOFF STWA6 test-only private layout mirror
    Assert.AreEqual<NativeInt>(1, lFormHook.fChildHooks.Count, 'initial child hook count'); //PALOFF reviewed live hook-list mirror
    Assert.AreEqual<NativeInt>(1, lFormHook.fChildHooksByControl.Count, 'initial child hook index count'); //PALOFF reviewed live hook-index mirror

    TReleasedControlStorageEdit.RetainNextInstanceStorage;
    lReleasedAddress := Pointer(lEdit);
    FreeAndNil(lEdit);
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsTrue(lRemovedNode.IsDisconnected);
    Assert.AreEqual<NativeInt>(0, lFormHook.fChildHooks.Count, 'released child hook count');
    Assert.AreEqual<NativeInt>(0, lFormHook.fChildHooksByControl.Count, 'released child hook index count');

    TReleasedControlStorageEdit.ReuseRetainedInstanceStorage;
    lEdit := TReleasedControlStorageEdit.Create(lForm);
    Assert.IsTrue(Pointer(lEdit) = lReleasedAddress, 'replacement must reuse the released control address');
    lEdit.Parent := lForm;
    lEdit.Text := 'Replacement runtime value';
    lEdit.HandleNeeded;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lCurrentProvider));
    Assert.IsFalse(lCurrentProvider = lRemovedProvider, 'replacement provider identity');
    Assert.AreEqual<NativeInt>(1, lFormHook.fChildHooks.Count, 'replacement child hook count');
    Assert.AreEqual<NativeInt>(1, lFormHook.fChildHooksByControl.Count, 'replacement child hook index count');
    lMessage := Default(TMessage);
    lMessage.Msg := WM_SETFOCUS;
    lEdit.WindowProc(lMessage);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.IsTrue(lApi.LastEventProvider = lCurrentProvider, 'replacement window hook provider');
  finally
    TReleasedControlStorageEdit.ReleaseRetainedInstance;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeReparentedControlPreservesProviderIdentity;
var
  lApi: IManagerTestUiaApi;
  lCurrentProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lExistingLabel: TLabel;
  lExistingProvider: IRawElementProviderSimple;
  lFirstTargetChild: IRawElementProviderFragment;
  lForm: TForm;
  lGroupA: TGroupBox;
  lGroupAProvider: IRawElementProviderSimple;
  lGroupB: TGroupBox;
  lGroupBProvider: IRawElementProviderSimple;
  lLabel: TLabel;
  lLabelFragment: IRawElementProviderFragment;
  lLabelProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lOldFirstChild: IRawElementProviderFragment;
  lParentFragment: IRawElementProviderFragment;
  lSecondTargetChild: IRawElementProviderFragment;
  lRootProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lGroupA := TGroupBox.Create(lForm);
    lGroupA.Caption := 'First group';
    lGroupA.Parent := lForm;
    lGroupB := TGroupBox.Create(lForm);
    lGroupB.Caption := 'Second group';
    lGroupB.Parent := lForm;
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Movable status';
    lLabel.Parent := lGroupA;
    lExistingLabel := TLabel.Create(lForm);
    lExistingLabel.Caption := 'Existing target status';
    lExistingLabel.Parent := lGroupB;
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider), 'root lookup');
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup), 'lookup interface');
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGroupA, lGroupAProvider), 'first group provider');
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGroupB, lGroupBProvider), 'second group provider');
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lLabelProvider), 'label provider');
    Assert.IsTrue(lLookup.TryFindProviderForControl(lExistingLabel, lExistingProvider), 'existing target provider');

    lLabel.Parent := lGroupB;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lCurrentProvider), 'label remains in lookup');
    Assert.IsTrue(lCurrentProvider = lLabelProvider, 'label identity');
    Assert.IsTrue(Supports(lLabelProvider, IRawElementProviderFragment, lLabelFragment), 'label fragment');
    Assert.AreEqual(S_OK, lLabelFragment.Navigate(NavigateDirection_Parent, lParentFragment));
    Assert.IsTrue(SimpleProvider(lParentFragment) = lGroupBProvider, 'new provider parent');
    Assert.IsFalse(SimpleProvider(lParentFragment) = lGroupAProvider);
    lFirstTargetChild := FirstChildFragment(FragmentFromSimple(lGroupBProvider));
    Assert.IsTrue(SimpleProvider(lFirstTargetChild) = lLabelProvider, 'first target child follows scan order');
    lSecondTargetChild := NavigateFragment(lFirstTargetChild, NavigateDirection_NextSibling);
    Assert.IsTrue(SimpleProvider(lSecondTargetChild) = lExistingProvider, 'second target child follows scan order');
    Assert.AreEqual(S_OK, FragmentFromSimple(lGroupAProvider).Navigate(
      NavigateDirection_FirstChild, lOldFirstChild));
    Assert.IsNull(lOldFirstChild);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure CheckNativePushButtonRoute(aButton: TButton);
var
  lAccessible: IAccessible;
  lName: WideString;
  lRole: OleVariant;
  lWindow: THandle;
begin
  Assert.AreEqual<LRESULT>(0, SendMessage(aButton.Handle, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));
  Assert.AreEqual<LRESULT>(0, SendMessage(aButton.Handle, WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
  Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(aButton.Handle, OBJID_CLIENT,
    IID_IAccessible, lAccessible));
  Assert.AreEqual<HRESULT>(S_OK, WindowFromAccessibleObject(lAccessible, lWindow));
  Assert.AreEqual<THandle>(aButton.Handle, lWindow);
  Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accRole(CHILDID_SELF, lRole));
  Assert.AreEqual<Integer>(ROLE_SYSTEM_PUSHBUTTON, Integer(lRole));
  Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accName(CHILDID_SELF, lName));
  Assert.AreEqual(aButton.Caption, string(lName));
end;

procedure CheckFrameworkBounds(aControl: TControl; const aProvider: IRawElementProviderSimple);
var
  x: Integer;
  y: Integer;
  lWidth: Integer;
  lHeight: Integer;
  lBounds: UiaRect;
  lPoint: TPoint;
  lAccessible: IAccessible;
begin
  lPoint := aControl.ClientToScreen(Point(0, 0));
  Assert.AreEqual(S_OK, FragmentFromSimple(aProvider).Get_BoundingRectangle(lBounds));
  Assert.AreEqual<Double>(lPoint.X, lBounds.Left);
  Assert.AreEqual<Double>(lPoint.Y, lBounds.Top);
  Assert.AreEqual<Double>(aControl.Width, lBounds.Width);
  Assert.AreEqual<Double>(aControl.Height, lBounds.Height);
  lAccessible := TAccessibilityMsaaBridge.CreateAccessible(aProvider);
  Assert.IsNotNull(lAccessible);
  Assert.AreEqual(S_OK, lAccessible.accLocation(x, y, lWidth, lHeight, CHILDID_SELF));
  Assert.AreEqual<Integer>(lPoint.X, x);
  Assert.AreEqual<Integer>(lPoint.Y, y);
  Assert.AreEqual<Integer>(aControl.Width, lWidth);
  Assert.AreEqual<Integer>(aControl.Height, lHeight);
end;

procedure TAccessibilityManagerTests.ScrollBoxClipsFrameworkFragmentsWithoutChangingNativeRouting(
  aProbeHiddenWindow, aProbeBorder: Boolean);
var
  lButton: TButton;
  lForm: TForm;
  lHidden: TPanel;
  lHit: IRawElementProviderFragment;
  lHitProvider: IRawElementProviderSimple;
  lLabel: TLabel;
  lNextLabel: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lOriginalLabel: IRawElementProviderSimple;
  lPoint: TPoint;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderFragmentRoot;
  lRootProvider: IRawElementProviderSimple;
  lScroll: TScrollBox;
  lValue: OleVariant;

  procedure CheckClipping(aOffscreen: Boolean; const aProbe: TPoint);
  var
    lHitLabel: Boolean;
    lOffscreen: Boolean;
  begin
    lPoint := lLabel.ClientToScreen(aProbe);
    Assert.AreEqual(S_OK, lOriginalLabel.GetPropertyValue(UIA_IsOffscreenPropertyId, lValue));
    lOffscreen := Boolean(lValue);
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    lHitProvider := nil;
    Supports(lHit, IRawElementProviderSimple, lHitProvider);
    lHitLabel := lHitProvider = lOriginalLabel;
    Assert.IsTrue((aOffscreen = lOffscreen) and (aOffscreen <> lHitLabel),
      Format('Framework IsOffscreen=%s, label hit=%s, expected IsOffscreen=%s.',
        [BoolToStr(lOffscreen, True), BoolToStr(lHitLabel, True), BoolToStr(aOffscreen, True)]));
  end;

begin
  ResetManager;
  lForm := TForm.CreateNew(nil);
  try
    lForm.SetBounds(100, 100, 520, 420);
    lScroll := TScrollBox.Create(lForm);
    lScroll.Parent := lForm;
    lScroll.BorderStyle := bsSingle;
    lScroll.SetBounds(16, 180, 245, 130);
    lScroll.VertScrollBar.Range := 500;
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lScroll;
    lLabel.AutoSize := False;
    lLabel.SetBounds(12, 24, 140, 20);
    lLabel.Caption := 'Scroll status';
    lNextLabel := TLabel.Create(lForm);
    lNextLabel.Parent := lScroll;
    lNextLabel.AutoSize := False;
    lNextLabel.SetBounds(lLabel.Left + lLabel.Width, lLabel.Top, 55, lLabel.Height);
    lNextLabel.Caption := 'Next status';
    lButton := TButton.Create(lForm);
    lButton.Parent := lScroll;
    lButton.SetBounds(12, 55, 130, 28);
    lButton.Caption := 'Native action';
    lForm.Show;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(Supports(lRootProvider, IRawElementProviderFragmentRoot, lRoot));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lOriginalLabel));
    CheckNativePushButtonRoute(lButton);

    if aProbeHiddenWindow then
    begin
      lHidden := TPanel.Create(lForm);
      lHidden.Visible := False;
      lHidden.Parent := lForm;
      lHidden.SetBounds(350, 300, 100, 65);
      Assert.IsFalse(lHidden.HandleAllocated);
      CheckClipping(False, Point(2, 2));
      Assert.IsFalse(lHidden.HandleAllocated, 'A form hit test must leave a hidden sibling without an HWND.');
      Exit;
    end;
    CheckClipping(False, Point(2, 2));

    if aProbeBorder then
    begin
      // One pixel inside the first label abuts the second label in a bordered client.
      lPoint := lScroll.ClientToScreen(Point(0, 0));
      Assert.IsTrue(lPoint.X > lScroll.Parent.ClientToScreen(Point(lScroll.Left, lScroll.Top)).X);
      CheckClipping(False, Point(Pred(lLabel.Width), 2));
      Exit;
    end;
    CheckFrameworkBounds(lLabel, lOriginalLabel);

    lScroll.VertScrollBar.Position := 34;
    Assert.IsTrue((lLabel.Top < 0) and (lLabel.Top + lLabel.Height > 0));
    CheckClipping(False, Point(2, Pred(lLabel.Height)));
    CheckFrameworkBounds(lLabel, lOriginalLabel);

    lScroll.VertScrollBar.Position := 96;
    Assert.AreEqual(96, lScroll.VertScrollBar.Position);
    Assert.IsTrue(lLabel.Top + lLabel.Height <= 0, 'The complete label must move outside the viewport.');
    lPoint := lLabel.ClientToScreen(Point(2, 2));
    Assert.IsTrue(lForm.ClientRect.Contains(lForm.ScreenToClient(lPoint)),
      'The clipped label point remains inside the form, where fallback hit testing could rediscover it.');
    CheckClipping(True, Point(2, 2));
    CheckFrameworkBounds(lLabel, lOriginalLabel);

    lScroll.VertScrollBar.Position := 0;
    CheckClipping(False, Point(2, 2));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lProvider));
    Assert.IsTrue(lProvider = lOriginalLabel, 'Scrolling preserves the semantic fragment identity.');
    CheckNativePushButtonRoute(lButton);
  finally
    ResetManager;
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.DockedSubtreePreservesIdentityAndRoutesItsNativeWindow;
var
  lButton: TButton;
  lDockSite: TPanel;
  lFloat: TCustomForm;
  lForm: TForm;
  lLabel: TLabel;
  lPanel: TPanel;
  lOriginalLabel: IRawElementProviderSimple;
  lOriginalPanel: IRawElementProviderSimple;
  lRootProvider: IRawElementProviderSimple;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lFloatWindow: HWND;
  lOldValue: OleVariant;

  procedure CheckFrameworkGeometry(aForm: TCustomForm; aControl: TControl;
    const aProvider: IRawElementProviderSimple; const aProbe: TPoint);
  var
    lHit: IRawElementProviderFragment;
    lPoint: TPoint;
    lRoot: IRawElementProviderFragmentRoot;
    lValue: OleVariant;
  begin
    CheckFrameworkBounds(aControl, aProvider);
    Assert.AreEqual(S_OK, aProvider.GetPropertyValue(UIA_IsOffscreenPropertyId, lValue));
    Assert.IsFalse(Boolean(lValue), aControl.ClassName + ' is visible in ' + aForm.ClassName);
    Assert.IsTrue(Supports(lRootProvider, IRawElementProviderFragmentRoot, lRoot));
    lPoint := aControl.ClientToScreen(aProbe);
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsTrue(SimpleProvider(lHit) = aProvider, aControl.ClassName + ' must hit under its current root.');
  end;

  procedure CheckTree(aForm: TCustomForm; aExpectedParent: TWinControl; aKeepProvider: Boolean);
  var
    lLabelProvider: IRawElementProviderSimple;
    lLookup: IAccessibilityVclProviderLookup;
    lPanelProvider: IRawElementProviderSimple;
    lParent: IRawElementProviderFragment;
    lParentProvider: IRawElementProviderSimple;
  begin
    Assert.IsTrue(lPanel.Parent = aExpectedParent, 'VCL must finish docking before provider reconciliation.');
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(aForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lPanel, lPanelProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lLabelProvider));
    Assert.AreEqual(S_OK, FragmentFromSimple(lLabelProvider).Navigate(NavigateDirection_Parent, lParent));
    Assert.IsTrue(SimpleProvider(lParent) = lPanelProvider, 'The label stays under the moved panel in the provider tree.');
    if aExpectedParent = aForm then
    begin
      lParentProvider := lRootProvider;
    end else begin
      Assert.IsTrue(lLookup.TryFindProviderForControl(aExpectedParent, lParentProvider));
    end;
    Assert.AreEqual(S_OK, FragmentFromSimple(lPanelProvider).Navigate(NavigateDirection_Parent, lParent));
    Assert.IsTrue(SimpleProvider(lParent) = lParentProvider, 'The panel follows its new provider parent.');
    if lOriginalLabel = nil then
    begin
      lOriginalLabel := lLabelProvider;
      lOriginalPanel := lPanelProvider;
    end else if aKeepProvider then
    begin
      Assert.IsTrue(lLabelProvider = lOriginalLabel, 'Docking under the installed root retains the label provider.');
      Assert.IsTrue(lPanelProvider = lOriginalPanel, 'Docking under the installed root retains the panel provider.');
    end;
    CheckFrameworkGeometry(aForm, lPanel, lPanelProvider, Point(lPanel.Width - 8, lPanel.Height - 8));
    CheckFrameworkGeometry(aForm, lLabel, lLabelProvider, Point(2, 2));
    CheckNativePushButtonRoute(lButton);
    Assert.AreEqual<HWND>(aForm.Handle, GetAncestor(lButton.Handle, GA_ROOT),
      'Native routing must use the window under the current form root.');
  end;

begin
  ResetManager;
  lFloat := nil;
  lFloatWindow := 0;
  lForm := TForm.CreateNew(nil);
  try
    lForm.SetBounds(100, 100, 500, 420);
    lDockSite := TPanel.Create(lForm);
    lDockSite.Parent := lForm;
    lDockSite.Caption := 'Dock site';
    lDockSite.DockSite := True;
    lDockSite.SetBounds(220, 24, 220, 210);
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := 'Docked tools';
    lPanel.DragKind := dkDock;
    lPanel.SetBounds(12, 24, 180, 140);
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.SetBounds(12, 24, 120, 20);
    lLabel.Caption := 'Dock status';
    lButton := TButton.Create(lForm);
    lButton.Parent := lPanel;
    lButton.SetBounds(12, 60, 130, 28);
    lButton.Caption := 'Native action';
    lForm.Show;
    TAccessibilityManager.Install(lForm);
    CheckTree(lForm, lForm, False);

    Assert.IsTrue(lPanel.ManualDock(lDockSite, nil, alClient));
    Assert.IsTrue(lPanel.HostDockSite = lDockSite);
    lDone := True;
    Application.OnIdle(Application, lDone);
    CheckTree(lForm, lDockSite, True);

    Assert.IsTrue(lPanel.ManualFloat(Rect(620, 120, 850, 305)));
    Assert.IsTrue(lPanel.Floating);
    Assert.IsTrue(lPanel.HostDockSite is TCustomForm);
    lFloat := TCustomForm(lPanel.HostDockSite);
    lFloatWindow := lFloat.Handle;
    Assert.AreNotEqual<HWND>(lForm.Handle, lFloatWindow);
    TAccessibilityManager.Install(lFloat);
    lDone := True;
    Application.OnIdle(Application, lDone);
    CheckTree(lFloat, lFloat, False);
    Assert.AreEqual<HRESULT>(UIA_E_ELEMENTNOTAVAILABLE,
      lOriginalLabel.GetPropertyValue(UIA_NamePropertyId, lOldValue),
      'The original fragment must retire when it leaves its root.');
  finally
    ResetManager;
    lForm.Free;
    if (lFloat <> nil) and IsWindow(lFloatWindow) then
    begin
      lFloat.Free;
    end;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeReparentedControlSurvivesOldParentRemoval;
var
  lApi: IManagerTestUiaApi;
  lCurrentProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lForm: TForm;
  lGroupA: TGroupBox;
  lGroupB: TGroupBox;
  lGroupBProvider: IRawElementProviderSimple;
  lLabel: TLabel;
  lLabelFragment: IRawElementProviderFragment;
  lLabelProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lParentFragment: IRawElementProviderFragment;
  lRootProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lGroupA := TGroupBox.Create(lForm);
    lGroupA.Caption := 'Temporary group';
    lGroupA.Parent := lForm;
    lGroupB := TGroupBox.Create(lForm);
    lGroupB.Caption := 'Persistent group';
    lGroupB.Parent := lForm;
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Surviving status';
    lLabel.Parent := lGroupA;
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGroupB, lGroupBProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lLabelProvider));

    lLabel.Parent := lGroupB;
    lGroupA.Free;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lCurrentProvider));
    Assert.IsTrue(lCurrentProvider = lLabelProvider, 'reparented provider identity');
    Assert.IsTrue(Supports(lLabelProvider, IRawElementProviderFragment, lLabelFragment));
    Assert.AreEqual(S_OK, lLabelFragment.Navigate(NavigateDirection_Parent, lParentFragment));
    Assert.IsTrue(SimpleProvider(lParentFragment) = lGroupBProvider);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
    Assert.AreEqual(1, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeNestedReparentSurvivesOldAncestorRemoval;
var
  lApi: IManagerTestUiaApi;
  lCurrentProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lForm: TForm;
  lGroupA: TGroupBox;
  lGroupB: TGroupBox;
  lLabel: TLabel;
  lLabelProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lPanel: TPanel;
  lRootProvider: IRawElementProviderSimple;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGroupA := TGroupBox.Create(lForm);
    lGroupA.Caption := 'Temporary ancestor';
    lGroupA.Parent := lForm;
    lGroupB := TGroupBox.Create(lForm);
    lGroupB.Caption := 'Persistent group';
    lGroupB.Parent := lForm;
    lPanel := TPanel.Create(lForm);
    lPanel.Caption := 'Nested panel';
    lPanel.Parent := lGroupA;
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Nested survivor';
    lLabel.Parent := lPanel;
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lLabelProvider));

    lLabel.Parent := lGroupB;
    lGroupA.Free;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lCurrentProvider));
    Assert.IsTrue(lCurrentProvider = lLabelProvider, 'nested reparented provider identity');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeStatusBarChildSurvivesOldParentRemoval;
var
  lApi: IManagerTestUiaApi;
  lCurrentProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lForm: TForm;
  lGroup: TGroupBox;
  lGroupProvider: IRawElementProviderSimple;
  lLabel: TLabel;
  lLabelFragment: IRawElementProviderFragment;
  lLabelProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lParentFragment: IRawElementProviderFragment;
  lRootProvider: IRawElementProviderSimple;
  lStatusBar: TStatusBar;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGroup := TGroupBox.Create(lForm);
    lGroup.Caption := 'Persistent group';
    lGroup.Parent := lForm;
    lStatusBar := TStatusBar.Create(lForm);
    lStatusBar.SimplePanel := True;
    lStatusBar.SimpleText := 'Temporary status';
    lStatusBar.Parent := lForm;
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Moved status child';
    lLabel.Parent := lStatusBar;
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGroup, lGroupProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lLabelProvider));

    lLabel.Parent := lGroup;
    lStatusBar.Free;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lCurrentProvider));
    Assert.IsTrue(lCurrentProvider = lLabelProvider, 'reparented status child provider identity');
    Assert.IsTrue(Supports(lLabelProvider, IRawElementProviderFragment, lLabelFragment));
    Assert.AreEqual(S_OK, lLabelFragment.Navigate(NavigateDirection_Parent, lParentFragment));
    Assert.IsTrue(SimpleProvider(lParentFragment) = lGroupProvider);
    Assert.AreEqual(1, lApi.StructureChangedCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeNestedRemovalAndUninstallAreSafe;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean;
  lForm: TForm;
  lLabel: TLabel;
  lLabelNode: IAccessibilityProviderNode;
  lLabelProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lPanel: TPanel;
  lRootProvider: IRawElementProviderSimple;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));

    lPanel := TPanel.Create(lForm);
    lPanel.Caption := 'Runtime panel';
    lPanel.Parent := lForm;
    lLabel := TLabel.Create(lPanel);
    lLabel.Caption := 'Nested runtime status';
    lLabel.Parent := lPanel;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lLabelProvider));
    Assert.IsTrue(Supports(lLabelProvider, IAccessibilityProviderNode, lLabelNode));
    Assert.AreEqual(1, lApi.StructureChangedCalls);

    lPanel.Free;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsTrue(lLabelNode.IsDisconnected);
    Assert.AreEqual(2, lApi.StructureChangedCalls);
    Assert.AreEqual(2, lWinEvents.Calls);

    TAccessibilityManager.Uninstall;
    lDone := True;
    if Assigned(Application.OnIdle) then
    begin
      Application.OnIdle(Application, lDone);
    end;
    Assert.AreEqual(2, lApi.StructureChangedCalls);
    Assert.AreEqual(2, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeWindowedControlReaddRebindsProviderHook;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean;
  lEdit: TEdit;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lMessage: TMessage;
  lNewProvider: IRawElementProviderSimple;
  lOldNode: IAccessibilityProviderNode;
  lOldProvider: IRawElementProviderSimple;
  lRootProvider: IRawElementProviderSimple;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Runtime ready';
    lEdit.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lOldProvider));
    Assert.IsTrue(Supports(lOldProvider, IAccessibilityProviderNode, lOldNode));

    lEdit.Parent := nil;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsTrue(lOldNode.IsDisconnected, 'old provider disconnected after unparent');
    Assert.IsFalse(lLookup.TryFindProviderForControl(lEdit, lNewProvider), 'unparented lookup removed');

    lEdit.Parent := lForm;
    lEdit.HandleNeeded;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(2, lApi.StructureChangedCalls, 're-add reconciliation event');
    Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lNewProvider), 're-added lookup');
    Assert.IsFalse(lNewProvider = lOldProvider, 'replacement provider identity');

    lMessage := Default(TMessage);
    lMessage.Msg := WM_SETFOCUS;
    lEdit.WindowProc(lMessage);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.IsTrue(lApi.LastEventProvider = lNewProvider, 'window hook must publish from the replacement provider');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeDisconnectedMappedProviderLeavesNoStaleSibling;
var
  lApi: IManagerTestUiaApi;
  lButton: TButton;
  lCurrentProvider: IRawElementProviderSimple;
  lDone: Boolean;
  lFirstChild: IRawElementProviderFragment;
  lForm: TForm;
  lLabel: TLabel;
  lLabelProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lOldNode: IAccessibilityProviderNode;
  lOldProvider: IRawElementProviderSimple;
  lRootProvider: IRawElementProviderSimple;
  lSecondChild: IRawElementProviderFragment;
  lThirdChild: IRawElementProviderFragment;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lButton := TButton.Create(lForm);
    lButton.Caption := 'Persistent action';
    lButton.Parent := lForm;
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lButton, lOldProvider));
    Assert.IsTrue(Supports(lOldProvider, IAccessibilityProviderNode, lOldNode));

    lOldNode.Disconnect;
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Added sibling';
    lLabel.Parent := lForm;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual(1, lApi.StructureChangedCalls, 'hierarchy reconciliation event');
    lFirstChild := FirstChildFragment(FragmentFromSimple(lRootProvider));
    Assert.IsNotNull(lFirstChild, 'reconciled root first child');
    Assert.IsFalse(SimpleProvider(lFirstChild) = lOldProvider, 'disconnected provider detached from root');
    Assert.AreEqual('Persistent action', ProviderStringProperty(lFirstChild, UIA_NamePropertyId),
      'replacement button is present in the reconciled root');
    Assert.IsTrue(lLookup.TryFindProviderForControl(lButton, lCurrentProvider), 'replacement button lookup');
    Assert.IsFalse(lCurrentProvider = lOldProvider, 'replacement button identity');
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabel, lLabelProvider), 'added label lookup');
    Assert.IsTrue(SimpleProvider(lFirstChild) = lCurrentProvider, 'replacement button is first child');
    lSecondChild := NavigateFragment(lFirstChild, NavigateDirection_NextSibling);
    Assert.IsTrue(SimpleProvider(lSecondChild) = lLabelProvider, 'stale disconnected sibling omitted');
    lThirdChild := NavigateFragment(lSecondChild, NavigateDirection_NextSibling);
    Assert.IsNull(lThirdChild, 'only replacement button and added label remain');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeExplicitLabeledByReassignmentPublishesRelationshipOnce;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lEdit: TEdit;
  lEditProvider: IRawElementProviderSimple;
  lFirstLabel: TLabel;
  lFirstLabelProvider: IRawElementProviderSimple;
  lForm: TForm;
  lLabeledBy: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lRootProvider: IRawElementProviderSimple;
  lSecondLabel: TLabel;
  lSecondLabelProvider: IRawElementProviderSimple;
  lUnknown: IUnknown;
  lValue: OleVariant;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lFirstLabel := TLabel.Create(lForm);
    lFirstLabel.Caption := 'Field';
    lFirstLabel.Parent := lForm;
    lFirstLabel.SetBounds(16, 20, 80, 17);
    lSecondLabel := TLabel.Create(lForm);
    lSecondLabel.Caption := 'Field';
    lSecondLabel.Parent := lForm;
    lSecondLabel.SetBounds(16, 52, 80, 17);
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.SetBounds(112, 16, 160, 23);
    lFirstLabel.FocusControl := lEdit;
    lForm.HandleNeeded;
    lEdit.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lEditProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lFirstLabel, lFirstLabelProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lSecondLabel, lSecondLabelProvider));
    Assert.AreEqual(S_OK, lEditProvider.GetPropertyValue(UIA_LabeledByPropertyId, lValue));
    lUnknown := IUnknown(lValue);
    Assert.IsTrue(Supports(lUnknown, IRawElementProviderSimple, lLabeledBy));
    Assert.IsTrue(lLabeledBy = lFirstLabelProvider, 'initial explicit relationship');

    lFirstLabel.FocusControl := nil;
    lSecondLabel.FocusControl := lEdit;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.AreEqual(S_OK, lEditProvider.GetPropertyValue(UIA_LabeledByPropertyId, lValue));
    lUnknown := IUnknown(lValue);
    Assert.IsTrue(Supports(lUnknown, IRawElementProviderSimple, lLabeledBy));
    Assert.IsTrue(lLabeledBy = lSecondLabelProvider, 'runtime explicit relationship');
    Assert.AreEqual(1, lApi.PropertyChangedCalls);
    Assert.AreEqual(UIA_LabeledByPropertyId, lApi.LastPropertyChangedPropertyId);
    lUnknown := IUnknown(lApi.LastPropertyChangedOldValue);
    Assert.IsTrue(lUnknown = (lFirstLabelProvider as IUnknown), 'old relationship provider');
    lUnknown := IUnknown(lApi.LastPropertyChangedNewValue);
    Assert.IsTrue(lUnknown = (lSecondLabelProvider as IUnknown), 'new relationship provider');

    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(1, lApi.PropertyChangedCalls, 'unchanged relationship must not publish twice');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeLabeledByTracksGeometryAmbiguityAndRemoval;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lEdit: TEdit;
  lEditProvider: IRawElementProviderSimple;
  lFirstLabel: TStaticText;
  lFirstLabelProvider: IRawElementProviderSimple;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lRootProvider: IRawElementProviderSimple;
  lSecondLabel: TStaticText;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lFirstLabel := TStaticText.Create(lForm);
    lFirstLabel.Caption := 'Field';
    lFirstLabel.Parent := lForm;
    lFirstLabel.SetBounds(400, 20, 80, 17);
    lSecondLabel := TStaticText.Create(lForm);
    lSecondLabel.Caption := 'Field';
    lSecondLabel.Parent := lForm;
    lSecondLabel.SetBounds(400, 52, 80, 17);
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.SetBounds(112, 16, 160, 23);
    lEdit.Text := 'Fallback value';
    lForm.HandleNeeded;
    lFirstLabel.HandleNeeded;
    lSecondLabel.HandleNeeded;
    lEdit.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lEditProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lFirstLabel, lFirstLabelProvider));
    Assert.IsNull(ElementProviderProperty(lEditProvider, UIA_LabeledByPropertyId));

    lFirstLabel.SetBounds(16, 20, 80, 17);
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsTrue(ElementProviderProperty(lEditProvider, UIA_LabeledByPropertyId) = lFirstLabelProvider,
      'moving one label into range establishes the inferred relationship');
    Assert.AreEqual(1, lApi.LabeledByPropertyChangedCalls);
    Assert.IsTrue(VarIsEmpty(lApi.LastLabeledByOldValue));

    lSecondLabel.SetBounds(lFirstLabel.Left, lFirstLabel.Top, lFirstLabel.Width, lFirstLabel.Height);
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsNull(ElementProviderProperty(lEditProvider, UIA_LabeledByPropertyId),
      'equal geometric candidates are ambiguous');
    Assert.AreEqual(2, lApi.LabeledByPropertyChangedCalls);
    Assert.IsTrue(VarIsEmpty(lApi.LastLabeledByNewValue));

    lSecondLabel.SetBounds(400, 52, 80, 17);
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsTrue(ElementProviderProperty(lEditProvider, UIA_LabeledByPropertyId) = lFirstLabelProvider,
      'removing the ambiguity restores the inferred relationship');
    Assert.AreEqual(3, lApi.LabeledByPropertyChangedCalls);

    lFirstLabel.Free;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsNull(ElementProviderProperty(lEditProvider, UIA_LabeledByPropertyId),
      'removing the label clears the relationship');
    Assert.AreEqual('Fallback value', ProviderStringProperty(FragmentFromSimple(lEditProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(4, lApi.LabeledByPropertyChangedCalls);
    Assert.IsTrue(VarIsEmpty(lApi.LastLabeledByNewValue));

    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual(4, lApi.LabeledByPropertyChangedCalls,
      'unchanged absent relationship must not publish twice');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RuntimeLabeledEditAdditionAndReparentingStayCurrent;
var
  lApi: IManagerTestUiaApi;
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
  lEditProvider: IRawElementProviderSimple;
  lForm: TForm;
  lLabelProvider: IRawElementProviderSimple;
  lLabeledEdit: TLabeledEdit;
  lLookup: IAccessibilityVclProviderLookup;
  lPanelA: TPanel;
  lPanelB: TPanel;
  lRootProvider: IRawElementProviderSimple;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lPanelA := TPanel.Create(lForm);
    lPanelA.Caption := 'First group';
    lPanelA.Parent := lForm;
    lPanelA.SetBounds(8, 8, 280, 80);
    lPanelB := TPanel.Create(lForm);
    lPanelB.Caption := 'Second group';
    lPanelB.Parent := lForm;
    lPanelB.SetBounds(8, 96, 280, 80);
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));

    lLabeledEdit := TLabeledEdit.Create(lForm);
    lLabeledEdit.Parent := lPanelA;
    lLabeledEdit.SetBounds(112, 24, 152, 23);
    lLabeledEdit.EditLabel.Caption := 'Reference';
    lLabeledEdit.Text := 'REF-1042';
    lLabeledEdit.HandleNeeded;
    lDone := True;
    Application.OnIdle(Application, lDone);

    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabeledEdit, lEditProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabeledEdit.EditLabel, lLabelProvider));
    Assert.IsTrue(ElementProviderProperty(lEditProvider, UIA_LabeledByPropertyId) = lLabelProvider,
      'runtime TLabeledEdit relationship');
    Assert.AreEqual(1, lApi.LabeledByPropertyChangedCalls);

    lLabeledEdit.Parent := lPanelB;
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.IsTrue(lLookup.TryFindProviderForControl(lLabeledEdit, lEditProvider));
    Assert.IsTrue(ElementProviderProperty(lEditProvider, UIA_LabeledByPropertyId) = lLabelProvider,
      'reparented TLabeledEdit relationship');
    Assert.AreEqual(1, lApi.LabeledByPropertyChangedCalls,
      'provider-preserving reparent must not republish an unchanged relationship');

    lLabeledEdit.EditLabel.Caption := 'Current reference';
    lDone := True;
    Application.OnIdle(Application, lDone);
    Assert.AreEqual('Current reference', ProviderStringProperty(FragmentFromSimple(
      ElementProviderProperty(lEditProvider, UIA_LabeledByPropertyId)), UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.LabeledByPropertyChangedCalls,
      'label text changes do not change provider identity');

    TAccessibilityManager.Uninstall;
    lLabeledEdit.EditLabel.Caption := 'After uninstall';
    lDone := True;
    if Assigned(Application.OnIdle) then
    begin
      Application.OnIdle(Application, lDone);
    end;
    Assert.AreEqual(1, lApi.LabeledByPropertyChangedCalls,
      'uninstalled providers must not publish relationship changes');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallWithCustomRegistryUsesTmsProviderThroughWmGetObject;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TAdvStringGrid;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  CreateManagerTmsGridFixture(lForm, lGrid);
  try
    Assert.IsNotNull(lGrid);

    TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);

    AssertManagerGridCellName(lApi, lForm, 'Alice');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallWithSameAdapterRegistrarsIsIdempotent;
var
  lForm: TForm;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
  lForm := TForm.Create(nil);
  try
    TAccessibilityManager.Install(lForm, [
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters,
      RegisterAdditionalPanelAdapter
    ]);
    TAccessibilityManager.Install(lForm, [
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters,
      RegisterAdditionalPanelAdapter
    ]);
    Assert.AreEqual(1, lRecorder.CountFor(lForm));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormRegistrySwitchRequiresUninstall;
var
  lFirstRegistry: IAccessibilityAdapterRegistry;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lRaised: Boolean;
  lSecondRegistry: IAccessibilityAdapterRegistry;
begin
  ResetManager;
  lFirstRegistry := TmsRegistry;
  lSecondRegistry := TmsRegistry;
  CreateManagerTmsGridFixture(lForm, lGrid);
  try
    Assert.IsNotNull(lGrid);
    TAccessibilityManager.Install(lForm, lFirstRegistry);
    TAccessibilityManager.Install(lForm, lFirstRegistry);

    lRaised := False;
    try
      TAccessibilityManager.Install(lForm, lSecondRegistry);
    except
      on EInvalidOperation do
      begin
        lRaised := True;
      end;
    end;

    Assert.IsTrue(lRaised, 'Changing a form registry while installed must require Uninstall first.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormCustomRegistryRejectsActiveDefaultApplicationInstall;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lOriginalActiveFormChange: TNotifyEvent;
  lRaised: Boolean;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  try
    TAccessibilityManager.Install(Application);
    CreateManagerTmsGridFixture(lForm, lGrid);
    try
      Assert.IsNotNull(lGrid);

      lRaised := False;
      try
        TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
      except
        on EInvalidOperation do
        begin
          lRaised := True;
        end;
      end;

      Assert.IsTrue(lRaised, 'Scoped custom registry must not mix with active app-wide default registry.');

      lForm.Show;
      Application.ProcessMessages;
      Screen.OnActiveFormChange(Screen);
      AssertManagerGridCellName(lApi, lForm, '<b>Alice</b>');
    finally
      HideTestForm(lForm);
      lForm.Free;
    end;
  finally
    ResetManager;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallHandlesUiaGetObjectThroughDefaultProvider;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lMessage: TMessage;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := '&Customer';
    lLabel.Parent := lForm;

    TAccessibilityManager.Install(lForm);
    lForm.HandleNeeded;

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 7;
    lMessage.LParam := UiaRootObjectId;
    lForm.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.AreEqual(1, lApi.ReturnCalls);
    Assert.AreEqual(lForm.Handle, lApi.LastHwnd);
    Assert.AreEqual(LPARAM(UiaRootObjectId), lApi.LastLParam);

    TAccessibilityManager.Uninstall;

    Assert.IsTrue(lApi.DisconnectCalls > 0);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallHandlesChildUiaGetObjectThroughFrameworkProvider;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lMessage: TMessage;
  lStatusBar: TStatusBar;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lStatusBar := TStatusBar.Create(lForm);
    lStatusBar.Parent := lForm;
    lStatusBar.SimplePanel := True;
    lStatusBar.SimpleText := 'Ready';
    lStatusBar.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 11;
    lMessage.LParam := UiaRootObjectId;
    lStatusBar.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.AreEqual(lStatusBar.Handle, lApi.LastHwnd);
    Assert.IsNotNull(lApi.ReturnedProvider);
    Assert.AreEqual(UIA_StatusBarControlTypeId, ProviderIntProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_ControlTypePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallWalksFrameworkProviderChildrenWithoutProviderNavigation;
var
  i: Integer;
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lPanel: TPanel;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 360);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := 'Settings';
    lPanel.SetBounds(16, 16, 260, 300);
    lPanel.HandleNeeded;

    for i := 0 to 11 do
    begin
      lEdit := TEdit.Create(lForm);
      lEdit.Parent := lPanel;
      lEdit.Text := 'Value';
      lEdit.SetBounds(12, 16 + i * 23, 180, 21);
      lEdit.HandleNeeded;
    end;

    TAccessibilityManager.Install(lForm);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    Assert.AreEqual(0, lMetrics.ProviderNavigateCount,
      'Form install should walk framework-owned provider children through direct in-process child access.');
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallChildHookLookupScalesWithHookCount;
const
  cControlCount = 120;
var
  i: Integer;
  lButton: TButton;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    for i := 0 to Pred(cControlCount) do
    begin
      lButton := TButton.Create(lForm);
      lButton.Parent := lForm;
      lButton.Name := 'Button' + IntToStr(i);
      lButton.Caption := 'Button ' + IntToStr(i);
    end;

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    TAccessibilityManager.Install(lForm);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    Assert.IsTrue(lMetrics.ManagerHookLookupCount >= cControlCount,
      'The fixture must exercise child hook lookup during install.');
    Assert.IsTrue(lMetrics.ManagerHookLookupProbeCount <= lMetrics.ManagerHookLookupCount + cControlCount,
      Format('Child hook lookup should stay linear on large forms; %d lookups used %d probes.',
      [lMetrics.ManagerHookLookupCount, lMetrics.ManagerHookLookupProbeCount]));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.UninstallRetainsLaterHookedControlsWithoutLinearRetainedListScans;
const
  cControlCount = 80;
var
  i: Integer;
  lButton: TButton;
  lControl: TWinControl;
  lControls: TList<TWinControl>;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lOriginalControlWindowProcs: TArray<TWndMethod>;
  lOriginalFormWindowProc: TWndMethod;
  lProbe: TWindowProcProbe;
  lWindowProcsReplaced: Boolean;
begin
  ResetManager;
  lControls := TList<TWinControl>.Create;
  lForm := TForm.Create(nil);
  lProbe := TWindowProcProbe.Create;
  lOriginalControlWindowProcs := nil;
  lOriginalFormWindowProc := nil;
  lWindowProcsReplaced := False;
  try
    for i := 0 to Pred(cControlCount) do
    begin
      lButton := TButton.Create(lForm);
      lButton.Parent := lForm;
      lButton.Name := 'Button' + IntToStr(i);
      lButton.Caption := 'Button ' + IntToStr(i);
      lButton.HandleNeeded;
      lControls.Add(lButton);
    end;

    lOriginalFormWindowProc := lForm.WindowProc;
    SetLength(lOriginalControlWindowProcs, lControls.Count);
    for i := 0 to Pred(lControls.Count) do
    begin
      lOriginalControlWindowProcs[i] := lControls[i].WindowProc;
    end;

    TAccessibilityManager.Install(lForm);
    lForm.WindowProc := lProbe.WindowProc;
    for lControl in lControls do
    begin
      lControl.WindowProc := lProbe.WindowProc;
    end;
    lWindowProcsReplaced := True;

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    TAccessibilityManager.Uninstall;
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    lForm.WindowProc := lOriginalFormWindowProc;
    for i := 0 to Pred(lControls.Count) do
    begin
      lControls[i].WindowProc := lOriginalControlWindowProcs[i];
    end;
    lWindowProcsReplaced := False;

    Assert.IsTrue(lMetrics.ManagerRetainedHookPassivateCount >= cControlCount,
      'The fixture must passivate later-hooked child controls.');
    Assert.AreEqual(0, lMetrics.ManagerRetainedHookLinearScanCount,
      'Retaining passivated hooks should be idempotent without scanning the retained hook list per control.');
  finally
    if lWindowProcsReplaced then
    begin
      lForm.WindowProc := lOriginalFormWindowProc;
      for i := 0 to Pred(lControls.Count) do
      begin
        lControls[i].WindowProc := lOriginalControlWindowProcs[i];
      end;
    end;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lProbe.Free;
    lForm.Free;
    lControls.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallSkipsChildUiaGetObjectForUnpublishedLayoutProvider;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lMessage: TMessage;
  lPanel: TPanel;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := 'Layout panel';
    lPanel.HandleNeeded;

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.Caption := 'Nested label';

    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 13;
    lMessage.LParam := UiaRootObjectId;
    lPanel.WindowProc(lMessage);

    Assert.AreEqual(0, Integer(lMessage.Result));
    Assert.AreEqual(0, lApi.ReturnCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallHandlesChildContainerHitTestingForNonWindowedLabel;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lHit: IRawElementProviderFragment;
  lLabel: TLabel;
  lMessage: TMessage;
  lPanel: TPanel;
  lPoint: TPoint;
  lRoot: IRawElementProviderFragmentRoot;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 320, 200);

    lPanel := TPanel.Create(lForm);
    lPanel.Caption := '';
    lPanel.Parent := lForm;
    lPanel.SetBounds(16, 16, 220, 80);

    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Command title';
    lLabel.Parent := lPanel;
    lLabel.SetBounds(12, 12, 120, 24);

    lPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 13;
    lMessage.LParam := UiaRootObjectId;
    lForm.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.AreEqual(lForm.Handle, lApi.LastHwnd);
    Assert.IsTrue(Supports(lApi.ReturnedProvider, IRawElementProviderFragmentRoot, lRoot));
    lPoint := ControlScreenCenter(lLabel);
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('Command title', ProviderStringProperty(lHit, UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallLeavesCheckBoxAndRadioButtonNativeGetObject;
const
  cObjIdClient = LPARAM(OBJID_CLIENT);
var
  lApi: IManagerTestUiaApi;
  lCheckBox: TNativeAccessibleProbeCheckBox;
  lForm: TForm;
  lMessage: TMessage;
  lRadioButton: TNativeAccessibleProbeRadioButton;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 160);

    lCheckBox := TNativeAccessibleProbeCheckBox.Create(lForm);
    lCheckBox.Parent := lForm;
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Checked := True;
    lCheckBox.SetBounds(24, 24, 220, 24);
    lCheckBox.HandleNeeded;

    lRadioButton := TNativeAccessibleProbeRadioButton.Create(lForm);
    lRadioButton.Parent := lForm;
    lRadioButton.Caption := 'Compact';
    lRadioButton.Checked := True;
    lRadioButton.SetBounds(24, 64, 140, 24);
    lRadioButton.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 17;
    lMessage.LParam := UiaRootObjectId;
    lCheckBox.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(24680, lMessage.Result);
    Assert.AreEqual(1, lCheckBox.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 17;
    lMessage.LParam := cObjIdClient;
    lCheckBox.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(24680, lMessage.Result);
    Assert.AreEqual(2, lCheckBox.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 17;
    lMessage.LParam := UiaRootObjectId;
    lRadioButton.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(97531, lMessage.Result);
    Assert.AreEqual(1, lRadioButton.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 17;
    lMessage.LParam := cObjIdClient;
    lRadioButton.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(97531, lMessage.Result);
    Assert.AreEqual(2, lRadioButton.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallLeavesListBoxNativeGetObjectForNativeHwndSpeech;
const
  cObjIdClient = LPARAM(OBJID_CLIENT);
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lListBox: TNativeAccessibleProbeListBox;
  lMessage: TMessage;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 320, 200);

    lListBox := TNativeAccessibleProbeListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.Name := 'Events';
    lListBox.Items.Add('Queued order');
    lListBox.Items.Add('Completed action');
    lListBox.SetBounds(24, 24, 220, 80);
    lListBox.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 19;
    lMessage.LParam := UiaRootObjectId;
    lListBox.WindowProc(lMessage);

    Assert.AreEqual(86420, Integer(lMessage.Result));
    Assert.AreEqual(1, lListBox.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 19;
    lMessage.LParam := cObjIdClient;
    lListBox.WindowProc(lMessage);

    Assert.AreEqual(86420, Integer(lMessage.Result));
    Assert.AreEqual(2, lListBox.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallLeavesUnsupportedFocusableControlNativeGetObject;
const
  cObjIdClient = LPARAM(OBJID_CLIENT);
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lMessage: TMessage;
  lNativeControl: TNativeAccessibleProbeControl;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 320, 200);

    lNativeControl := TNativeAccessibleProbeControl.Create(lForm);
    lNativeControl.Name := 'NativeTree';
    lNativeControl.Parent := lForm;
    lNativeControl.TabStop := True;
    lNativeControl.SetBounds(16, 16, 220, 80);
    lNativeControl.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 19;
    lMessage.LParam := UiaRootObjectId;
    lNativeControl.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(13579, lMessage.Result);
    Assert.AreEqual(1, lNativeControl.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 19;
    lMessage.LParam := cObjIdClient;
    lNativeControl.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(13579, lMessage.Result);
    Assert.AreEqual(2, lNativeControl.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallPreservesNativeMsaaSemanticsForStandardHwndControls;
const
  cControlCount = 4;
  cControlNames: array[0..Pred(cControlCount)] of string = ('edit', 'button', 'combo box', 'panel');
var
  i: Integer;
  lAfter: array[0..Pred(cControlCount)] of TMsaaControlSnapshot;
  lApi: IManagerTestUiaApi;
  lBefore: array[0..Pred(cControlCount)] of TMsaaControlSnapshot;
  lButton: TButton;
  lCoInit: HRESULT;
  lComboBox: TComboBox;
  lControls: array[0..Pred(cControlCount)] of TWinControl;
  lEdit: TEdit;
  lForm: TForm;
  lMessage: TMessage;
  lPanel: TPanel;
begin
  ResetManager;
  lCoInit := CoInitialize(nil);
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lForm.SetBounds(100, 100, 420, 240);

    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'customer 42';
    lEdit.TextHint := 'customer, order, or finding';
    lEdit.SetBounds(16, 16, 180, 24);

    lButton := TButton.Create(lForm);
    lButton.Caption := 'Apply';
    lButton.Parent := lForm;
    lButton.SetBounds(16, 52, 100, 28);

    lComboBox := TComboBox.Create(lForm);
    lComboBox.Parent := lForm;
    lComboBox.Items.Add('Open');
    lComboBox.Items.Add('Closed');
    lComboBox.ItemIndex := 1;
    lComboBox.SetBounds(16, 92, 180, 24);

    lPanel := TPanel.Create(lForm);
    lPanel.Caption := 'Options';
    lPanel.Parent := lForm;
    lPanel.SetBounds(220, 16, 150, 100);

    lForm.HandleNeeded;
    lControls[0] := lEdit;
    lControls[1] := lButton;
    lControls[2] := lComboBox;
    lControls[3] := lPanel;
    for i := 0 to Pred(cControlCount) do
    begin
      lControls[i].HandleNeeded;
      lBefore[i] := CaptureNativeMsaaSnapshot(lControls[i]);
    end;

    TAccessibilityManager.Install(lForm);
    for i := 0 to Pred(cControlCount) do
    begin
      lMessage := Default(TMessage);
      lMessage.Msg := WM_GETOBJECT;
      lMessage.WParam := 31;
      lMessage.LParam := UiaRootObjectId;
      lControls[i].WindowProc(lMessage);
      Assert.AreEqual(0, lApi.ReturnCalls, cControlNames[i] + ' direct UIA route');

      lAfter[i] := CaptureNativeMsaaSnapshot(lControls[i]);
      AssertMsaaSnapshotMatches(lBefore[i], lAfter[i], cControlNames[i]);
      Assert.AreEqual<HWND>(lControls[i].Handle, lAfter[i].fHwnd,
        cControlNames[i] + ' native MSAA HWND');
    end;
  finally
    lForm.Free;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallLeavesPageControlNativeGetObject(aObjectId: Integer);
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lPageControl: TNativeAccessibleProbePageControl;
  lTab: TTabSheet;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lPageControl := TNativeAccessibleProbePageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lTab := TTabSheet.Create(lForm);
    lTab.Caption := 'Orders';
    lTab.PageControl := lPageControl;
    lPageControl.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    Assert.AreEqual<LRESULT>(64201, lPageControl.Perform(WM_GETOBJECT, 0, LPARAM(aObjectId)));
    Assert.AreEqual(0, lApi.ReturnCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

// NVDA climbs to the OBJID_WINDOW object and navigates there; oleacc then asks the parent's OBJID_CLIENT object,
// the framework form client, with an HWND-encoded child id. aExpected = 0 expects no window in that direction.
procedure AssertNativeWindowObjectMove(aStart: HWND; aDirection: Integer; aExpected: HWND);
var
  lEnd: OleVariant;
  lEndAccessible: IAccessible;
  lEndWindow: THandle;
  lResult: HResult;
  lStart: IAccessible;
begin
  Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(aStart, DWORD(OBJID_WINDOW), IID_IAccessible, lStart));
  lEnd := Unassigned;
  lResult := lStart.accNavigate(aDirection, CHILDID_SELF, lEnd);
  if aExpected = 0 then
  begin
    Assert.AreEqual<HRESULT>(S_FALSE, lResult, Format('direction %d from window %d', [aDirection, aStart]));
    Exit;
  end;
  Assert.AreEqual<HRESULT>(S_OK, lResult, Format('direction %d from window %d', [aDirection, aStart]));
  Assert.AreEqual(varDispatch, VarType(lEnd));
  Assert.IsTrue(Supports(IDispatch(TVarData(lEnd).VDispatch), IAccessible, lEndAccessible));
  lEndWindow := 0;
  Assert.AreEqual<HRESULT>(S_OK, WindowFromAccessibleObject(lEndAccessible, lEndWindow));
  Assert.AreEqual<THandle>(aExpected, lEndWindow, Format('direction %d from window %d', [aDirection, aStart]));
end;

procedure TAccessibilityManagerTests.NativeWindowObjectNavigationReachesSiblingWindows(aUiaRootFirst: Boolean);
var
  lApi: IManagerTestUiaApi;
  lFirst: TButton;
  lFirstWindow: HWND;
  lForm: TForm;
  lSecond: TButton;
  lSecondWindow: HWND;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 320, 180);
    lFirst := TButton.Create(lForm);
    lFirst.Parent := lForm;
    lFirst.Caption := 'First native';
    lFirst.Top := 8;
    lSecond := TButton.Create(lForm);
    lSecond.Parent := lForm;
    lSecond.Caption := 'Second native';
    lSecond.Top := 48;
    lForm.Show;
    Assert.IsTrue(IsWindowVisible(lForm.Handle),
      'This test requires the interactive desktop: oleacc skips the child windows of an invisible form');
    TAccessibilityManager.Install(lForm);
    if aUiaRootFirst then
    begin
      Assert.AreEqual<LRESULT>(2468, lForm.Perform(WM_GETOBJECT, 0, UiaRootObjectId),
        'A UI Automation client should receive the framework form root first.');
      Assert.AreEqual(1, lApi.ReturnCalls);
    end;

    // Sibling order of the native windows; the form has no other child windows.
    lFirstWindow := GetWindow(lForm.Handle, GW_CHILD);
    lSecondWindow := GetWindow(lFirstWindow, GW_HWNDNEXT);
    Assert.IsTrue(((lFirstWindow = lFirst.Handle) and (lSecondWindow = lSecond.Handle)) or
      ((lFirstWindow = lSecond.Handle) and (lSecondWindow = lFirst.Handle)), 'two sibling button windows');
    Assert.AreEqual<HWND>(0, GetWindow(lSecondWindow, GW_HWNDNEXT));

    AssertNativeWindowObjectMove(lFirstWindow, NAVDIR_NEXT, lSecondWindow);
    AssertNativeWindowObjectMove(lSecondWindow, NAVDIR_PREVIOUS, lFirstWindow);
    AssertNativeWindowObjectMove(lSecondWindow, NAVDIR_NEXT, 0);
    // Spatial directions follow the screen layout: the second button lies below the first.
    AssertNativeWindowObjectMove(lFirst.Handle, NAVDIR_DOWN, lSecond.Handle);
    AssertNativeWindowObjectMove(lSecond.Handle, NAVDIR_UP, lFirst.Handle);
    AssertNativeWindowObjectMove(lFirst.Handle, NAVDIR_UP, 0);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallIgnoresSyntheticPageControlAndGridEntry(aUseGrid: Boolean);
var
  lApi: IManagerTestUiaApi;
  lControl: TWinControl;
  lForm: TForm;
  lGrid: TStringGrid;
  lPageControl: TPageControl;
  lTab: TTabSheet;
  lWinEvents: IWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents);
  CreateManagerMsaaPageControlFixture(lForm, lPageControl, lTab);
  try
    lControl := lPageControl;
    if aUseGrid then
    begin
      lGrid := TStringGrid.Create(lTab);
      lGrid.Parent := lTab;
      lGrid.Name := 'OrdersGrid';
      lGrid.Cells[1, 1] := 'Order #24018';
      lGrid.HandleNeeded;
      lControl := lGrid;
    end;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lControl.Perform(CM_ENTER, 0, 0);
    lControl.Perform(WM_SETFOCUS, 0, 0);

    Assert.AreEqual(0, TAccessibilityDiagnostics.ProviderHotspotMetrics.SupplementalMsaaFocusEventCount,
      'Supplemental MSAA focus events on native HWND entry');
    Assert.AreEqual(0, TAccessibilityDiagnostics.ProviderHotspotMetrics.SupplementalUiaFocusEventCount);
    Assert.AreEqual(0, TAccessibilityDiagnostics.ProviderHotspotMetrics.SupplementalUiaNotificationEventCount);
    Assert.AreEqual(0, lWinEvents.CallCount);
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.HostedGridEntryPublishesFocusForTheCurrentItem(aRowSelect: Boolean);
var
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lEventCount: Integer;
  lForm: TForm;
  lGrid: TStringGrid;
  lNotificationCount: Integer;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.FixedCols := 0;
    lGrid.FixedRows := 0;
    lGrid.Col := 0;
    lGrid.Row := 0;
    lGrid.Cells[0, 0] := 'Current item';
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    lForm.ActiveControl := lEdit;
    lForm.Show;
    TAccessibilityManager.Install(lForm);

    lGrid.SetFocus;
    lEdit.SetFocus;
    lEventCount := lApi.EventCalls;
    lNotificationCount := lApi.NotificationCalls;

    lGrid.SetFocus;
    lGrid.Perform(CM_ENTER, 0, 0);

    Assert.IsTrue(lGrid.Focused);
    Assert.AreEqual(lEventCount + 1, lApi.EventCalls, 'Returning to the grid publishes only item focus.');
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    if aRowSelect then
    begin
      Assert.AreEqual('TStringGridRow',
        ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider), UIA_ClassNamePropertyId));
    end else begin
      Assert.AreEqual('Current item',
        ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider), UIA_NamePropertyId));
    end;
    Assert.AreEqual(lNotificationCount, lApi.NotificationCalls);
  finally
    ResetManager;
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.HostedGridFragmentSetFocusReportsActualOutcome(aUseTms, aRowSelect: Boolean;
  const aCase: string);
var
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lEventCount: Integer;
  lExpected: HRESULT;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lFormProvider: IRawElementProviderSimple;
  lGrid: TStringGrid;
  lGridProvider: IRawElementProviderSimple;
  lLogFile: string;
  lLogText: string;
  lLookup: IAccessibilityVclProviderLookup;
  lNotificationCount: Integer;
  lPanel: TPanel;
  lProbe: TFocusTransitionProbe;
  lRoot: IRawElementProviderFragmentRoot;
  lTarget: IRawElementProviderFragment;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  lLogFile := '';
  lProbe := nil;
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    if aCase = 'Exception' then
    begin
      lGrid := TFailingFocusGrid.Create(lForm);
    end else if aUseTms then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lPanel := nil;
    if aCase = 'DisabledParent' then
    begin
      lPanel := TPanel.Create(lForm);
      lPanel.Parent := lForm;
      lGrid.Parent := lPanel;
    end else begin
      lGrid.Parent := lForm;
    end;
    lGrid.TabStop := True;
    lGrid.Col := 1;
    lGrid.Row := 1;
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    lForm.Show;
    lEdit.SetFocus;
    Assert.AreEqual<HWND>(lEdit.Handle, GetFocus);
    if aUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lFormProvider));
    Assert.IsTrue(Supports(lFormProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider));
    Assert.IsTrue(Supports(lGridProvider, IRawElementProviderFragmentRoot, lRoot));
    lTarget := FragmentFromSimple(lGridProvider);

    lExpected := S_OK;
    if aCase = 'Disabled' then
    begin
      lGrid.Enabled := False;
      lExpected := UIA_E_ELEMENTNOTENABLED;
    end else if lPanel <> nil then
    begin
      lPanel.Enabled := False;
      Assert.IsTrue(lGrid.Enabled, 'The grid itself must remain enabled.');
      lExpected := UIA_E_ELEMENTNOTENABLED;
    end else if aCase = 'Hidden' then
    begin
      lGrid.Visible := False;
      lExpected := UIA_E_ELEMENTNOTAVAILABLE;
    end else if aCase = 'TabStop' then
    begin
      lGrid.TabStop := False;
      lExpected := UIA_E_NOTSUPPORTED;
    end else if aCase = 'Redirected' then
    begin
      lProbe := TFocusTransitionProbe.Create(lEdit);
      lGrid.OnEnter := lProbe.RedirectFocus;
      lExpected := E_FAIL;
    end else if aCase = 'Exception' then
    begin
      lLogFile := TPath.GetTempFileName;
      TAccessibilityDiagnostics.Configure(lLogFile);
      lExpected := E_FAIL;
    end else if aCase = 'Virtual' then
    begin
      Assert.AreEqual<HRESULT>(S_OK, lTarget.Navigate(NavigateDirection_FirstChild, lFocus));
      Assert.IsNotNull(lFocus);
      lTarget := lFocus;
      lExpected := UIA_E_NOTSUPPORTED;
    end;

    lEventCount := lApi.EventCalls;
    lNotificationCount := lApi.NotificationCalls;
    Assert.AreEqual<HRESULT>(lExpected, lTarget.SetFocus);
    if lExpected = S_OK then
    begin
      Assert.AreEqual<HWND>(lGrid.Handle, GetFocus, 'Successful provider SetFocus must transfer HWND focus.');
      Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lFocus));
      Assert.IsNotNull(lFocus);
      Inc(lEventCount);
      Assert.AreEqual(lEventCount, lApi.EventCalls);
      Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
      Assert.IsTrue(lApi.LastEventProvider = (lFocus as IRawElementProviderSimple));
      Assert.AreEqual<HRESULT>(S_OK, lTarget.SetFocus);
    end else begin
      Assert.AreEqual<HWND>(lEdit.Handle, GetFocus, 'A failed focus transfer must leave this fixture on the edit.');
    end;
    if aCase = 'Exception' then
    begin
      RequireDiagnosticsFlush;
      TAccessibilityDiagnostics.Disable;
      lLogText := TFile.ReadAllText(lLogFile, TEncoding.UTF8);
      Assert.Contains(lLogText, 'Hosted grid SetFocus failed: EInvalidOperation');
      Assert.Contains(lLogText, 'Hosted grid test focus failure');
    end else begin
      if lProbe <> nil then
      begin
        Assert.AreEqual(1, lProbe.Redirects, 'The application must have redirected focus.');
      end;
      Assert.AreEqual(lEventCount, lApi.EventCalls);
      Assert.AreEqual(lNotificationCount, lApi.NotificationCalls);
    end;
  finally
    ResetManager;
    lForm.Free;
    lProbe.Free;
    if lLogFile <> '' then
    begin
      TAccessibilityDiagnostics.Disable;
      TFile.Delete(lLogFile);
    end;
  end;
end;

function THiddenColumnMappingGrid.RealColIndex(ACol: Integer): Integer;
begin
  // Exercise a custom mapping with no accessible current column. Stock HideColumns
  // keeps at least one visible column and remaps its display index to a visible column.
  if IsHiddenColumn(0) then
  begin
    Exit(0);
  end;
  Result := inherited RealColIndex(ACol);
end;

procedure TGridClickProbe.MouseDown(aSender: TObject; aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer);
begin
  Inc(fCalls);
  // Run the same nested notification an application can send during a mouse handler.
  TStringGrid(aSender).Perform(CM_CHANGED, 0, 0);
end;

procedure TGridClickProbe.RecreateOnMouseDown(aSender: TObject; aButton: TMouseButton; aShift: TShiftState;
  aX, aY: Integer);
begin
  (aSender as TWinControl).Perform(CM_RECREATEWND, 0, 0);
end;

procedure TGridClickProbe.RejectCell(aSender: TObject; aCol, aRow: Longint; var aCanSelect: Boolean);
begin
  Inc(fCalls);
  aCanSelect := False;
  fRaisedError := EInvalidOperation.Create('Grid selection handler failed');
  raise fRaisedError;
end;

procedure TAccessibilityManagerTests.HostedGridFocusPropertiesAndMsaaState(aRowSelect, aUseTms, aNoItem: Boolean);
var
  lAccessible: IAccessible;
  lApi: IManagerTestUiaApi;
  lBefore: Integer;
  lEdit: TEdit;
  lFocus: IRawElementProviderFragment;
  lForm: TForm;
  lFormProvider: IRawElementProviderSimple;
  lGrid: TStringGrid;
  lGridProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lRoot: IRawElementProviderFragmentRoot;
  lValue: OleVariant;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    if aUseTms and aNoItem then
    begin
      lGrid := THiddenColumnMappingGrid.Create(lForm);
    end else if aUseTms then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lGrid.Parent := lForm;
    lGrid.RowCount := 32;
    lGrid.ColCount := 4;
    lGrid.Col := 1;
    lGrid.Row := 1;
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    lForm.ActiveControl := lEdit;
    lForm.Show;
    if aUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lFormProvider));
    Assert.IsTrue(Supports(lFormProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lGrid, lGridProvider));
    Assert.IsTrue(Supports(lGridProvider, IRawElementProviderFragmentRoot, lRoot));
    if aNoItem then
    begin
      if aUseTms then
      begin
        lGrid.FixedCols := 0;
        TAdvStringGrid(lGrid).HideColumn(0);
        Assert.IsTrue(TAdvStringGrid(lGrid).IsHiddenColumn(TAdvStringGrid(lGrid).RealColIndex(lGrid.Col)));
      end else begin
        lGrid.TopRow := 20;
        Assert.AreEqual(1, lGrid.Row, 'Scrolling must preserve the current row.');
      end;
    end;

    lBefore := lApi.EventCalls;
    lGrid.SetFocus;
    Assert.IsTrue(lGrid.Focused);
    Assert.AreEqual<HRESULT>(S_OK, lRoot.GetFocus(lFocus));
    Assert.AreEqual(aNoItem, lFocus = nil, 'Focused fragment availability.');
    Assert.AreEqual<HRESULT>(S_OK, lGridProvider.GetPropertyValue(UIA_HasKeyboardFocusPropertyId, lValue));
    Assert.AreEqual(aNoItem, Boolean(lValue), 'The grid owns logical focus only when it cannot expose an item.');
    Assert.AreEqual(lBefore + 1, lApi.EventCalls, 'Exactly one focus event on entry.');
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    if aNoItem then
    begin
      Assert.IsTrue(lApi.LastEventProvider = lGridProvider, 'Focus must target the grid as fallback.');
    end else begin
      Assert.IsTrue(lApi.LastEventProvider = (lFocus as IRawElementProviderSimple));
      Assert.AreEqual<HRESULT>(S_OK,
        (lFocus as IRawElementProviderSimple).GetPropertyValue(UIA_HasKeyboardFocusPropertyId, lValue));
      Assert.IsTrue(Boolean(lValue), 'The item owns logical focus.');
    end;

    lAccessible := RepeatedMsaaAccessibleFromControl(lGrid);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accState(CHILDID_SELF, lValue));
    Assert.IsTrue((Integer(lValue) and STATE_SYSTEM_FOCUSED) <> 0, 'MSAA tracks keyboard focus on the grid HWND.');
    lEdit.SetFocus;
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accState(CHILDID_SELF, lValue));
    Assert.IsTrue((Integer(lValue) and STATE_SYSTEM_FOCUSED) = 0);
  finally
    ResetManager;
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.HostedGridMouseEntryPublishesOnlyFinalFocus(aRowSelect, aUseTms, aMove: Boolean);
var
  lApi: IManagerTestUiaApi;
  lBefore: Integer;
  lDestination: Integer;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lPoint: LPARAM;
  lRect: TRect;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    if aUseTms then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lGrid.Parent := lForm;
    lGrid.RowCount := 4;
    lGrid.Col := 1;
    lGrid.Row := 1;
    lGrid.Cells[1, 1] := 'First item';
    lGrid.Cells[1, 2] := 'Clicked item';
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    lForm.ActiveControl := lEdit;
    lForm.Show;
    if aUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;
    Assert.IsTrue(lEdit.Focused);
    lDestination := 1 + Ord(aMove);
    lRect := lGrid.CellRect(1, lDestination);
    Assert.IsFalse(IsRectEmpty(lRect));
    lPoint := LPARAM(((lRect.Top + lRect.Bottom) div 2 shl 16) or ((lRect.Left + lRect.Right) div 2));
    lBefore := lApi.EventCalls;

    try
      lGrid.Perform(WM_LBUTTONDOWN, MK_LBUTTON, lPoint);
    finally
      lGrid.Perform(WM_LBUTTONUP, 0, lPoint);
    end;

    Assert.IsTrue(lGrid.Focused);
    Assert.AreEqual(lDestination, lGrid.Row, 'The click must reach its destination row.');
    Assert.AreEqual(lBefore + 1, lApi.EventCalls, 'Exactly one focus event for the click from outside the grid.');
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.IsTrue(Pos(lGrid.Cells[1, lDestination],
      ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider), UIA_NamePropertyId)) > 0,
      'Focus must target the clicked item.');
  finally
    ResetManager;
    lForm.Free;
  end;
end;

procedure TestHostedGridClick(aRowSelect, aUseTms, aNotify, aRaiseError: Boolean);
var
  lApi: IManagerTestUiaApi;
  lBefore: Integer;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lPoint: LPARAM;
  lProbe: TGridClickProbe;
  lRect: TRect;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  lProbe := TGridClickProbe.Create;
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    if aUseTms then
    begin
      lGrid := TAdvStringGrid.Create(lForm);
    end else begin
      lGrid := TStringGrid.Create(lForm);
    end;
    lGrid.Parent := lForm;
    lGrid.RowCount := 4;
    lGrid.Col := 1;
    lGrid.Row := 1;
    lGrid.Cells[1, 1] := 'First item';
    lGrid.Cells[1, 2] := 'Clicked item';
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end;
    lForm.ActiveControl := lEdit;
    lForm.Show;
    if aUseTms then
    begin
      TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    end else begin
      TAccessibilityManager.Install(lForm);
    end;
    if aRaiseError then
    begin
      // TCustomGrid swallows OnMouseDown exceptions, but OnSelectCell can unwind the click.
      lGrid.OnSelectCell := lProbe.RejectCell;
    end else begin
      lGrid.SetFocus;
      if aNotify then
      begin
        lGrid.OnMouseDown := lProbe.MouseDown;
      end;
    end;
    lRect := lGrid.CellRect(1, 2);
    Assert.IsFalse(IsRectEmpty(lRect));
    lPoint := LPARAM(((lRect.Top + lRect.Bottom) div 2 shl 16) or ((lRect.Left + lRect.Right) div 2));
    lBefore := lApi.EventCalls;
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    try
      try
        lGrid.Perform(WM_LBUTTONDOWN, MK_LBUTTON, lPoint);
        Assert.IsFalse(aRaiseError, 'The mouse handler exception must propagate.');
      except
        on lError: EInvalidOperation do
        begin
          Assert.IsTrue(aRaiseError and (lError = lProbe.fRaisedError), 'The original exception must propagate.');
        end;
      end;
    finally
      lGrid.Perform(WM_LBUTTONUP, 0, lPoint);
    end;
    Assert.IsTrue(lGrid.Focused);
    Assert.AreEqual<Integer>(Ord(aNotify or aRaiseError), lProbe.fCalls, 'Configured click callbacks.');
    Assert.AreEqual(1, TAccessibilityDiagnostics.ProviderHotspotMetrics.SupplementalUiaFocusEventCount);
    if aRaiseError then
    begin
      Assert.AreEqual(1, lGrid.Row, 'The failing selection leaves the previous row current.');
      Assert.AreEqual(lBefore + 1, lApi.EventCalls, 'Mouse entry only publishes focus.');
    end else begin
      Assert.AreEqual(2, lGrid.Row, 'The click must reach the destination row.');
      Assert.AreEqual(lBefore + 2, lApi.EventCalls, 'Movement publishes one focus event and one selection event.');
    end;
    Assert.IsTrue(Pos(lGrid.Cells[lGrid.Col, lGrid.Row],
      ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider), UIA_NamePropertyId)) > 0);
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    ResetManager;
    lForm.Free;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.HostedGridClickChangesFocusedItem(aRowSelect, aUseTms, aNotify: Boolean);
begin
  TestHostedGridClick(aRowSelect, aUseTms, aNotify, False);
end;

procedure TAccessibilityManagerTests.HostedGridMouseEntryPublishesFocusWhenHandlerRaises;
begin
  TestHostedGridClick(False, False, False, True);
end;

procedure TAccessibilityManagerTests.FormInstallPublishesContainerFocusOnlyWhenItIsTheTarget(
  aFocusGrid: Boolean);
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
  lPageControl: TPageControl;
  lPanel: TPanel;
  lTab: TTabSheet;
  lWinEvents: IWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents);
  CreateManagerMsaaPageControlFixture(lForm, lPageControl, lTab);
  try
    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPageControl.Parent := lPanel;
    lGrid := TStringGrid.Create(lTab);
    lGrid.Parent := lTab;
    lGrid.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(lForm.SetFocusedControl(lForm));
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    if aFocusGrid then
    begin
      // VCL sends CM_ENTER to the panel, page control and tab sheet on the way to the grid.
      Assert.IsTrue(lForm.SetFocusedControl(lGrid));
      Assert.AreEqual(0, lWinEvents.CallCount, 'Entering the grid must not publish ancestor WinEvents.');
      Assert.AreEqual(0, TAccessibilityDiagnostics.ProviderHotspotMetrics.SupplementalUiaFocusEventCount);
    end else begin
      Assert.IsTrue(lForm.SetFocusedControl(lPanel));
      Assert.AreEqual(1, lWinEvents.CallCount);
      Assert.IsTrue(lWinEvents.LastEventWasClientFocus(lPanel.Handle));
      Assert.AreEqual(1, TAccessibilityDiagnostics.ProviderHotspotMetrics.SupplementalUiaFocusEventCount);
    end;
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure AssertFocusEntry(const aApi: IManagerTestUiaApi; const aWinEvents: IWinEventRecorder;
  aTarget: TWinControl; aExpectedWinEvents, aExpectedUiaEvents: Integer);
begin
  Assert.AreEqual(aExpectedWinEvents, aWinEvents.FocusCount, 'Framework MSAA focus events');
  Assert.AreEqual(aExpectedUiaEvents, aApi.EventCalls, 'Framework UIA focus events');
  if aExpectedWinEvents > 0 then
  begin
    Assert.AreEqual<HWND>(aTarget.Handle, aWinEvents.LastFocusHwnd);
  end;
  if aExpectedUiaEvents > 0 then
  begin
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, aApi.LastEventId);
  end;
end;

procedure TAccessibilityManagerTests.FormInstallPublishesFocusOncePerEntry(aCase: TFocusEntryCase;
  aExpectedWinEvents, aExpectedUiaEvents: Integer);
const
  cClasses: array[TFocusEntryCase] of TWinControlClass = (
    TTabControl, TGroupBox, TGroupBox, TRadioGroup, TGroupBox,
    TEdit, TLabeledEdit, TComboBox, TButton, TBitBtn,
    TMemo, TListBox, TCheckListBox, TCheckBox, TRadioButton,
    TPanel, TPanel, TPageControl, TToolBar, TStatusBar,
    TTabControl, TFrame, TTabControl, TTabControl, TPageControl,
    TStringGrid, TAdvStringGrid, TStaticText, TActionToolBar, TDrawGrid);
var
  lAccessible: IAccessible;
  lAnchor: TEdit;
  lApi: IManagerTestUiaApi;
  lControl: TWinControl;
  lFocusedWindow: HWND;
  lForm: TForm;
  lModal: TForm;
  lModalReturnNotifications: Integer;
  lOutsideReturnNotifications: Integer;
  lOutside: TForm;
  lProbe: TFocusTransitionProbe;
  lRadioButton: TRadioButton;
  lRadioGroup: TRadioGroup;
  lRegistry: IAccessibilityAdapterRegistry;
  lTab: TTabSheet;
  lTabControl: TTabControl;
  lTarget: TWinControl;
  lWinEvents: IWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents);
  lForm := TForm.Create(nil);
  lOutside := nil;
  lModal := nil;
  lProbe := nil;
  try
    lAnchor := TEdit.Create(lForm);
    lAnchor.Parent := lForm;
    lAnchor.Text := 'Focus anchor';
    lControl := cClasses[aCase].Create(lForm);
    lControl.Parent := lForm;
    lControl.Hint := 'Focus entry help';

    case aCase of
      TFocusEntryCase.feGroupBoxChild:
        begin
          lRadioButton := TRadioButton.Create(lForm);
          lRadioButton.Parent := lControl;
          lRadioButton.Caption := 'Compact';
          lTarget := lRadioButton;
        end;
      TFocusEntryCase.feNestedRadioGroup:
        begin
          lTarget := TRadioGroup.Create(lForm);
          lTarget.Parent := lControl;
        end;
      TFocusEntryCase.fePanelChild, TFocusEntryCase.feFrameChild, TFocusEntryCase.feTabControlChild:
        begin
          lControl.TabStop := False;
          lTarget := TEdit.Create(lForm);
          lTarget.Parent := lControl;
        end;
      TFocusEntryCase.feTabSheetChild:
        begin
          lTab := TTabSheet.Create(lForm);
          lTab.Caption := 'Orders';
          lTab.PageControl := lControl as TPageControl;
          lTarget := TEdit.Create(lForm);
          lTarget.Parent := lTab;
        end;
      TFocusEntryCase.fePageControl:
        begin
          lTab := TTabSheet.Create(lForm);
          lTab.Caption := 'Orders';
          lTab.PageControl := lControl as TPageControl;
          lTarget := lControl;
        end;
    else
      lTarget := lControl;
    end;

    if lTarget is TRadioGroup then
    begin
      lRadioGroup := TRadioGroup(lTarget);
      lRadioGroup.Caption := 'Density';
      lRadioGroup.Items.Add('Comfortable');
      lRadioGroup.ItemIndex := 0;
      lTarget := lRadioGroup.Buttons[0];
    end;
    lTarget.Hint := 'Focus target help';
    lTarget.TabStop := True;
    lTarget.HandleNeeded;
    lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
    if aCase = TFocusEntryCase.feAdvStringGrid then
    begin
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters(lRegistry);
    end;
    if aCase in [TFocusEntryCase.feTabControl, TFocusEntryCase.feOwnedTabControl,
      TFocusEntryCase.feStockTabControl] then
    begin
      lTabControl := lControl as TTabControl;
      lTabControl.Tabs.Add('Overview');
      lTabControl.TabIndex := 0;
      if aCase = TFocusEntryCase.feOwnedTabControl then
      begin
        lRegistry.RegisterAdapter(TTabControl, TFocusOwnedTabAdapter.Create);
      end else if aCase = TFocusEntryCase.feTabControl then
      begin
        lRegistry.RegisterAdapter(TTabControl, TAdditionalPanelAdapter.Create);
      end;
    end;

    lOutside := TForm.CreateNew(nil);
    lOutside.HandleNeeded;
    lModal := TForm.CreateNew(nil);
    lProbe := TFocusTransitionProbe.Create(lTarget);
    lModal.OnShow := lProbe.CloseModal;
    lForm.ActiveControl := lAnchor;
    lForm.Show;
    Assert.AreEqual<HWND>(lAnchor.Handle, GetFocus, 'Initial VCL focus');
    TAccessibilityManager.Install(lForm, lRegistry);

    lTarget.SetFocus;
    Assert.IsTrue(lTarget.Focused, 'Initial native focus must reach the target');
    if aCase = TFocusEntryCase.feMemo then
    begin
      Assert.AreEqual(0, lApi.NotificationCalls, 'Native memo entry must not publish a focus hint.');
    end;
    AssertFocusEntry(lApi, lWinEvents, lTarget, aExpectedWinEvents, aExpectedUiaEvents);

    if aCase in [TFocusEntryCase.feEdit, TFocusEntryCase.feComboBox] then
    begin
      Assert.AreEqual(1, lApi.NotificationCalls, 'Initial entry publishes the hint');
    end;
    lFocusedWindow := GetFocus;
    if aCase = TFocusEntryCase.feComboBox then
    begin
      Assert.IsTrue(IsChild(lTarget.Handle, lFocusedWindow), 'Editable combo focus belongs to its embedded edit');
    end;
    Winapi.Windows.SetFocus(lOutside.Handle);
    Assert.AreEqual<HWND>(lOutside.Handle, GetFocus, 'Focus really left the original form');
    Winapi.Windows.SetFocus(lFocusedWindow);
    Assert.IsTrue(lTarget.Focused, 'Native focus must return to the target');
    lOutsideReturnNotifications := lApi.NotificationCalls;
    AssertFocusEntry(lApi, lWinEvents, lTarget, 2 * aExpectedWinEvents, 2 * aExpectedUiaEvents);

    Assert.AreEqual(0, lProbe.ModalResultCount, 'Modal has not opened yet');
    lModal.ShowModal;
    Assert.AreEqual(1, lProbe.ModalResultCount, 'Modal showed and posted its own close');
    Assert.IsTrue(lTarget.Focused, 'Closing the modal must restore native focus');
    lModalReturnNotifications := lApi.NotificationCalls;
    AssertFocusEntry(lApi, lWinEvents, lTarget, 3 * aExpectedWinEvents, 3 * aExpectedUiaEvents);
    if aCase in [TFocusEntryCase.feEdit, TFocusEntryCase.feComboBox] then
    begin
      Assert.IsTrue((lOutsideReturnNotifications = 1) and (lModalReturnNotifications = 1),
        Format('Hint notification totals must stay at 1 after both returns (outside=%d, modal=%d).',
          [lOutsideReturnNotifications, lModalReturnNotifications]));
    end;

    if aCase = TFocusEntryCase.feMemo then
    begin
      Assert.AreEqual(0, lModalReturnNotifications, 'Native memo entry and focus returns must stay silent.');
    end;

    if aCase in [TFocusEntryCase.feStringGrid, TFocusEntryCase.feAdvStringGrid] then
    begin
      Assert.AreEqual(0, lModalReturnNotifications, 'Grid focus events already identify the current item.');
      if aCase = TFocusEntryCase.feAdvStringGrid then
      begin
        Assert.AreEqual('TAdvStringGridCell',
          ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider), UIA_ClassNamePropertyId));
      end else begin
        Assert.AreEqual('TStringGridCell',
          ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider), UIA_ClassNamePropertyId));
      end;
    end;

    if aCase = TFocusEntryCase.feOwnedTabControl then
    begin
      Assert.AreEqual<LRESULT>(2468, lTarget.Perform(WM_GETOBJECT, 17, UiaRootObjectId));
      lAccessible := RepeatedMsaaAccessibleFromControl(lTarget);
      Assert.AreEqual('Additional panel', AccessibleName(lAccessible));
    end;
  finally
    lModal.Free;
    lProbe.Free;
    lOutside.Free;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallAnnouncesGroupOnEntryFromOutside(aRadioGroup: Boolean);
var
  lAnchor: TEdit;
  lApi: IManagerTestUiaApi;
  lGroupBox: TGroupBox;
  lRadio: TRadioButton;
  lSecond: TWinControl;
  lFirst: TWinControl;
  lForm: TForm;
  lGroup: TCustomGroupBox;
  lLookup: IAccessibilityVclProviderLookup;
  lParentFragment: IRawElementProviderFragment;
  lRadioProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderSimple;
  lRadioGroup: TRadioGroup;
  lWinEvents: IWinEventRecorder;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lAnchor := TEdit.Create(lForm);
    lAnchor.Parent := lForm;
    lAnchor.Text := 'Anchor';
    if aRadioGroup then
    begin
      lRadioGroup := TRadioGroup.Create(lForm);
      lRadioGroup.Parent := lForm;
      lRadioGroup.Caption := 'Choices';
      lRadioGroup.Items.Add('First choice');
      lRadioGroup.Items.Add('Second choice');
      lRadioGroup.ItemIndex := 0;
      lGroup := lRadioGroup;
      lFirst := lRadioGroup.Buttons[0];
      lSecond := lRadioGroup.Buttons[1];
    end else begin
      lGroupBox := TGroupBox.Create(lForm);
      lGroupBox.Parent := lForm;
      lGroupBox.Caption := 'Choices';
      lGroup := lGroupBox;
      lRadio := TRadioButton.Create(lForm);
      lRadio.Parent := lGroup;
      lRadio.Caption := 'First choice';
      lFirst := lRadio;
      lRadio := TRadioButton.Create(lForm);
      lRadio.Parent := lGroup;
      lRadio.Caption := 'Second choice';
      lSecond := lRadio;
    end;
    lGroup.Hint := 'Choose a mode';
    lForm.ActiveControl := lAnchor;
    lForm.Show;

    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lWinEvents := TWinEventRecorder.Create;
    TAccessibilityManagerInternals.SetWinEventSink(lWinEvents);
    TAccessibilityManager.Install(lForm);

    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lFirst, lRadioProvider));
    Assert.AreEqual(S_OK, FragmentFromSimple(lRadioProvider).Navigate(NavigateDirection_Parent, lParentFragment));
    Assert.AreEqual(UIA_GroupControlTypeId, ProviderIntProperty(lParentFragment, UIA_ControlTypePropertyId));
    Assert.AreEqual('Choices', ProviderStringProperty(lParentFragment, UIA_NamePropertyId));
    Assert.AreEqual('Choose a mode', ProviderStringProperty(lParentFragment, UIA_HelpTextPropertyId));

    lFirst.SetFocus;
    Assert.AreEqual<HWND>(lFirst.Handle, GetFocus);
    Assert.AreEqual(2, lApi.NotificationCalls, 'Entry publishes group context and the target');
    Assert.AreEqual('Choices. Choose a mode', lApi.PreviousNotificationText);
    Assert.AreEqual('First choice', lApi.LastNotificationText);
    AssertFocusEntry(lApi, lWinEvents, lFirst, 1, 1);

    lSecond.SetFocus;
    Assert.AreEqual<HWND>(lSecond.Handle, GetFocus);
    Assert.AreEqual(3, lApi.NotificationCalls, 'Moving inside the group only publishes the target');
    Assert.AreEqual('Second choice', lApi.LastNotificationText);
    AssertFocusEntry(lApi, lWinEvents, lSecond, 2, 2);

    lAnchor.SetFocus;
    lSecond.SetFocus;
    Assert.AreEqual(6, lApi.NotificationCalls, 'Re-entry publishes the group again');
    Assert.AreEqual('Choices. Choose a mode', lApi.PreviousNotificationText);
    Assert.AreEqual('Second choice', lApi.LastNotificationText);
    AssertFocusEntry(lApi, lWinEvents, lSecond, 4, 4);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallAnnouncesGroupsAlongFocusPath(aNested: Boolean);
var
  lAnchor: TEdit;
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGroup: TGroupBox;
  lInnerGroup: TRadioGroup;
  lNotifications: TList<string>;
  lPages: TPageControl;
  lRadio: TRadioButton;
  lTab: TTabSheet;
  lWinEvents: IWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEvents := TWinEventRecorder.Create;
  lForm := TForm.Create(nil);
  lNotifications := TList<string>.Create;
  try
    lAnchor := TEdit.Create(lForm);
    lAnchor.Parent := lForm;
    lAnchor.Text := 'Outside';
    lGroup := TGroupBox.Create(lForm);
    lGroup.Parent := lForm;
    lGroup.Caption := 'Options';
    lGroup.Hint := 'Choose settings';
    if aNested then
    begin
      lInnerGroup := TRadioGroup.Create(lForm);
      lInnerGroup.Parent := lGroup;
      lInnerGroup.Caption := 'Density';
      lInnerGroup.Hint := 'Choose a layout';
      lInnerGroup.Items.Add('Compact');
      lInnerGroup.ItemIndex := 0;
      lRadio := lInnerGroup.Buttons[0];
    end else begin
      lPages := TPageControl.Create(lForm);
      lPages.Parent := lForm;
      lTab := TTabSheet.Create(lForm);
      lTab.Caption := 'Settings page';
      lTab.PageControl := lPages;
      lPages.ActivePage := lTab;
      lGroup.Parent := lTab;
      lRadio := TRadioButton.Create(lForm);
      lRadio.Parent := lGroup;
      lRadio.Caption := 'Compact';
    end;

    lForm.ActiveControl := lAnchor;
    lForm.Show;
    Assert.AreEqual<HWND>(lAnchor.Handle, GetFocus, 'Initial focus is outside the groups');
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    TAccessibilityManagerInternals.SetWinEventSink(lWinEvents);
    TAccessibilityManager.Install(lForm);
    lApi.RecordNotificationTexts(lNotifications);

    lRadio.SetFocus;
    Assert.AreEqual<HWND>(lRadio.Handle, GetFocus);
    AssertFocusEntry(lApi, lWinEvents, lRadio, 1, 1);
    if aNested then
    begin
      Assert.AreEqual<NativeInt>(3, lNotifications.Count);
      Assert.AreEqual('Density. Choose a layout', lNotifications[1]);
    end else begin
      Assert.AreEqual<NativeInt>(2, lNotifications.Count);
    end;
    Assert.AreEqual('Options. Choose settings', lNotifications[0]);
    Assert.AreEqual('Compact', lNotifications.Last);
  finally
    lApi.RecordNotificationTexts(nil);
    lNotifications.Free;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRejectsRedirectedFocus(aOnExit: Boolean);
var
  lApi: IManagerTestUiaApi;
  lFirst: TEdit;
  lFirstProvider: IRawElementProviderSimple;
  lForm: TForm;
  lLookup: IAccessibilityVclProviderLookup;
  lProbe: TFocusTransitionProbe;
  lRoot: IRawElementProviderSimple;
  lSecond: TEdit;
  lSecondProvider: IRawElementProviderSimple;
  lWinEvents: IWinEventRecorder;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  lProbe := nil;
  try
    lFirst := TEdit.Create(lForm);
    lFirst.Parent := lForm;
    lFirst.Text := 'First value';
    lSecond := TEdit.Create(lForm);
    lSecond.Parent := lForm;
    lSecond.Text := 'Second value';
    lForm.ActiveControl := lFirst;
    lForm.Show;
    Assert.AreEqual<HWND>(lFirst.Handle, GetFocus);
    lProbe := TFocusTransitionProbe.Create(lFirst);
    if aOnExit then
    begin
      lFirst.OnExit := lProbe.RedirectFocus;
    end else begin
      lSecond.OnEnter := lProbe.RedirectFocus;
    end;
    lApi := TManagerTestUiaApi.Create;
    lApi.SetClientsAreListening(True);
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lWinEvents := TWinEventRecorder.Create;
    TAccessibilityManagerInternals.SetWinEventSink(lWinEvents);
    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lFirst, lFirstProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lSecond, lSecondProvider));
    lApi.WatchFocusProvider(lSecondProvider);
    lWinEvents.WatchFocus(lSecond.Handle);

    lForm.Perform(CM_DIALOGKEY, VK_TAB, 0);
    Assert.AreEqual(1, lProbe.Redirects);
    Assert.AreEqual<HWND>(lFirst.Handle, GetFocus, 'The VCL redirected focus to the first edit');
    Assert.AreEqual(0, lWinEvents.WatchedFocusCount, 'The abandoned target must publish no MSAA focus');
    Assert.AreEqual(0, lApi.WatchedFocusCalls, 'The abandoned target must publish no UIA focus');
    AssertFocusEntry(lApi, lWinEvents, lFirst, 1, 1);
    Assert.IsTrue(lApi.LastEventProvider = lFirstProvider, 'The redirected target publishes UIA focus');

    lFirst.OnExit := nil;
    lSecond.OnEnter := nil;
    lForm.Perform(CM_DIALOGKEY, VK_TAB, 0);
    Assert.AreEqual<HWND>(lSecond.Handle, GetFocus, 'The next Tab entry reaches the second edit');
    Assert.AreEqual(1, lWinEvents.WatchedFocusCount, 'The successful Tab must publish MSAA focus');
    Assert.AreEqual(1, lApi.WatchedFocusCalls, 'The successful Tab must publish UIA focus');
    AssertFocusEntry(lApi, lWinEvents, lSecond, 2, 2);
    Assert.IsTrue(lApi.LastEventProvider = lSecondProvider);
  finally
    lForm.Free;
    lProbe.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallExposesPageControlTabHeadersThroughUiaFormProvider;
var
  lForm: TForm;
  lHit: IRawElementProviderFragment;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lRoot: IRawElementProviderFragmentRoot;
  lRootProvider: IRawElementProviderSimple;
  lTabOrders: TTabSheet;
  lTabTms: TTabSheet;
  lTabRect: TRect;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Name := 'PageControl';
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 360, 200);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'Orders';
    lTabOrders.PageControl := lPageControl;

    lTabTms := TTabSheet.Create(lForm);
    lTabTms.Caption := 'TMS grid';
    lTabTms.PageControl := lPageControl;

    lPageControl.ActivePage := lTabOrders;
    lPageControl.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IRawElementProviderFragmentRoot, lRoot));

    lTabRect := lPageControl.TabRect(lTabTms.TabIndex);
    lPoint := lPageControl.ClientToScreen(lTabRect.CenterPoint);
    Assert.AreEqual(S_OK, lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsNotNull(lHit);
    Assert.AreEqual('TMS grid', ProviderStringProperty(lHit, UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallExposesPageControlTabHeadersThroughMsaaFormProvider;
var
  lAccessible: IAccessible;
  lCoInit: HRESULT;
  lDefaultAction: WideString;
  lForm: TForm;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lState: Integer;
  lTabOrders: TTabSheet;
  lTabRect: TRect;
  lTabTms: TTabSheet;
  lTmsAccessible: IAccessible;
begin
  ResetManager;
  lCoInit := CoInitialize(nil);
  lForm := TForm.Create(nil);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lForm.SetBounds(100, 100, 420, 260);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 360, 200);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'Orders';
    lTabOrders.PageControl := lPageControl;

    lTabTms := TTabSheet.Create(lForm);
    lTabTms.Caption := 'TMS grid';
    lTabTms.PageControl := lPageControl;

    lPageControl.ActivePage := lTabOrders;
    lPageControl.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    Assert.AreEqual<HRESULT>(S_OK, AccessibleObjectFromWindow(lForm.Handle, OBJID_CLIENT,
      IID_IAccessible, lAccessible));
    lTabRect := lPageControl.TabRect(lTabTms.TabIndex);
    lPoint := lPageControl.ClientToScreen(lTabRect.CenterPoint);
    lTmsAccessible := AccessibleHitTestAt(lAccessible, lPoint);

    Assert.AreEqual('TMS grid', AccessibleName(lTmsAccessible));
    Assert.AreEqual(ROLE_SYSTEM_PAGETAB, AccessibleRole(lTmsAccessible));
    lState := AccessibleState(lTmsAccessible);
    Assert.IsTrue((lState and STATE_SYSTEM_SELECTABLE) <> 0);
    Assert.IsTrue((lState and STATE_SYSTEM_SELECTED) = 0);

    lDefaultAction := '';
    Assert.AreEqual(S_OK, lTmsAccessible.Get_accDefaultAction(CHILDID_SELF, lDefaultAction));
    Assert.AreEqual('Switch', string(lDefaultAction));
    Assert.AreEqual(S_OK, lTmsAccessible.accDoDefaultAction(CHILDID_SELF));
    Assert.AreSame(lTabTms, lPageControl.ActivePage);
    Assert.IsTrue((AccessibleState(lTmsAccessible) and STATE_SYSTEM_SELECTED) <> 0);
  finally
    lForm.Free;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallDisconnectsFrameworkMsaaTabHeaderOnUninstall;
var
  lAccessible: IAccessible;
  lCoInit: HRESULT;
  lPageControl: TPageControl;
  lForm: TForm;
  lTab: TTabSheet;
  lTabAccessible: IAccessible;
begin
  ResetManager;
  lCoInit := CoInitialize(nil);
  CreateManagerMsaaPageControlFixture(lForm, lPageControl, lTab);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    TAccessibilityManager.Install(lForm);
    lAccessible := RepeatedMsaaAccessibleFromControl(lForm);
    lTabAccessible := ManagerMsaaPageControlTab(lAccessible, lPageControl, lTab);
    TAccessibilityManager.Uninstall;
    AssertMsaaAccessibleDisconnected(lTabAccessible);
    AssertMsaaAccessibleDisconnected(lAccessible);
  finally
    lTabAccessible := nil;
    lAccessible := nil;
    lForm.Free;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRoutesMsaaGetObjectWithoutEnteringUiaHandler;
var
  lAccessible: IAccessible;
  lCoInit: HRESULT;
  lForm: TForm;
  lLogFile: string;
  lLogText: string;
begin
  ResetManager;
  TAccessibilityDiagnostics.Disable;
  lCoInit := CoInitialize(nil);
  lLogFile := TPath.GetTempFileName;
  lForm := TForm.Create(nil);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    TAccessibilityDiagnostics.Configure(lLogFile);
    TAccessibilityManager.Install(lForm);
    lAccessible := RepeatedMsaaAccessibleFromControl(lForm);
    Assert.IsNotNull(lAccessible);
    RequireDiagnosticsFlush;
    TAccessibilityDiagnostics.Disable;
    lLogText := TFile.ReadAllText(lLogFile, TEncoding.UTF8);
    Assert.DoesNotContain(lLogText, 'WM_GETOBJECT ignored',
      'OBJID_CLIENT must route directly to MSAA without entering the UIA handler.');
  finally
    TAccessibilityDiagnostics.Disable;
    lForm.Free;
    ResetManager;
    TFile.Delete(lLogFile);
    lAccessible := nil;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallObjectFromPointReturnsPageControlTabHeader;
var
  lAccessible: IAccessible;
  lChild: VARIANT;
  lCoInit: HRESULT;
  lForm: TForm;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lState: OleVariant;
  lTabOrders: TTabSheet;
  lTabRect: TRect;
  lTabTms: TTabSheet;
begin
  ResetManager;
  lCoInit := CoInitialize(nil);
  lForm := TForm.Create(nil);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lForm.FormStyle := fsStayOnTop;
    lForm.SetBounds(100, 100, 420, 260);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 360, 200);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'Orders';
    lTabOrders.PageControl := lPageControl;

    lTabTms := TTabSheet.Create(lForm);
    lTabTms.Caption := 'TMS grid';
    lTabTms.PageControl := lPageControl;

    lPageControl.ActivePage := lTabOrders;
    lForm.HandleNeeded;
    lPageControl.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    SetWindowPos(lForm.Handle, HWND_TOPMOST, 100, 100, 420, 260, SWP_SHOWWINDOW);
    lForm.Show;
    lForm.Update;
    Application.ProcessMessages;

    lTabRect := lPageControl.TabRect(lTabTms.TabIndex);
    lPoint := lPageControl.ClientToScreen(lTabRect.CenterPoint);
    lAccessible := WaitForAccessibleObjectFromPointAt(lPoint, 'TMS grid', ROLE_SYSTEM_PAGETAB, lChild);
    Assert.AreEqual<HRESULT>(S_OK, lAccessible.Get_accState(lChild, lState));
    Assert.AreEqual(STATE_SYSTEM_SELECTABLE, Integer(lState) and
      (STATE_SYSTEM_SELECTABLE or STATE_SYSTEM_SELECTED));
  finally
    lForm.Free;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallObjectFromPointReturnsActiveTabSheetNestedLabel;
var
  lAccessible: IAccessible;
  lChild: VARIANT;
  lCoInit: HRESULT;
  lForm: TForm;
  lGrid: TStringGrid;
  lHeaderPanel: TPanel;
  lLabel: TLabel;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lTabOrders: TTabSheet;
  lTabTms: TTabSheet;
begin
  ResetManager;
  lCoInit := CoInitialize(nil);
  lForm := TForm.Create(nil);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lForm.FormStyle := fsStayOnTop;
    lForm.SetBounds(100, 100, 460, 320);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Name := 'PageControl';
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 400, 250);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'TStringGrid rows';
    lTabOrders.PageControl := lPageControl;

    lTabTms := TTabSheet.Create(lForm);
    lTabTms.Caption := 'TMS grid';
    lTabTms.PageControl := lPageControl;

    lHeaderPanel := TPanel.Create(lForm);
    lHeaderPanel.Parent := lTabOrders;
    lHeaderPanel.SetBounds(16, 16, 340, 42);
    lHeaderPanel.Caption := '';
    lHeaderPanel.BevelOuter := bvNone;

    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'TStringGrid row-select keyboard demo';
    lLabel.Parent := lHeaderPanel;
    lLabel.SetBounds(8, 8, 260, 24);

    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lTabOrders;
    lGrid.SetBounds(24, 70, 300, 130);
    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lGrid.Cells[1, 1] := 'Contoso';
    lGrid.HandleNeeded;

    lPageControl.ActivePage := lTabOrders;
    lForm.HandleNeeded;
    lPageControl.HandleNeeded;
    lHeaderPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    SetWindowPos(lForm.Handle, HWND_TOPMOST, 100, 100, 460, 320, SWP_SHOWWINDOW);
    lForm.Show;
    lForm.Update;
    Application.ProcessMessages;

    lPoint := ControlScreenCenter(lLabel);
    lAccessible := AccessibleObjectFromPointAt(lPoint, lChild);

    Assert.AreEqual(CHILDID_SELF, Integer(lChild));
    Assert.AreEqual('TStringGrid row-select keyboard demo', AccessibleName(lAccessible));
    Assert.AreEqual(ROLE_SYSTEM_STATICTEXT, AccessibleRole(lAccessible));
  finally
    lForm.Free;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRoutesBothGetObjectIdRepresentations(aTarget: TGetObjectWindow;
  aUia: Boolean);
const
  cChildClasses: array[gowStatusBar..gowGroupBox] of TWinControlClass = (TStatusBar, TStringGrid, TGroupBox);
var
  lApi: IManagerTestUiaApi;
  lCoInit: HRESULT;
  lForm: TForm;
  lLabel: TLabel;
  lTarget: TWinControl;
begin
  ResetManager;
  lCoInit := CoInitialize(nil);
  lForm := TForm.Create(nil);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lApi := TManagerTestUiaApi.Create;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lTarget := lForm;
    if aTarget <> gowForm then
    begin
      lTarget := cChildClasses[aTarget].Create(lForm);
      lTarget.Parent := lForm;
      lTarget.Hint := 'GetObject test control';
      if aTarget = gowGroupBox then
      begin
        lLabel := TLabel.Create(lForm);
        lLabel.Parent := lTarget;
        lLabel.Caption := 'Group child';
      end;
    end;

    lTarget.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    if aUia then
    begin
      AssertUiaGetObjectRepresentations(lTarget.Handle, lApi);
    end else begin
      AssertMsaaGetObjectRepresentations(lTarget.Handle);
    end;
  finally
    lForm.Free;
    ResetManager;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityManagerTests.ActionMenuRoutesBothGetObjectIdRepresentations(aUia: Boolean);
var
  lCoInit: HRESULT;
  lFixture: TActionMenuHookFixture;
begin
  lCoInit := CoInitialize(nil);
  lFixture := TActionMenuHookFixture.Create;
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    if aUia then
    begin
      AssertUiaGetObjectRepresentations(lFixture.fMenuBar.Handle, lFixture.fApi);
    end else begin
      AssertMsaaGetObjectRepresentations(lFixture.fMenuBar.Handle);
    end;
  finally
    lFixture.Free;
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallForwardsBothGetObjectIdRepresentationsToNativeEditAndListBox;
const
  cObjectIds: array[0..3] of LPARAM = (LPARAM(OBJID_CLIENT), LPARAM(Longint(OBJID_CLIENT)),
    LPARAM(UiaRootObjectId), LPARAM(DWORD(UiaRootObjectId)));
var
  lApi: IManagerTestUiaApi;
  lEdit: TNativeAccessibleProbeEdit;
  lEditCalls: Integer;
  lForm: TForm;
  lListBox: TNativeAccessibleProbeListBox;
  lListBoxCalls: Integer;
  lObjectId: LPARAM;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TNativeAccessibleProbeEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.HandleNeeded;
    lListBox := TNativeAccessibleProbeListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.Items.Add('Order');
    lListBox.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    lEditCalls := lEdit.GetObjectCalls;
    lListBoxCalls := lListBox.GetObjectCalls;
    for lObjectId in cObjectIds do
    begin
      Assert.AreEqual<LRESULT>(64200, SendMessage(lEdit.Handle, WM_GETOBJECT, 0, lObjectId));
      Assert.AreEqual<LRESULT>(86420, SendMessage(lListBox.Handle, WM_GETOBJECT, 0, lObjectId));
    end;
    Assert.AreEqual(lEditCalls + Length(cObjectIds), lEdit.GetObjectCalls);
    Assert.AreEqual(lListBoxCalls + Length(cObjectIds), lListBox.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallForwardsBothGetObjectIdRepresentationsToNativeMemo(aUia: Boolean);
var
  lApi: IManagerTestUiaApi;
  lCoInit: HRESULT;
  lForm: TForm;
  lGetObjectCalls: Integer;
  lMemo: TNativeAccessibleProbeMemo;
  lObjectId: Longint;
begin
  ResetManager;
  lCoInit := CoInitialize(nil);
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.CreateNew(nil);
  try
    lMemo := TNativeAccessibleProbeMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.Text := 'Deliver Friday';
    lMemo.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    if aUia then
    begin
      lObjectId := UiaRootObjectId;
    end else begin
      lObjectId := Longint(OBJID_CLIENT);
    end;
    lGetObjectCalls := lMemo.GetObjectCalls;
    Assert.AreEqual<LRESULT>(71802, SendMessage(lMemo.Handle, WM_GETOBJECT, 0, LPARAM(lObjectId)),
      'Sign-extended object ID must reach the native memo procedure');
    Assert.AreEqual<LRESULT>(71802, SendMessage(lMemo.Handle, WM_GETOBJECT, 0, LPARAM(DWORD(lObjectId))),
      'Zero-extended object ID must reach the native memo procedure');
    Assert.AreEqual(lGetObjectCalls + 2, lMemo.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);
  finally
    lForm.Free;
    ResetManager;
    if Succeeded(lCoInit) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallLeavesInputNativeGetObjectForBothProtocols;
const
  cObjIdClient = LPARAM(OBJID_CLIENT);
var
  lApi: IManagerTestUiaApi;
  lEdit: TNativeAccessibleProbeEdit;
  lEditProvider: IRawElementProviderSimple;
  lForm: TForm;
  lLabel: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lMessage: TMessage;
  lRootProvider: IRawElementProviderSimple;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 320, 180);

    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'Search text';
    lLabel.Parent := lForm;
    lLabel.SetBounds(12, 18, 90, 20);

    lEdit := TNativeAccessibleProbeEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Hint := 'Search demo orders and audit findings';
    lEdit.TextHint := 'customer, order, or finding';
    lEdit.SetBounds(112, 14, 180, 24);
    lEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lEdit, lEditProvider));
    Assert.AreEqual('Search text', ProviderStringProperty(FragmentFromSimple(lEditProvider), UIA_NamePropertyId));
    Assert.AreEqual('customer, order, or finding. Search demo orders and audit findings',
      ProviderStringProperty(FragmentFromSimple(lEditProvider), UIA_HelpTextPropertyId));

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 23;
    lMessage.LParam := UiaRootObjectId;
    lEdit.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(64200, lMessage.Result);
    Assert.AreEqual(1, lEdit.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 23;
    lMessage.LParam := cObjIdClient;
    lEdit.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(64200, lMessage.Result);
    Assert.AreEqual(2, lEdit.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.RealUiaGridCallsRunOnVclMainThread;
const
  cGridName = 'ThreadingGrid';
  cRows = 5;
var
  lBefore: Int64;
  lClient: TThread;
  lForm: TForm;
  lGrid: TStringGrid;
  lGridWindow: HWND;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lName: OleVariant;
  lOffMainCalls: Int64;
  lRows: Integer;
begin
  Assert.IsTrue(CurrentThreadIsSta, 'The test runner must expose its VCL providers from a main STA.');
  TAccessibilityManager.Uninstall;
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.Name := cGridName;
    lGrid.RowCount := cRows;
    lForm.Show;
    lGridWindow := lGrid.Handle;
    Assert.IsTrue(IsWindowVisible(lForm.Handle), 'The fixture form must be visible to UI Automation.');
    Assert.IsTrue(IsWindowVisible(lGridWindow), 'The fixture grid must be visible to UI Automation.');
    TAccessibilityManager.Install(lForm);

    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    try
      TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
      lBefore := TAccessibilityDiagnostics.ProviderHotspotMetrics.ProviderCallsOffMainThread;
      lClient := StartUiaClient(
        procedure(const aClient: IUnknown)
        var
          lElement: IUnknown;
          lPattern: IUnknown;
        begin
          OleCheck(UiaElementFromHandle(aClient, lGridWindow, lElement));
          Assert.IsNotNull(lElement, 'UI Automation could not resolve the grid HWND.');
          OleCheck(UiaCurrentProperty(lElement, UIA_NamePropertyId, lName));
          OleCheck(UiaCurrentPattern(lElement, UIA_GridPatternId, lPattern));
          Assert.IsNotNull(lPattern, 'The grid must expose the UI Automation Grid pattern.');
          OleCheck(UiaCurrentGridRowCount(lPattern, lRows));
        end);
      JoinUiaClient(lClient);
      lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
      lOffMainCalls := lMetrics.ProviderCallsOffMainThread - lBefore;
      System.Writeln(Format('UIA_GRID_CALLS options=%d property=%d pattern=%d off_main=%d',
        [lMetrics.ProviderGetProviderOptionsCount, lMetrics.ProviderGetPropertyValueCount,
        lMetrics.ProviderGetPatternProviderCount, lOffMainCalls]));
      Assert.AreEqual(cGridName, string(lName));
      Assert.AreEqual(cRows, lRows);
      Assert.IsTrue(lMetrics.ProviderGetProviderOptionsCount > 0, 'No framework provider options calls were observed.');
      Assert.IsTrue(lMetrics.ProviderGetPropertyValueCount > 0, 'No framework property calls were observed.');
      Assert.IsTrue(lMetrics.ProviderGetPatternProviderCount > 0, 'No framework pattern calls were observed.');
      Assert.AreEqual<Int64>(0, lOffMainCalls,
        Format('UI Automation made %d framework provider calls off the main thread.', [lOffMainCalls]));
    finally
      TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    end;
  finally
    TAccessibilityManager.Uninstall;
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallHandlesStringGridMsaaGetObjectForFocusedCell;
const
  cObjIdClient = LPARAM(OBJID_CLIENT);
var
  lForm: TForm;
  lGrid: TStringGrid;
  lMessage: TMessage;
begin
  ResetManager;
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 220);

    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.SetBounds(12, 12, 240, 110);
    lGrid.ColCount := 2;
    lGrid.RowCount := 3;
    lGrid.FixedRows := 1;
    lGrid.Cells[1, 1] := 'Alice';
    lGrid.Cells[1, 2] := 'Contoso';
    lGrid.Col := 1;
    lGrid.Row := 2;
    lForm.ActiveControl := lGrid;
    lGrid.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 29;
    lMessage.LParam := cObjIdClient;
    lGrid.WindowProc(lMessage);

    Assert.AreNotEqual(0, Integer(lMessage.Result), 'StringGrid hook did not return an MSAA result.');
    // LresultFromObject keeps a marshaled reference until a client unmarshals the result; take it back so oleacc
    // releases the grid's accessible object with the form. An in-process ObjectFromLresult returns E_FAIL for this
    // nonzero WM_GETOBJECT wParam and S_OK for 0, so the result is unmarshaled with 0.
    Assert.IsNotNull(AccessibleFromLResult(lMessage.Result, 0));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesFocusedControlHintNotificationOnFocus;
var
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Hint := 'Search demo orders and audit findings';
    lEdit.ShowHint := True;
    lEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    lEdit.Perform(CM_ENTER, 0, 0);

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Search demo orders and audit findings', lApi.LastNotificationText);
    Assert.AreEqual(Integer(lEdit.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
      lApi.LastNotificationProvider))));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesInputFocusEventOnFocus;
var
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Alice';
    lEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    lEdit.Perform(CM_ENTER, 0, 0);

    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual(Integer(lEdit.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
      lApi.LastEventProvider))));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesComboBoxFocusEventOnFocus;
var
  lApi: IManagerTestUiaApi;
  lCombo: TComboBox;
  lForm: TForm;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lCombo := TComboBox.Create(lForm);
    lCombo.Parent := lForm;
    lCombo.Items.Add('Urgent');
    lCombo.ItemIndex := 0;
    lCombo.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    lCombo.Perform(CM_ENTER, 0, 0);

    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual(Integer(lCombo.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
      lApi.LastEventProvider))));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesLabeledEditFocusEventOnFocus;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabeledEdit: TLabeledEdit;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lLabeledEdit := TLabeledEdit.Create(lForm);
    lLabeledEdit.Parent := lForm;
    lLabeledEdit.EditLabel.Caption := 'Reference number';
    lLabeledEdit.Text := 'REF-1042';
    lLabeledEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    lLabeledEdit.Perform(CM_ENTER, 0, 0);

    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual(Integer(lLabeledEdit.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
      lApi.LastEventProvider))));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesFocusedEditTextHintNotificationOnFocus;
var
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.TextHint := 'customer, order, or finding';
    lEdit.ShowHint := True;
    lEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    lEdit.Perform(CM_ENTER, 0, 0);

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('customer, order, or finding', lApi.LastNotificationText);
    Assert.AreEqual(Integer(lEdit.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
      lApi.LastNotificationProvider))));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesInputFocusAnnouncementMatchingMouseOverSurface;
var
  lApi: IManagerTestUiaApi;
  lCombo: TComboBox;
  lComboLabel: TLabel;
  lEdit: TEdit;
  lEditLabel: TLabel;
  lForm: TForm;
  lLabeledEdit: TLabeledEdit;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 240);

    lEditLabel := TLabel.Create(lForm);
    lEditLabel.Caption := 'Customer';
    lEditLabel.Parent := lForm;
    lEditLabel.SetBounds(12, 18, 90, 20);

    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Alice';
    lEdit.Hint := 'Search demo orders and audit findings';
    lEdit.SetBounds(112, 14, 160, 23);
    lEdit.HandleNeeded;

    lComboLabel := TLabel.Create(lForm);
    lComboLabel.Caption := 'Queue';
    lComboLabel.Parent := lForm;
    lComboLabel.SetBounds(12, 58, 90, 20);

    lCombo := TComboBox.Create(lForm);
    lCombo.Parent := lForm;
    lCombo.SetBounds(112, 54, 160, 23);
    lCombo.Items.Add('Urgent');
    lCombo.ItemIndex := 0;
    lCombo.HandleNeeded;

    lLabeledEdit := TLabeledEdit.Create(lForm);
    lLabeledEdit.Parent := lForm;
    lLabeledEdit.EditLabel.Caption := 'Reference number';
    lLabeledEdit.Text := 'REF-1042';
    lLabeledEdit.SetBounds(112, 98, 160, 23);
    lLabeledEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lEdit.Perform(CM_ENTER, 0, 0);
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Customer Alice. Search demo orders and audit findings', lApi.LastNotificationText);

    lCombo.Perform(CM_ENTER, 0, 0);
    Assert.AreEqual(2, lApi.NotificationCalls);
    Assert.AreEqual('Queue Urgent', lApi.LastNotificationText);

    lLabeledEdit.Perform(CM_ENTER, 0, 0);
    Assert.AreEqual(3, lApi.NotificationCalls);
    Assert.AreEqual('Reference number REF-1042', lApi.LastNotificationText);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallSkipsDuplicateFocusAnnouncementBuildForPairedFocusMessages;
var
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lEditLabel: TLabel;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 140);

    lEditLabel := TLabel.Create(lForm);
    lEditLabel.Caption := 'Customer';
    lEditLabel.Parent := lForm;
    lEditLabel.SetBounds(12, 18, 90, 20);

    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Alice';
    lEdit.Hint := 'Search demo orders and audit findings';
    lEdit.SetBounds(112, 14, 160, 23);
    lEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lEdit.Perform(CM_ENTER, 0, 0);
    lEdit.Perform(WM_SETFOCUS, 0, 0);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Customer Alice. Search demo orders and audit findings', lApi.LastNotificationText);
    Assert.AreEqual(1, lMetrics.ProviderFocusAnnouncementTextCount,
      'Paired focus messages should not rebuild the same speech text after the first notification was cached.');
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallFocusAnnouncementUsesInProcessProviderProperties;
var
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lEditLabel: TLabel;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 140);

    lEditLabel := TLabel.Create(lForm);
    lEditLabel.Caption := 'Customer';
    lEditLabel.Parent := lForm;
    lEditLabel.SetBounds(12, 18, 90, 20);

    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Alice';
    lEdit.Hint := 'Search demo orders and audit findings';
    lEdit.SetBounds(112, 14, 160, 23);
    lEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lEdit.Perform(CM_ENTER, 0, 0);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Customer Alice. Search demo orders and audit findings', lApi.LastNotificationText);
    Assert.AreEqual(1, lMetrics.ProviderFocusAnnouncementTextCount);
    Assert.AreEqual(1, lMetrics.ProviderFocusAnnouncementDetailProbeCount,
      'Focus speech should read provider speech properties through one in-process batch.');
    Assert.AreEqual(0, lMetrics.ProviderGetPropertyValueCount,
      'Focus speech should read our in-process provider properties directly.');
    Assert.AreEqual(0, lMetrics.ProviderGetPatternProviderCount,
      'Focus speech should read our in-process provider patterns directly.');
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesInputMsaaFocusWinEventWithDefaultApi;
var
  lEdit: TEdit;
  lForm: TForm;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lEdit.Text := 'Alice';
    lEdit.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    lEdit.Perform(CM_ENTER, 0, 0);

    Assert.AreEqual(1, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_FOCUS, lWinEvents.LastEvent);
    Assert.AreEqual(lEdit.Handle, lWinEvents.LastHwnd);
    Assert.AreEqual(Cardinal($FFFFFFFC), lWinEvents.LastObjectId);
    Assert.AreEqual(Cardinal(CHILDID_SELF), lWinEvents.LastChildId);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesPageControlTabHoverNotification;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lTabOrders: TTabSheet;
  lTabRect: TRect;
  lTabTms: TTabSheet;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 360, 200);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'Orders';
    lTabOrders.PageControl := lPageControl;

    lTabTms := TTabSheet.Create(lForm);
    lTabTms.Caption := 'TMS grid';
    lTabTms.PageControl := lPageControl;

    lPageControl.ActivePage := lTabOrders;
    lPageControl.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    lTabRect := lPageControl.TabRect(lTabTms.TabIndex);
    lPoint := lTabRect.CenterPoint;
    lPageControl.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('TMS grid', lApi.LastNotificationText);
    Assert.AreEqual('TMS grid', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesPageControlTabHoverNotificationFromFormMouseMove;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lFormPoint: TPoint;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lTabOrders: TTabSheet;
  lTabRect: TRect;
  lTabTms: TTabSheet;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 360, 200);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'Orders';
    lTabOrders.PageControl := lPageControl;

    lTabTms := TTabSheet.Create(lForm);
    lTabTms.Caption := 'TMS grid';
    lTabTms.PageControl := lPageControl;

    lPageControl.ActivePage := lTabOrders;
    lForm.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    lTabRect := lPageControl.TabRect(lTabTms.TabIndex);
    lPoint := lPageControl.ClientToScreen(lTabRect.CenterPoint);
    lFormPoint := lForm.ScreenToClient(lPoint);
    lForm.Perform(WM_MOUSEMOVE, 0, PointToLParam(lFormPoint));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('TMS grid', lApi.LastNotificationText);
    Assert.AreEqual('TMS grid', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallSkipsPageControlHoverHitTestingWhenNoUiaClients;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lTabOrders: TTabSheet;
  lTabRect: TRect;
  lTabTms: TTabSheet;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(False);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 360, 200);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'Orders';
    lTabOrders.PageControl := lPageControl;

    lTabTms := TTabSheet.Create(lForm);
    lTabTms.Caption := 'TMS grid';
    lTabTms.PageControl := lPageControl;

    lPageControl.ActivePage := lTabOrders;
    lPageControl.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lTabRect := lPageControl.TabRect(lTabTms.TabIndex);
    lPoint := lTabRect.CenterPoint;
    lPageControl.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    Assert.AreEqual(0, lApi.EventCalls);
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(0, lMetrics.ProviderRootElementProviderFromPointCount,
      'Hover should skip provider hit-testing when no UIA clients are listening.');
    Assert.AreEqual(0, lMetrics.ProviderEventBatchCount,
      'Silent hover should not open provider event batches when no UIA clients are listening.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesActiveTabSheetLabelHoverNotification;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
  lLabel: TLabel;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lTabOrders: TTabSheet;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 460, 320);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 400, 250);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'TStringGrid rows';
    lTabOrders.PageControl := lPageControl;

    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'TStringGrid row-select keyboard demo';
    lLabel.Parent := lTabOrders;
    lLabel.SetBounds(24, 24, 260, 24);

    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lTabOrders;
    lGrid.SetBounds(24, 58, 300, 130);
    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lGrid.Cells[1, 1] := 'Contoso';
    lGrid.HandleNeeded;

    lPageControl.ActivePage := lTabOrders;
    lForm.HandleNeeded;
    lTabOrders.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    lPoint := lTabOrders.ScreenToClient(ControlScreenCenter(lLabel));
    lTabOrders.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('TStringGrid row-select keyboard demo', lApi.LastNotificationText);
    Assert.AreEqual('TStringGrid row-select keyboard demo',
      ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider), UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesActiveTabSheetPanelLabelHoverNotification;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
  lHeaderPanel: TPanel;
  lLabel: TLabel;
  lPageControl: TPageControl;
  lPoint: TPoint;
  lTabOrders: TTabSheet;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 460, 320);

    lPageControl := TPageControl.Create(lForm);
    lPageControl.Parent := lForm;
    lPageControl.SetBounds(12, 12, 400, 250);

    lTabOrders := TTabSheet.Create(lForm);
    lTabOrders.Caption := 'TStringGrid rows';
    lTabOrders.PageControl := lPageControl;

    lHeaderPanel := TPanel.Create(lForm);
    lHeaderPanel.Parent := lTabOrders;
    lHeaderPanel.SetBounds(16, 16, 340, 42);
    lHeaderPanel.Caption := '';
    lHeaderPanel.BevelOuter := bvNone;

    lLabel := TLabel.Create(lForm);
    lLabel.Caption := 'TStringGrid row-select keyboard demo';
    lLabel.Parent := lHeaderPanel;
    lLabel.SetBounds(8, 8, 260, 24);

    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lTabOrders;
    lGrid.SetBounds(24, 70, 300, 130);
    lGrid.ColCount := 2;
    lGrid.RowCount := 2;
    lGrid.Cells[1, 1] := 'Contoso';
    lGrid.HandleNeeded;

    lPageControl.ActivePage := lTabOrders;
    lForm.HandleNeeded;
    lHeaderPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    lPoint := lHeaderPanel.ScreenToClient(ControlScreenCenter(lLabel));
    lHeaderPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('TStringGrid row-select keyboard demo', lApi.LastNotificationText);
    Assert.AreEqual('TStringGrid row-select keyboard demo',
      ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider), UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesMemoListBoxAndStatusBarHoverNotifications;
var
  lApi: IManagerTestUiaApi;
  lCharIndex: LRESULT;
  lForm: TForm;
  lHit: IRawElementProviderFragment;
  lItemRect: TRect;
  lLinePoint: TPoint;
  lListBox: TListBox;
  lMemo: TMemo;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lMouseParam: LPARAM;
  lPoint: TPoint;
  lPattern: IUnknown;
  lProviderName: string;
  lReadOnly: BOOL;
  lRootProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lMemoProvider: IRawElementProviderSimple;
  lMemoRoot: IRawElementProviderFragmentRoot;
  lValue: WideString;
  lValueProvider: IValueProvider;
  lStatusBar: TStatusBar;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 460, 260);

    lMemo := TMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.ScrollBars := ssNone;
    lMemo.WordWrap := False;
    lMemo.SetBounds(12, 12, 220, 80);
    lMemo.Lines.Text := 'First memo line' + sLineBreak + 'Second memo line';
    lMemo.HandleNeeded;

    lListBox := TListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.SetBounds(250, 12, 160, 80);
    lListBox.Items.Add('Queued order');
    lListBox.Items.Add('Audit warning');
    lListBox.Items.Add('Completed action');
    lListBox.HandleNeeded;

    lStatusBar := TStatusBar.Create(lForm);
    lStatusBar.Parent := lForm;
    lStatusBar.SimplePanel := True;
    lStatusBar.SimpleText := 'Ready. High severity checks: 4';
    lStatusBar.SetBounds(0, 210, 460, 24);
    lStatusBar.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lCharIndex := lMemo.Perform(EM_LINEINDEX, 1, 0);
    lLinePoint := PointFromMessageResult(lMemo.Perform(EM_POSFROMCHAR, lCharIndex, 0));
    lPoint := lMemo.ClientToScreen(lLinePoint + Point(4, 2));
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lMemo, lMemoProvider));
    Assert.IsTrue(Supports(lMemoProvider, IRawElementProviderFragmentRoot, lMemoRoot));
    Assert.AreEqual<HRESULT>(S_OK, lMemoRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit));
    Assert.IsTrue(lHit <> nil);
    Assert.AreEqual('Second memo line', ProviderStringProperty(lHit, UIA_NamePropertyId));
    Assert.AreEqual('TMemoLine', ProviderStringProperty(lHit, UIA_ClassNamePropertyId));
    Assert.AreEqual<LRESULT>(0, SendMessage(lMemo.Handle, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));

    lMouseParam := PointToMouseLParam(lLinePoint + Point(4, 2));
    lMemo.Perform(WM_MOUSEMOVE, 0, lMouseParam);
    Assert.IsTrue(lApi.NotificationCalls = 1, 'Memo hover notification count mismatch.');
    Assert.AreEqual('Second memo line', lApi.LastNotificationText);
    lProviderName := ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider), UIA_NamePropertyId);
    Assert.AreEqual('Second memo line', lProviderName);

    lItemRect := lListBox.ItemRect(2);
    lPoint := lItemRect.CenterPoint;
    lMouseParam := PointToLParam(lPoint);
    lListBox.Perform(WM_MOUSEMOVE, 0, lMouseParam);
    Assert.IsTrue(lApi.NotificationCalls = 2, 'Listbox hover notification count mismatch.');
    Assert.AreEqual('Completed action', lApi.LastNotificationText);
    lProviderName := ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider), UIA_NamePropertyId);
    Assert.AreEqual('Completed action', lProviderName);

    lMouseParam := PointToLParam(Point(8, 8));
    lStatusBar.Perform(WM_MOUSEMOVE, 0, lMouseParam);
    Assert.IsTrue(lApi.NotificationCalls = 3, 'Statusbar hover notification count mismatch.');
    Assert.AreEqual('Ready. High severity checks: 4', lApi.LastNotificationText);
    lProviderName := ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider), UIA_NamePropertyId);
    Assert.AreEqual('Ready. High severity checks: 4', lProviderName);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.ProviderGetBoundingRectangleCount,
      'Virtual hover cache bounds should use direct provider geometry, not UIA bounding rectangle callbacks.');

    Assert.AreEqual<HRESULT>(S_OK, lMemoProvider.GetPatternProvider(UIA_ValuePatternId, lPattern));
    Assert.IsTrue(Supports(lPattern, IValueProvider, lValueProvider));
    Assert.AreEqual<HRESULT>(S_OK, lValueProvider.Get_Value(lValue));
    Assert.AreEqual('First memo line' + sLineBreak + 'Second memo line', string(lValue));
    lMemo.ReadOnly := True;
    Assert.AreEqual<HRESULT>(S_OK, lValueProvider.Get_IsReadOnly(lReadOnly));
    Assert.IsTrue(lReadOnly);
    lMemo.ReadOnly := False;
    Assert.AreEqual<HRESULT>(S_OK, lValueProvider.SetValue('Updated memo'));
    Assert.AreEqual('Updated memo', lMemo.Text);
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallCachesRepeatedLeafHoverHitTesting;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lMouseParam: LPARAM;
  lNextLabel: TLabel;
  lNextMouseParam: LPARAM;
  lPoint: TPoint;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := 'Audit warning';
    lLabel.SetBounds(20, 20, 180, 24);

    lNextLabel := TLabel.Create(lForm);
    lNextLabel.Parent := lForm;
    lNextLabel.Caption := 'Completed action';
    lNextLabel.SetBounds(20, 60, 180, 24);

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lApi.ResetClientsAreListeningCalls;

    lPoint := lForm.ScreenToClient(ControlScreenCenter(lLabel));
    lMouseParam := PointToLParam(lPoint);
    lForm.Perform(WM_MOUSEMOVE, 0, lMouseParam);
    lForm.Perform(WM_MOUSEMOVE, 0, lMouseParam);
    lForm.Perform(WM_MOUSEMOVE, 0, lMouseParam);
    lForm.Perform(WM_MOUSEMOVE, 0, lMouseParam);

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Audit warning', lApi.LastNotificationText);

    lPoint := lForm.ScreenToClient(ControlScreenCenter(lNextLabel));
    lNextMouseParam := PointToLParam(lPoint);
    lForm.Perform(WM_MOUSEMOVE, 0, lNextMouseParam);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    Assert.AreEqual(2, lApi.NotificationCalls);
    Assert.AreEqual('Completed action', lApi.LastNotificationText);
    Assert.AreEqual(2, lApi.ClientsAreListeningCalls,
      'Repeated form-level hover should probe UIA client-listening state only for actual hover announcements.');
    Assert.IsTrue(lMetrics.ProviderRootElementProviderFromPointCount <= 2,
      Format('Repeated hover should not re-hit-test the same leaf provider; root hit tests=%d.',
      [lMetrics.ProviderRootElementProviderFromPointCount]));
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallCachesRepeatedBlankPanelHoverResolution;
const
  cMoveCount = 100;
var
  i: Integer;
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lPanel: TPanel;
  lPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := '';
    lPanel.SetBounds(20, 20, 300, 120);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.Caption := 'Completed action';
    lLabel.SetBounds(170, 46, 110, 24);

    lForm.Show;
    lPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lPanel.Update;
    lApi.ResetClientsAreListeningCalls;

    for i := 0 to Pred(cMoveCount) do
    begin
      lPoint := Point(8 + (i mod 20), 8 + ((i div 20) mod 4));
      lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    end;

    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls,
      Format('%d moves in one blank panel region must perform one hover resolution.', [cMoveCount]));

    lPoint := Point(lLabel.Left + (lLabel.Width div 2), lLabel.Top + (lLabel.Height div 2));
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Completed action', lApi.LastNotificationText);
    Assert.AreEqual(2, lApi.ClientsAreListeningCalls,
      'Crossing into a named control must resolve and raise hover semantics immediately.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallCachesRepeatedBlankFormHoverResolution;
const
  cMoveCount = 100;
var
  i: Integer;
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := 'Form action';
    lLabel.SetBounds(220, 80, 100, 24);

    lForm.Show;
    TAccessibilityManager.Install(lForm);
    lForm.Update;
    lApi.ResetClientsAreListeningCalls;

    for i := 0 to Pred(cMoveCount) do
    begin
      lPoint := Point(8 + (i mod 20), 8 + ((i div 20) mod 4));
      lForm.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    end;

    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls,
      Format('%d moves in one blank form region must perform one hover resolution.', [cMoveCount]));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallCachesRepeatedBlankGroupBoxHoverResolution;
const
  cMoveCount = 100;
var
  i: Integer;
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGroupBox: TGroupBox;
  lLabel: TLabel;
  lPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lGroupBox := TGroupBox.Create(lForm);
    lGroupBox.Parent := lForm;
    lGroupBox.Caption := '';
    lGroupBox.SetBounds(20, 20, 300, 120);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lGroupBox;
    lLabel.Caption := 'Group action';
    lLabel.SetBounds(170, 46, 110, 24);

    lForm.Show;
    lGroupBox.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lGroupBox.Update;
    lApi.ResetClientsAreListeningCalls;

    for i := 0 to Pred(cMoveCount) do
    begin
      lPoint := Point(8 + (i mod 20), 8 + ((i div 20) mod 4));
      lGroupBox.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    end;

    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls,
      Format('%d moves in one blank group-box region must perform one hover resolution.', [cMoveCount]));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallDoesNotCacheBlankHoverAcrossUnprovenVirtualChildren;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lPanel: TPanel;
  lRegistry: IAccessibilityAdapterRegistry;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
  lRegistry.RegisterAdapter(TPanel, TVirtualHoverPanelAdapter.Create);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := '';
    lPanel.SetBounds(20, 20, 300, 120);

    lForm.Show;
    lPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm, lRegistry);
    lPanel.Update;
    lApi.ResetClientsAreListeningCalls;

    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(200, 80)));
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls);

    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(20, 20)));

    Assert.AreEqual(2, lApi.ClientsAreListeningCalls,
      'A provider without a VCL-complete hover capability must resolve each point.');
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Virtual action', lApi.LastNotificationText);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallKeepsBlankHoverCachedAcrossRepaint;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lPanel: TPanel;
  lPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := '';
    lPanel.SetBounds(20, 20, 300, 120);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.Caption := 'Stable action';
    lLabel.SetBounds(170, 46, 110, 24);

    lForm.Show;
    lPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lPanel.Update;
    lApi.ResetClientsAreListeningCalls;

    lPoint := Point(12, 12);
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls);

    lPanel.Perform(WM_PAINT, 0, 0);
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    lPanel.Perform(CM_INVALIDATE, 0, 0);
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(1, lApi.ClientsAreListeningCalls,
      'Pure paint and invalidate messages must preserve a stable blank-region hover miss.');
    Assert.AreEqual(0, lApi.NotificationCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallKeepsSuccessfulHoverCachedAcrossRepaint;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lPanel: TPanel;
  lPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := '';
    lPanel.SetBounds(20, 20, 300, 120);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.Caption := 'Stable action';
    lLabel.SetBounds(20, 20, 110, 24);

    lForm.Show;
    lPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lPanel.Update;

    lPoint := Point(lLabel.Left + (lLabel.Width div 2), lLabel.Top + (lLabel.Height div 2));
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    Assert.AreEqual(1, lApi.NotificationCalls);

    lPanel.Perform(WM_PAINT, 0, 0);
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(1, lApi.NotificationCalls,
      'A purely visual repaint must not duplicate the successful hover announcement.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallInvalidatesBlankPanelHoverCacheAfterChildGeometryChange;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lPanel: TPanel;
  lPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := '';
    lPanel.SetBounds(20, 20, 300, 120);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.Caption := 'Moved action';
    lLabel.SetBounds(170, 46, 110, 24);

    lForm.Show;
    lPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lPanel.Update;
    lApi.ResetClientsAreListeningCalls;

    lPoint := Point(12, 12);
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls);
    Assert.AreEqual(0, lApi.NotificationCalls);

    lLabel.SetBounds(4, 4, 110, 24);
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(2, lApi.ClientsAreListeningCalls,
      'Moving a child into a cached blank region must invalidate the hover miss.');
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Moved action', lApi.LastNotificationText);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallInvalidatesBlankPanelHoverCacheAfterAncestorMove;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lPanel: TPanel;
  lPoint: TPoint;
  lScreenPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(300, 100, 360, 180);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := '';
    lPanel.SetBounds(20, 20, 300, 120);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.Caption := 'Moved ancestor action';
    lLabel.SetBounds(170, 46, 110, 24);

    lForm.Show;
    lPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lPanel.Update;
    lApi.ResetClientsAreListeningCalls;

    lPoint := Point(12, 12);
    lScreenPoint := lPanel.ClientToScreen(lPoint);
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls);
    Assert.AreEqual(0, lApi.NotificationCalls);

    Assert.IsTrue(SetWindowPos(lForm.Handle, 0,
      lForm.Left - (lLabel.Left + (lLabel.Width div 2) - lPoint.X),
      lForm.Top - (lLabel.Top + (lLabel.Height div 2) - lPoint.Y), 0, 0,
      SWP_NOACTIVATE or SWP_NOREDRAW or SWP_NOSIZE or SWP_NOZORDER));
    lPoint := lPanel.ScreenToClient(lScreenPoint);
    Assert.IsTrue(PtInRect(lLabel.BoundsRect, lPoint),
      'The ancestor move must place the label beneath the stationary screen point.');

    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(2, lApi.ClientsAreListeningCalls,
      'An ancestor move must invalidate a cached blank region expressed in screen coordinates.');
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Moved ancestor action', lApi.LastNotificationText);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallInvalidatesBlankPanelHoverCacheAfterSiblingFocusChange;
var
  lApi: IManagerTestUiaApi;
  lFirstEdit: TEdit;
  lForm: TForm;
  lPanel: TPanel;
  lPoint: TPoint;
  lSecondEdit: TEdit;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := '';
    lPanel.SetBounds(20, 20, 300, 120);

    lFirstEdit := TEdit.Create(lForm);
    lFirstEdit.Parent := lPanel;
    lFirstEdit.SetBounds(150, 12, 120, 24);

    lSecondEdit := TEdit.Create(lForm);
    lSecondEdit.Parent := lPanel;
    lSecondEdit.SetBounds(150, 54, 120, 24);

    lForm.Show;
    lPanel.HandleNeeded;
    lFirstEdit.HandleNeeded;
    lSecondEdit.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lPanel.Update;
    lFirstEdit.SetFocus;
    Assert.IsTrue(lFirstEdit.Focused);
    lApi.ResetClientsAreListeningCalls;

    lPoint := Point(12, 12);
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls);

    lSecondEdit.SetFocus;
    Assert.IsTrue(lSecondEdit.Focused);
    lApi.ResetClientsAreListeningCalls;
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(1, lApi.ClientsAreListeningCalls,
      'A real sibling focus transition must invalidate the parent panel hover miss.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallInvalidatesBlankPanelHoverCacheAfterSemanticChanges;
var
  lAnchorLabel: TLabel;
  lApi: IManagerTestUiaApi;
  lExtraLabel: TLabel;
  lForm: TForm;
  lPanel: TPanel;
  lPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := '';
    lPanel.SetBounds(20, 20, 300, 120);

    lAnchorLabel := TLabel.Create(lForm);
    lAnchorLabel.Parent := lPanel;
    lAnchorLabel.Caption := 'Anchor action';
    lAnchorLabel.SetBounds(170, 46, 110, 24);

    lForm.Show;
    lPanel.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lPanel.Update;
    lApi.ResetClientsAreListeningCalls;

    lPoint := Point(12, 12);
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls);

    lExtraLabel := TLabel.Create(lForm);
    lExtraLabel.Visible := False;
    lExtraLabel.Parent := lPanel;
    AssertBlankHoverReResolved(lPanel, lApi, lPoint,
      'A control-tree change must invalidate the cached hover miss.');

    lPanel.SetBounds(lPanel.Left, lPanel.Top, lPanel.Width + 1, lPanel.Height);
    AssertBlankHoverReResolved(lPanel, lApi, lPoint,
      'A direct geometry change must invalidate the cached hover miss.');

    lPanel.Perform(CM_ENTER, 0, 0);
    AssertBlankHoverReResolved(lPanel, lApi, lPoint,
      'A focus change must invalidate the cached hover miss.');

    lPanel.Perform(CM_CHANGED, 0, 0);
    AssertBlankHoverReResolved(lPanel, lApi, lPoint,
      'A state change must invalidate the cached hover miss.');
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.UninstallPassivatesPopulatedBlankPanelHoverSnapshot;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lOriginalWindowProc: TWndMethod;
  lPanel: TPanel;
  lProbe: TWindowProcProbe;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  lOriginalWindowProc := nil;
  lPanel := nil;
  lProbe := TWindowProcProbe.Create;
  try
    lForm.SetBounds(100, 100, 360, 180);

    lPanel := TPanel.Create(lForm);
    lPanel.Parent := lForm;
    lPanel.Caption := '';
    lPanel.SetBounds(20, 20, 300, 120);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lPanel;
    lLabel.Caption := 'Retained action';
    lLabel.SetBounds(170, 46, 110, 24);

    lForm.Show;
    lPanel.HandleNeeded;
    lOriginalWindowProc := lPanel.WindowProc;
    TAccessibilityManager.Install(lForm);
    lPanel.Update;
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(12, 12)));
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls);

    lProbe.Prior := lPanel.WindowProc;
    lPanel.WindowProc := lProbe.WindowProc;
    TAccessibilityManager.Uninstall;
    lPanel.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(12, 12)));

    Assert.IsTrue(lProbe.Calls > 0);
    Assert.AreEqual(0, lApi.NotificationCalls,
      'A passivated hook with a populated miss snapshot must not call UIA after uninstall.');
  finally
    if Assigned(lOriginalWindowProc) then
    begin
      lPanel.WindowProc := lOriginalWindowProc;
    end;
    lForm.Free;
    ResetManager;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallHoverUsesVclLookupForSimpleLeafProviders;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lMouseParam: LPARAM;
  lNextLabel: TLabel;
  lPoint: TPoint;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := 'Audit warning';
    lLabel.SetBounds(20, 20, 180, 24);

    lNextLabel := TLabel.Create(lForm);
    lNextLabel.Parent := lForm;
    lNextLabel.Caption := 'Completed action';
    lNextLabel.SetBounds(20, 60, 180, 24);

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lPoint := lForm.ScreenToClient(ControlScreenCenter(lLabel));
    lMouseParam := PointToLParam(lPoint);
    lForm.Perform(WM_MOUSEMOVE, 0, lMouseParam);

    lPoint := lForm.ScreenToClient(ControlScreenCenter(lNextLabel));
    lMouseParam := PointToLParam(lPoint);
    lForm.Perform(WM_MOUSEMOVE, 0, lMouseParam);

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(2, lApi.NotificationCalls);
    Assert.AreEqual('Completed action', lApi.LastNotificationText);
    Assert.AreEqual(0, lMetrics.ProviderRootElementProviderFromPointCount,
      'Simple leaf hover should use the VCL control-provider lookup instead of root provider hit testing.');
    Assert.AreEqual(0, lMetrics.ProviderNavigateCount,
      'Simple leaf hover should use VCL geometry for cache bounds, not provider child navigation.');
    Assert.AreEqual(0, lMetrics.ProviderGetBoundingRectangleCount,
      'Simple leaf hover should use VCL geometry for cache bounds, not provider bounding-rectangle callbacks.');
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesWindowedButtonHoverNotificationAndKeepsCheckBoxNative;
var
  lApi: IManagerTestUiaApi;
  lButton: TButton;
  lCheckBox: TCheckBox;
  lForm: TForm;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Caption := '&Apply Filters';
    lButton.Hint := 'Apply the selected filters';
    lButton.SetBounds(24, 24, 140, 34);
    lButton.HandleNeeded;

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Parent := lForm;
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Hint := 'Includes archived rows in the demo grids';
    lCheckBox.Checked := True;
    lCheckBox.SetBounds(24, 76, 220, 24);
    lCheckBox.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lButton.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lButton.Width div 2, lButton.Height div 2)));
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Apply Filters. Apply the selected filters', lApi.LastNotificationText);
    Assert.AreEqual('Apply Filters', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));

    lCheckBox.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lCheckBox.Width div 2, lCheckBox.Height div 2)));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesGroupBoxHoverAndRadioGroupItemHoverProviders;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGroupBox: TGroupBox;
  lPoint: TPoint;
  lRadioGroup: TRadioGroup;
  lRadioOne: TRadioButton;
  lRadioTwo: TRadioButton;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 420, 260);

    lGroupBox := TGroupBox.Create(lForm);
    lGroupBox.Parent := lForm;
    lGroupBox.Caption := 'View mode';
    lGroupBox.Hint := 'Choose how the demo presents detail density';
    lGroupBox.SetBounds(24, 24, 220, 86);
    lGroupBox.HandleNeeded;

    lRadioOne := TRadioButton.Create(lForm);
    lRadioOne.Parent := lGroupBox;
    lRadioOne.Caption := 'Compact';
    lRadioOne.Checked := True;
    lRadioOne.SetBounds(12, 28, 120, 22);
    lRadioOne.HandleNeeded;

    lRadioTwo := TRadioButton.Create(lForm);
    lRadioTwo.Parent := lGroupBox;
    lRadioTwo.Caption := 'Detailed';
    lRadioTwo.SetBounds(12, 54, 120, 22);
    lRadioTwo.HandleNeeded;

    lRadioGroup := TRadioGroup.Create(lForm);
    lRadioGroup.Parent := lForm;
    lRadioGroup.Caption := 'Density';
    lRadioGroup.Hint := 'TRadioGroup sample for role comparison';
    lRadioGroup.Items.Add('Comfortable');
    lRadioGroup.Items.Add('Compact density');
    lRadioGroup.ItemIndex := 0;
    lRadioGroup.SetBounds(24, 128, 220, 82);
    lRadioGroup.HandleNeeded;
    lRadioGroup.Buttons[0].HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lGroupBox.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(8, 8)));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('View mode. Choose how the demo presents detail density', lApi.LastNotificationText);
    Assert.AreEqual('View mode', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('View mode', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));

    lPoint := Point(8, 8);
    lRadioGroup.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(2, lApi.NotificationCalls);
    Assert.AreEqual('Density. TRadioGroup sample for role comparison', lApi.LastNotificationText);
    Assert.AreEqual('Density', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(2, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Density', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.DemoFormInstallRaisesViewModeGroupHoverFromGroupWindow;
var
  lApi: IManagerTestUiaApi;
  lForm: TAccessibilityDemoMainForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TAccessibilityDemoMainForm.Create(nil);
  try
    lForm.HandleNeeded;
    lForm.grpViewMode.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lForm.grpViewMode.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(8, 8)));

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    AssertInteractionFanout(lMetrics, 'view mode group hover', Fanout(1, 0, 0, 0, 1, 0, 0));
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('View mode. Choose how the demo presents detail density', lApi.LastNotificationText);
    Assert.AreEqual('View mode', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('View mode', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.DemoFormInstallRaisesDensityGroupHoverFromGroupWindow;
var
  lApi: IManagerTestUiaApi;
  lForm: TAccessibilityDemoMainForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TAccessibilityDemoMainForm.Create(nil);
  try
    lForm.HandleNeeded;
    lForm.radioGroupDensity.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lForm.radioGroupDensity.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(8, 8)));

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    AssertInteractionFanout(lMetrics, 'density group hover', Fanout(1, 0, 0, 0, 1, 0, 0));
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Density. TRadioGroup sample for role comparison', lApi.LastNotificationText);
    Assert.AreEqual('Density', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Density', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.DemoFormInstallReturnsGroupProvidersFromGroupWindows;
var
  lApi: IManagerTestUiaApi;
  lForm: TAccessibilityDemoMainForm;
  lMessage: TMessage;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TAccessibilityDemoMainForm.Create(nil);
  try
    lForm.HandleNeeded;
    lForm.grpViewMode.HandleNeeded;
    lForm.radioGroupDensity.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 7;
    lMessage.LParam := UiaRootObjectId;
    lForm.grpViewMode.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.AreEqual(1, lApi.ReturnCalls);
    Assert.AreEqual(lForm.grpViewMode.Handle, lApi.LastHwnd);
    Assert.AreEqual('View mode', ProviderStringProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(UIA_GroupControlTypeId, ProviderIntProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_ControlTypePropertyId));

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 8;
    lMessage.LParam := UiaRootObjectId;
    lForm.radioGroupDensity.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.AreEqual(2, lApi.ReturnCalls);
    Assert.AreEqual(lForm.radioGroupDensity.Handle, lApi.LastHwnd);
    Assert.AreEqual('Density', ProviderStringProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(UIA_GroupControlTypeId, ProviderIntProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_ControlTypePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesGroupBoxHoverFromNonClientMouseMove;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGroupBox: TGroupBox;
  lPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lGroupBox := TGroupBox.Create(lForm);
    lGroupBox.Parent := lForm;
    lGroupBox.Caption := 'View mode';
    lGroupBox.Hint := 'Choose how the demo presents detail density';
    lGroupBox.SetBounds(24, 24, 220, 86);
    lGroupBox.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lPoint := lGroupBox.ClientToScreen(Point(8, 8));
    lGroupBox.Perform(WM_NCMOUSEMOVE, HTCAPTION, PointToLParam(lPoint));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('View mode. Choose how the demo presents detail density', lApi.LastNotificationText);
    Assert.AreEqual('View mode', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('View mode', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallIgnoresFormNonClientHoverWithoutRangeCheck;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lPoint: TPoint;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);
    lForm.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lPoint := lForm.ClientToScreen(Point(lForm.ClientWidth - 8, -8));
    lForm.Perform(WM_NCMOUSEMOVE, HTCLOSE, PointToMouseLParam(lPoint));

    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(0, lApi.EventCalls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesRadioGroupItemHoverFromButtonWindow;
var
  lApi: IManagerTestUiaApi;
  lButton: TRadioButton;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lRadioGroup: TRadioGroup;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lRadioGroup := TRadioGroup.Create(lForm);
    lRadioGroup.Parent := lForm;
    lRadioGroup.Caption := 'Density';
    lRadioGroup.Hint := 'TRadioGroup sample for role comparison';
    lRadioGroup.Items.Add('Comfortable');
    lRadioGroup.Items.Add('Compact density');
    lRadioGroup.ItemIndex := 0;
    lRadioGroup.SetBounds(24, 24, 220, 82);
    lRadioGroup.HandleNeeded;
    lRadioGroup.Buttons[0].HandleNeeded;
    lButton := lRadioGroup.Buttons[0];

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lButton.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lButton.Width div 2, lButton.Height div 2)));

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    AssertInteractionFanout(lMetrics, 'TRadioGroup item hover', Fanout(1, 0, 0, 0, 1, 1, 1));
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Comfortable', lApi.LastNotificationText);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesRadioGroupItemFocusNotificationFromButtonWindow;
var
  lApi: IManagerTestUiaApi;
  lButton: TRadioButton;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lRadioGroup: TRadioGroup;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lRadioGroup := TRadioGroup.Create(lForm);
    lRadioGroup.Parent := lForm;
    lRadioGroup.Caption := 'Density';
    lRadioGroup.Hint := 'TRadioGroup sample for role comparison';
    lRadioGroup.Items.Add('Comfortable');
    lRadioGroup.Items.Add('Compact density');
    lRadioGroup.ItemIndex := 0;
    lRadioGroup.SetBounds(24, 24, 220, 82);
    lRadioGroup.HandleNeeded;
    lRadioGroup.Buttons[0].HandleNeeded;
    lButton := lRadioGroup.Buttons[0];

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lButton.Perform(CM_ENTER, 0, 0);

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    AssertInteractionFanout(lMetrics, 'TRadioGroup item focus', Fanout(1, 0, 0, 0, 1, 1, 1));
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Comfortable', lApi.LastNotificationText);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesGroupedRadioButtonFocusNotificationWithFrameworkProvider;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGroupBox: TGroupBox;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lRadioButton: TRadioButton;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lGroupBox := TGroupBox.Create(lForm);
    lGroupBox.Parent := lForm;
    lGroupBox.Caption := 'View mode';
    lGroupBox.SetBounds(24, 24, 220, 86);
    lGroupBox.HandleNeeded;

    lRadioButton := TRadioButton.Create(lForm);
    lRadioButton.Parent := lGroupBox;
    lRadioButton.Caption := 'Compact';
    lRadioButton.Hint := 'Use the compact view mode';
    lRadioButton.Checked := True;
    lRadioButton.SetBounds(12, 28, 120, 22);
    lRadioButton.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lRadioButton.Perform(CM_ENTER, 0, 0);

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    AssertInteractionFanout(lMetrics, 'grouped radio focus', Fanout(1, 0, 0, 0, 1, 1, 1));
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Compact. Use the compact view mode', lApi.LastNotificationText);
    Assert.AreEqual('Compact', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Compact', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(2, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_STATECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lRadioButton.Handle, lWinEvents.LastHwnd);
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesGroupedRadioButtonSelectionNotificationWithFrameworkProvider;
var
  lApi: IManagerTestUiaApi;
  lFirstRadio: TRadioButton;
  lForm: TForm;
  lGroupBox: TGroupBox;
  lSecondRadio: TRadioButton;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lGroupBox := TGroupBox.Create(lForm);
    lGroupBox.Parent := lForm;
    lGroupBox.Caption := 'View mode';
    lGroupBox.SetBounds(24, 24, 220, 86);
    lGroupBox.HandleNeeded;

    lFirstRadio := TRadioButton.Create(lForm);
    lFirstRadio.Parent := lGroupBox;
    lFirstRadio.Caption := 'Compact';
    lFirstRadio.Checked := True;
    lFirstRadio.SetBounds(12, 28, 120, 22);
    lFirstRadio.HandleNeeded;

    lSecondRadio := TRadioButton.Create(lForm);
    lSecondRadio.Parent := lGroupBox;
    lSecondRadio.Caption := 'Detailed';
    lSecondRadio.Hint := 'Use the detailed view mode';
    lSecondRadio.SetBounds(12, 54, 120, 22);
    lSecondRadio.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lFirstRadio.Perform(CM_ENTER, 0, 0);
    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Compact', lApi.LastNotificationText);

    lSecondRadio.Checked := True;
    lSecondRadio.Perform(CM_ENTER, 0, 0);

    Assert.IsTrue(lSecondRadio.Checked);
    Assert.AreEqual(2, lApi.NotificationCalls);
    Assert.AreEqual('Detailed. Use the detailed view mode', lApi.LastNotificationText);
    Assert.AreEqual('Detailed', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.IsTrue(lApi.EventCalls >= 2);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Detailed', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
    Assert.IsTrue(lWinEvents.Calls > 0);
    Assert.AreEqual(lSecondRadio.Handle, lWinEvents.LastHwnd);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.SupplementalInteractionFanoutMetricsCountGroupedRadioSelection;
var
  lApi: IManagerTestUiaApi;
  lFirstRadio: TRadioButton;
  lForm: TForm;
  lGroupBox: TGroupBox;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lSecondRadio: TRadioButton;
  lWinEventSink: IAccessibilityWinEventSink;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEventSink := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEventSink);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lGroupBox := TGroupBox.Create(lForm);
    lGroupBox.Parent := lForm;
    lGroupBox.Caption := 'View mode';
    lGroupBox.SetBounds(24, 24, 220, 86);

    lFirstRadio := TRadioButton.Create(lForm);
    lFirstRadio.Parent := lGroupBox;
    lFirstRadio.Caption := 'Compact';
    lFirstRadio.Checked := True;
    lFirstRadio.SetBounds(12, 28, 120, 22);

    lSecondRadio := TRadioButton.Create(lForm);
    lSecondRadio.Parent := lGroupBox;
    lSecondRadio.Caption := 'Detailed';
    lSecondRadio.Hint := 'Use the detailed view mode';
    lSecondRadio.SetBounds(12, 54, 120, 22);

    lForm.Show;
    lFirstRadio.HandleNeeded;
    lSecondRadio.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lFirstRadio.SetFocus;
    Application.ProcessMessages;
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lSecondRadio.Perform(BM_CLICK, 0, 0);

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lSecondRadio.Checked);
    // The framework emits one focus WinEvent and two state WinEvents in this click sequence.
    AssertInteractionFanout(lMetrics, 'grouped radio selection', Fanout(1, 1, 0, 1, 1, 1, 2));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesGroupedRadioButtonArrowNavigationNotificationWithFrameworkProvider;
var
  lApi: IManagerTestUiaApi;
  lFirstRadio: TRadioButton;
  lForm: TForm;
  lGroupBox: TGroupBox;
  lHandler: TRadioNavigationTestHandler;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lSecondRadio: TRadioButton;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lHandler := nil;
  lForm := TForm.Create(nil);
  try
    lHandler := TRadioNavigationTestHandler.Create;

    lForm.SetBounds(100, 100, 360, 180);

    lGroupBox := TGroupBox.Create(lForm);
    lGroupBox.Parent := lForm;
    lGroupBox.Caption := 'View mode';
    lGroupBox.SetBounds(24, 24, 220, 86);

    lFirstRadio := TRadioButton.Create(lForm);
    lFirstRadio.Parent := lGroupBox;
    lFirstRadio.Caption := 'Compact';
    lFirstRadio.Checked := True;
    lFirstRadio.SetBounds(12, 28, 120, 22);

    lSecondRadio := TRadioButton.Create(lForm);
    lSecondRadio.Parent := lGroupBox;
    lSecondRadio.Caption := 'Detailed';
    lSecondRadio.Hint := 'Use the detailed view mode';
    lSecondRadio.SetBounds(12, 54, 120, 22);

    lHandler.TargetRadio := lSecondRadio;
    lFirstRadio.OnKeyDown := lHandler.SelectTargetRadio;

    // The hidden form is enough for direct key dispatch to the installed hooks.
    lFirstRadio.HandleNeeded;
    lSecondRadio.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lApi.ResetClientsAreListeningCalls;

    lFirstRadio.Perform(WM_KEYDOWN, VK_DOWN, 0);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    AssertCheckedInteractionFanout(lSecondRadio, lMetrics, 'grouped radio arrow navigation', Fanout(1, 1, 0, 2, 1, 1, 2));
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls,
      'Grouped radio arrow speech should probe UIA client-listening state once for the event burst.');
    Assert.AreEqual(0, lMetrics.ProviderGetPatternProviderCount,
      'Grouped radio state capture should read in-process provider state directly, not call GetPatternProvider.');
    Assert.AreEqual('Detailed. Use the detailed view mode', lApi.LastNotificationText);
    Assert.AreEqual('Detailed', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    lHandler.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallSkipsGroupedRadioSelectionScanWhenNoUiaClients;
var
  lApi: IManagerTestUiaApi;
  lFirstRadio: TCheckedReadProbeRadioButton;
  lForm: TForm;
  lGroupBox: TGroupBox;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lSecondRadio: TCheckedReadProbeRadioButton;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(False);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lGroupBox := TGroupBox.Create(lForm);
    lGroupBox.Parent := lForm;
    lGroupBox.Caption := 'View mode';
    lGroupBox.SetBounds(24, 24, 220, 86);

    lFirstRadio := TCheckedReadProbeRadioButton.Create(lForm);
    lFirstRadio.Parent := lGroupBox;
    lFirstRadio.Caption := 'Compact';
    lFirstRadio.Checked := True;
    lFirstRadio.SetBounds(12, 28, 120, 22);

    lSecondRadio := TCheckedReadProbeRadioButton.Create(lForm);
    lSecondRadio.Parent := lGroupBox;
    lSecondRadio.Caption := 'Detailed';
    lSecondRadio.SetBounds(12, 54, 120, 22);

    lForm.Show;
    lFirstRadio.HandleNeeded;
    lSecondRadio.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    lFirstRadio.SetFocus;
    Application.ProcessMessages;
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    TCheckedReadProbeRadioButton.ResetCheckedReadCount;
    lApi.ResetClientsAreListeningCalls;

    lFirstRadio.Perform(WM_KEYDOWN, VK_DOWN, 0);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Application.ProcessMessages;

    Assert.AreEqual(1, lApi.ClientsAreListeningCalls,
      'Silent grouped radio arrow handling should ask UIA listener state once.');
    Assert.AreEqual(0, lApi.EventCalls);
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(0, lMetrics.ProviderEventBatchCount,
      'Silent grouped radio arrow handling should not open provider event batches.');
    Assert.AreEqual(0, TCheckedReadProbeRadioButton.CheckedReadCount,
      'Silent grouped radio arrow handling should not scan checked radio state for skipped announcements.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesRadioGroupItemArrowNavigationNotificationFromButtonWindow;
var
  lApi: IManagerTestUiaApi;
  lButton: TRadioButton;
  lForm: TForm;
  lHandler: TRadioNavigationTestHandler;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lRadioGroup: TRadioGroup;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lHandler := nil;
  lForm := TForm.Create(nil);
  try
    lHandler := TRadioNavigationTestHandler.Create;

    lForm.SetBounds(100, 100, 360, 180);

    lRadioGroup := TRadioGroup.Create(lForm);
    lRadioGroup.Parent := lForm;
    lRadioGroup.Caption := 'Density';
    lRadioGroup.Items.Add('Comfortable');
    lRadioGroup.Items.Add('Compact density');
    lRadioGroup.ItemIndex := 0;
    lRadioGroup.SetBounds(24, 24, 220, 82);

    lForm.Show;
    lRadioGroup.HandleNeeded;
    lRadioGroup.Buttons[0].HandleNeeded;
    lRadioGroup.Buttons[1].HandleNeeded;
    lButton := lRadioGroup.Buttons[0];
    lHandler.TargetRadioGroup := lRadioGroup;
    lHandler.TargetItemIndex := 1;
    lButton.OnKeyDown := lHandler.SelectTargetRadioGroupItem;
    TAccessibilityManager.Install(lForm);
    lButton.SetFocus;
    Application.ProcessMessages;
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lButton.Perform(WM_KEYDOWN, VK_DOWN, 0);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Application.ProcessMessages;

    Assert.AreEqual(1, lRadioGroup.ItemIndex);
    AssertInteractionFanout(lMetrics, 'TRadioGroup arrow navigation', Fanout(1, 1, 0, 2, 1, 1, 2));
    Assert.AreEqual('Compact density', lApi.LastNotificationText);
    Assert.AreEqual('Compact density', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    lHandler.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallReturnsGroupedRadioButtonProviderFromGroupBoxRadioWindow;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGroupBox: TGroupBox;
  lMessage: TMessage;
  lRadioButton: TRadioButton;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lGroupBox := TGroupBox.Create(lForm);
    lGroupBox.Parent := lForm;
    lGroupBox.Caption := 'View mode';
    lGroupBox.SetBounds(24, 24, 220, 86);
    lGroupBox.HandleNeeded;

    lRadioButton := TRadioButton.Create(lForm);
    lRadioButton.Parent := lGroupBox;
    lRadioButton.Caption := 'Compact';
    lRadioButton.Checked := True;
    lRadioButton.SetBounds(12, 28, 120, 22);
    lRadioButton.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 7;
    lMessage.LParam := UiaRootObjectId;
    lRadioButton.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.AreEqual(1, lApi.ReturnCalls);
    Assert.AreEqual(lRadioButton.Handle, lApi.LastHwnd);
    Assert.AreEqual('Compact', ProviderStringProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(UIA_RadioButtonControlTypeId, ProviderIntProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_ControlTypePropertyId));
    Assert.IsTrue(ProviderPattern(FragmentFromSimple(lApi.ReturnedProvider), UIA_SelectionItemPatternId) <> nil);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallBindsRadioGroupButtonWindowByControlIdentity;
var
  lApi: IManagerTestUiaApi;
  lButton: TRadioButton;
  lForm: TForm;
  lMessage: TMessage;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lRadioGroup: TRadioGroup;
  lRegistry: IAccessibilityAdapterRegistry;
begin
  ResetManager;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lRegistry := TAccessibilityVclAdapters.CreateDefaultRegistry;
  lRegistry.RegisterAdapter(TRadioGroup, TLyingRadioGroupAdapter.Create);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lRadioGroup := TRadioGroup.Create(lForm);
    lRadioGroup.Parent := lForm;
    lRadioGroup.Caption := 'Density';
    lRadioGroup.Items.Add('Comfortable');
    lRadioGroup.Items.Add('Compact density');
    lRadioGroup.ItemIndex := 0;
    lRadioGroup.SetBounds(24, 24, 220, 82);
    lRadioGroup.HandleNeeded;
    lRadioGroup.Buttons[0].HandleNeeded;
    lButton := lRadioGroup.Buttons[0];

    TAccessibilityManager.Install(lForm, lRegistry);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 7;
    lMessage.LParam := UiaRootObjectId;
    lButton.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.AreEqual(1, lApi.ReturnCalls);
    Assert.AreEqual(lButton.Handle, lApi.LastHwnd);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(Integer(lButton.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
      lApi.ReturnedProvider))));
    Assert.AreEqual(0, lMetrics.ProviderNavigateCount,
      'RadioGroup child-window binding should use direct in-process child access, not UIA Navigate.');
  finally
    lForm.Free;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallReturnsRadioGroupItemProviderFromButtonWindow;
var
  lApi: IManagerTestUiaApi;
  lButton: TRadioButton;
  lForm: TForm;
  lMessage: TMessage;
  lRadioGroup: TRadioGroup;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lRadioGroup := TRadioGroup.Create(lForm);
    lRadioGroup.Parent := lForm;
    lRadioGroup.Caption := 'Density';
    lRadioGroup.Hint := 'TRadioGroup sample for role comparison';
    lRadioGroup.Items.Add('Comfortable');
    lRadioGroup.Items.Add('Compact density');
    lRadioGroup.ItemIndex := 0;
    lRadioGroup.SetBounds(24, 24, 220, 82);
    lRadioGroup.HandleNeeded;
    lRadioGroup.Buttons[0].HandleNeeded;
    lButton := lRadioGroup.Buttons[0];

    TAccessibilityManager.Install(lForm);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 7;
    lMessage.LParam := UiaRootObjectId;
    lButton.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.AreEqual(1, lApi.ReturnCalls);
    Assert.AreEqual(lButton.Handle, lApi.LastHwnd);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(Integer(lButton.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
      lApi.ReturnedProvider))));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.DemoFormInstallRaisesRadioGroupItemHoverFromButtonWindow;
var
  lApi: IManagerTestUiaApi;
  lButton: TRadioButton;
  lForm: TAccessibilityDemoMainForm;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TAccessibilityDemoMainForm.Create(nil);
  try
    lForm.HandleNeeded;
    lForm.radioGroupDensity.HandleNeeded;
    lForm.radioGroupDensity.Buttons[0].HandleNeeded;
    lButton := lForm.radioGroupDensity.Buttons[0];

    TAccessibilityManager.Install(lForm);

    lButton.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lButton.Width div 2, lButton.Height div 2)));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Comfortable', lApi.LastNotificationText);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.DemoFormInstallReturnsRadioGroupItemProviderFromButtonWindow;
var
  lApi: IManagerTestUiaApi;
  lButton: TRadioButton;
  lForm: TAccessibilityDemoMainForm;
  lMessage: TMessage;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TAccessibilityDemoMainForm.Create(nil);
  try
    lForm.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    lForm.radioGroupDensity.HandleNeeded;
    lButton := lForm.radioGroupDensity.Buttons[0];

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.WParam := 7;
    lMessage.LParam := UiaRootObjectId;
    lButton.WindowProc(lMessage);

    Assert.AreEqual<LRESULT>(2468, lMessage.Result);
    Assert.AreEqual(1, lApi.ReturnCalls);
    Assert.AreEqual(lButton.Handle, lApi.LastHwnd);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.ReturnedProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(Integer(lButton.Handle), Integer(ProviderNativeWindowHandle(FragmentFromSimple(
      lApi.ReturnedProvider))));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesLazyRadioGroupItemHoverFromButtonWindow;
var
  lApi: IManagerTestUiaApi;
  lButton: TRadioButton;
  lForm: TForm;
  lRadioGroup: TRadioGroup;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 180);

    lRadioGroup := TRadioGroup.Create(lForm);
    lRadioGroup.Parent := lForm;
    lRadioGroup.Caption := 'Density';
    lRadioGroup.Hint := 'TRadioGroup sample for role comparison';
    lRadioGroup.Items.Add('Comfortable');
    lRadioGroup.Items.Add('Compact density');
    lRadioGroup.ItemIndex := 0;
    lRadioGroup.SetBounds(24, 24, 220, 82);
    lRadioGroup.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lButton := lRadioGroup.Buttons[0];
    lButton.HandleNeeded;
    lButton.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lButton.Width div 2, lButton.Height div 2)));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Comfortable', lApi.LastNotificationText);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Comfortable', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesCheckBoxHoverNativeWinEventsWithoutProviderReplacement;
var
  lApi: IManagerTestUiaApi;
  lCheckBox: TCheckBox;
  lForm: TForm;
  lPattern: IUnknown;
  lToggle: IToggleProvider;
  lToggleState: ToggleState;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 140);

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Parent := lForm;
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Hint := 'Includes archived rows in the demo grids';
    lCheckBox.Checked := True;
    lCheckBox.SetBounds(24, 24, 220, 24);
    lCheckBox.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lCheckBox.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lCheckBox.Width div 2, lCheckBox.Height div 2)));

    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Include archived rows', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
    lPattern := ProviderPattern(FragmentFromSimple(lApi.LastEventProvider), UIA_TogglePatternId);
    Assert.IsTrue(Supports(lPattern, IToggleProvider, lToggle));
    Assert.AreEqual(S_OK, lToggle.Get_ToggleState(lToggleState));
    Assert.AreEqual(ToggleState_On, lToggleState);
    Assert.AreEqual(2, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_STATECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lCheckBox.Handle, lWinEvents.LastHwnd);
    Assert.AreEqual(Cardinal($FFFFFFFC), lWinEvents.LastObjectId);
    Assert.AreEqual(Cardinal(CHILDID_SELF), lWinEvents.LastChildId);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.SupplementalInteractionFanoutMetricsCountCheckBoxHover;
var
  lApi: IManagerTestUiaApi;
  lCheckBox: TCheckBox;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lWinEventSink: IAccessibilityWinEventSink;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEventSink := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEventSink);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 140);

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Parent := lForm;
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Checked := True;
    lCheckBox.SetBounds(24, 24, 220, 24);
    lCheckBox.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lCheckBox.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lCheckBox.Width div 2, lCheckBox.Height div 2)));

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    AssertInteractionFanout(lMetrics, 'checkbox hover', Fanout(1, 0, 0, 0, 0, 1, 1));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.SupplementalInteractionFanoutMetricsCountFocusedCheckBoxToggle;
var
  lApi: IManagerTestUiaApi;
  lCheckBox: TCheckBox;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 140);

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Parent := lForm;
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Checked := False;
    lCheckBox.SetBounds(24, 24, 220, 24);
    lCheckBox.HandleNeeded;

    lForm.Show;
    TAccessibilityManager.Install(lForm);
    lCheckBox.SetFocus;
    Application.ProcessMessages;
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lCheckBox.Perform(BM_CLICK, 0, 0);

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.IsTrue(lCheckBox.Checked);
    AssertInteractionFanout(lMetrics, 'focused checkbox toggle', Fanout(0, 0, 0, 0, 0, 0, 0));
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallCheckBoxHoverSkipsUnusedAnnouncementTextBuild;
var
  lApi: IManagerTestUiaApi;
  lCheckBox: TCheckBox;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 140);

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Parent := lForm;
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Hint := 'Includes archived rows in the demo grids';
    lCheckBox.Checked := True;
    lCheckBox.SetBounds(24, 24, 220, 24);
    lCheckBox.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lCheckBox.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lCheckBox.Width div 2, lCheckBox.Height div 2)));

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(2, lWinEvents.Calls);
    Assert.AreEqual(0, lMetrics.ProviderFocusAnnouncementTextCount);
    Assert.AreEqual(0, lMetrics.ProviderFocusAnnouncementDetailProbeCount);
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallCheckBoxHoverWithoutUiaClientsSkipsProviderBatch;
var
  lApi: IManagerTestUiaApi;
  lCheckBox: TCheckBox;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(False);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 140);

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Parent := lForm;
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Hint := 'Includes archived rows in the demo grids';
    lCheckBox.Checked := True;
    lCheckBox.SetBounds(24, 24, 220, 24);
    lCheckBox.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lCheckBox.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lCheckBox.Width div 2, lCheckBox.Height div 2)));

    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(0, lApi.EventCalls);
    Assert.AreEqual(2, lWinEvents.Calls);
    Assert.AreEqual(0, lMetrics.ProviderEventBatchCount,
      'Native checkbox hover should not open a provider UIA event batch when no UIA clients are listening.');
    Assert.AreEqual(EVENT_OBJECT_STATECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lCheckBox.Handle, lWinEvents.LastHwnd);
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesCheckBoxFocusNativeWinEventsWithoutProviderReplacement;
var
  lApi: IManagerTestUiaApi;
  lCheckBox: TCheckBox;
  lForm: TForm;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 140);

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Parent := lForm;
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Hint := 'Includes archived rows in the demo grids';
    lCheckBox.Checked := True;
    lCheckBox.SetBounds(24, 24, 220, 24);
    lCheckBox.HandleNeeded;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;

    lCheckBox.Perform(CM_ENTER, 0, 0);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    AssertInteractionFanout(lMetrics, 'checkbox focus', Fanout(0, 0, 0, 0, 0, 1, 1));
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(0, lApi.EventCalls);
    Assert.AreEqual(0, lMetrics.ProviderEventBatchCount,
      'Native checkbox focus should not open a provider UIA event batch when native WinEvents own speech.');
    Assert.AreEqual(2, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_STATECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lCheckBox.Handle, lWinEvents.LastHwnd);
    Assert.AreEqual(Cardinal($FFFFFFFC), lWinEvents.LastObjectId);
    Assert.AreEqual(Cardinal(CHILDID_SELF), lWinEvents.LastChildId);
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesRadioButtonHoverAndFocusNativeWinEventsWithoutProviderReplacement;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lIsSelected: BOOL;
  lPattern: IUnknown;
  lRadioButton: TRadioButton;
  lSelectionItem: ISelectionItemProvider;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 140);

    lRadioButton := TRadioButton.Create(lForm);
    lRadioButton.Parent := lForm;
    lRadioButton.Caption := 'Compact';
    lRadioButton.Checked := True;
    lRadioButton.SetBounds(24, 24, 140, 24);
    lRadioButton.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lRadioButton.Perform(WM_MOUSEMOVE, 0, PointToLParam(Point(lRadioButton.Width div 2, lRadioButton.Height div 2)));

    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(UIA_AutomationFocusChangedEventId, lApi.LastEventId);
    Assert.AreEqual('Compact', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
    lPattern := ProviderPattern(FragmentFromSimple(lApi.LastEventProvider), UIA_SelectionItemPatternId);
    Assert.IsTrue(Supports(lPattern, ISelectionItemProvider, lSelectionItem));
    Assert.AreEqual(S_OK, lSelectionItem.Get_IsSelected(lIsSelected));
    Assert.IsTrue(lIsSelected);
    Assert.AreEqual(2, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_STATECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lRadioButton.Handle, lWinEvents.LastHwnd);
    Assert.AreEqual(Cardinal($FFFFFFFC), lWinEvents.LastObjectId);
    Assert.AreEqual(Cardinal(CHILDID_SELF), lWinEvents.LastChildId);

    lRadioButton.Perform(CM_ENTER, 0, 0);

    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(1, lApi.EventCalls);
    Assert.AreEqual(4, lWinEvents.Calls);
    Assert.AreEqual(EVENT_OBJECT_STATECHANGE, lWinEvents.LastEvent);
    Assert.AreEqual(lRadioButton.Handle, lWinEvents.LastHwnd);
    Assert.AreEqual(Cardinal($FFFFFFFC), lWinEvents.LastObjectId);
    Assert.AreEqual(Cardinal(CHILDID_SELF), lWinEvents.LastChildId);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallLeavesCheckBoxToggleToNativeWindow;
var
  lApi: IManagerTestUiaApi;
  lCheckBox: TCheckBox;
  lForm: TForm;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 140);

    lCheckBox := TCheckBox.Create(lForm);
    lCheckBox.Parent := lForm;
    lCheckBox.Caption := 'Include archived rows';
    lCheckBox.Checked := False;
    lCheckBox.SetBounds(24, 24, 220, 24);
    lCheckBox.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lCheckBox.Perform(BM_CLICK, 0, 0);

    Assert.IsTrue(lCheckBox.Checked);
    Assert.AreEqual(0, lApi.PropertyChangedCalls);
    Assert.AreEqual(0, lApi.EventCalls);
    Assert.IsTrue(lWinEvents.Calls > 0);
    Assert.AreEqual(lCheckBox.Handle, lWinEvents.LastHwnd);
    Assert.AreEqual(Cardinal($FFFFFFFC), lWinEvents.LastObjectId);
    Assert.AreEqual(Cardinal(CHILDID_SELF), lWinEvents.LastChildId);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallLeavesRadioButtonSelectionToNativeWindow;
var
  lApi: IManagerTestUiaApi;
  lFirstRadio: TRadioButton;
  lForm: TForm;
  lSecondRadio: TRadioButton;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 360, 160);

    lFirstRadio := TRadioButton.Create(lForm);
    lFirstRadio.Parent := lForm;
    lFirstRadio.Caption := 'Compact';
    lFirstRadio.Checked := True;
    lFirstRadio.SetBounds(24, 24, 120, 22);
    lFirstRadio.HandleNeeded;

    lSecondRadio := TRadioButton.Create(lForm);
    lSecondRadio.Parent := lForm;
    lSecondRadio.Caption := 'Detailed';
    lSecondRadio.SetBounds(24, 54, 120, 22);
    lSecondRadio.HandleNeeded;

    TAccessibilityManager.Install(lForm);

    lSecondRadio.Perform(BM_CLICK, 0, 0);

    Assert.IsTrue(lSecondRadio.Checked);
    Assert.AreEqual(0, lApi.PropertyChangedCalls);
    Assert.AreEqual(0, lApi.EventCalls);
    Assert.IsTrue(lWinEvents.Calls > 0);
    Assert.AreEqual(lSecondRadio.Handle, lWinEvents.LastHwnd);
    Assert.AreEqual(Cardinal($FFFFFFFC), lWinEvents.LastObjectId);
    Assert.AreEqual(Cardinal(CHILDID_SELF), lWinEvents.LastChildId);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesToggleSpeedButtonHoverWithoutCheckBoxStateText;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lPoint: TPoint;
  lSpeedButton: TSpeedButton;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.SetBounds(100, 100, 320, 160);

    lSpeedButton := TSpeedButton.Create(lForm);
    lSpeedButton.Parent := lForm;
    lSpeedButton.Caption := '&Pinned';
    lSpeedButton.Hint := 'Pinned state';
    lSpeedButton.GroupIndex := 1;
    lSpeedButton.AllowAllUp := True;
    lSpeedButton.Down := False;
    lSpeedButton.SetBounds(24, 24, 96, 34);

    TAccessibilityManager.Install(lForm);

    lPoint := lForm.ScreenToClient(ControlScreenCenter(lSpeedButton));
    lForm.Perform(WM_MOUSEMOVE, 0, PointToLParam(lPoint));

    Assert.AreEqual(1, lApi.NotificationCalls);
    Assert.AreEqual('Pinned. Pinned state', lApi.LastNotificationText);
    Assert.AreEqual('Pinned', ProviderStringProperty(FragmentFromSimple(lApi.LastNotificationProvider),
      UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesGridCellFocusEventAfterStringGridCellChangeMessage;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.ColCount := 2;
    lGrid.RowCount := 3;
    lGrid.FixedRows := 1;
    lGrid.Cells[1, 1] := 'Alice';
    lGrid.Cells[1, 2] := 'Contoso';
    lGrid.Col := 1;
    lGrid.Row := 1;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    TAccessibilityManager.Install(lForm);
    lGrid.Row := 2;
    lGrid.Perform(CM_CHANGED, 0, 0);

    Assert.AreEqual(2, lGrid.Row);
    Assert.AreEqual(2, lApi.EventCalls);
    Assert.AreEqual(UIA_SelectionItem_ElementSelectedEventId, lApi.LastEventId);
    Assert.AreEqual(0, lApi.NotificationCalls, 'The focused item already supplies its name.');
    Assert.AreEqual('Contoso', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider), UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesGridCellFocusEventAfterStringGridArrowKey;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.ColCount := 2;
    lGrid.RowCount := 3;
    lGrid.FixedRows := 1;
    lGrid.Cells[1, 1] := 'Alice';
    lGrid.Cells[1, 2] := 'Contoso';
    lGrid.Col := 1;
    lGrid.Row := 1;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lGrid.Perform(WM_KEYDOWN, VK_DOWN, 0);

    Assert.AreEqual(2, lGrid.Row);
    Assert.AreEqual(2, lApi.EventCalls);
    Assert.AreEqual(UIA_SelectionItem_ElementSelectedEventId, lApi.LastEventId);
    Assert.AreEqual(0, lApi.NotificationCalls, 'The focused item already supplies its name.');
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.StringGridRefreshCount,
      'Grid keyboard speech should use the provider native focused-item path, not refresh visible cells.');
    Assert.AreEqual('Contoso', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider), UIA_NamePropertyId));
    Assert.AreEqual(0, lMetrics.ProviderRootGetFocusCount,
      'Grid keyboard speech should use the provider native focused-item path, not root GetFocus traversal.');
    Assert.AreEqual(0, lMetrics.ProviderGetPatternProviderCount,
      'Grid keyboard speech should not probe generic toggle/selection patterns on the grid provider.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.StringGridArrowKeyPublishesFocusOnlyOnMovement(aRowSelect,
  aUiaClients: Boolean; aKey, aExpectedCol, aExpectedRow, aExpectedEvents, aStartRow: Integer);
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
  lWinEvents: IWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(aUiaClients);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.Align := alClient;
    lGrid.ColCount := 2;
    lGrid.RowCount := 3;
    lGrid.FixedCols := 0;
    lGrid.FixedRows := 1;
    if aRowSelect then
    begin
      lGrid.Options := lGrid.Options + [goRowSelect];
    end else begin
      lGrid.Cells[0, 2] := 'Next cell';
    end;
    lGrid.Cells[0, 1] := 'First cell';
    lGrid.Col := 0;
    lGrid.Row := 1;
    lForm.ActiveControl := lGrid;
    TAccessibilityManager.Install(lForm);
    lForm.Show;
    lGrid.SetFocus;
    Assert.IsTrue(lGrid.Focused, 'The grid must own keyboard focus before the arrow key.');
    lGrid.Row := aStartRow;
    lWinEvents := TWinEventRecorder.Create;
    TAccessibilityManagerInternals.SetWinEventSink(lWinEvents);

    lGrid.Perform(WM_KEYDOWN, aKey, 0);

    Assert.AreEqual(aExpectedCol, lGrid.Col, 'VCL destination column.');
    Assert.AreEqual(aExpectedRow, lGrid.Row, 'VCL destination row.');
    Assert.AreEqual(aExpectedEvents, lWinEvents.CallCount, 'One focus WinEvent per changed item.');
    if aExpectedEvents = 1 then
    begin
      Assert.IsTrue(lWinEvents.LastEventWasClientFocus(lGrid.Handle),
        'The grid HWND must raise EVENT_OBJECT_FOCUS for OBJID_CLIENT and CHILDID_SELF.');
    end;
  finally
    ResetManager;
    lForm.Free;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesStringGridRowFocusEventForRowSelect;
var
  lApi: IManagerTestUiaApi;
  lExpectedName: string;
  lForm: TForm;
  lGrid: TStringGrid;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.ColCount := 3;
    lGrid.RowCount := 3;
    lGrid.FixedRows := 1;
    lGrid.Options := lGrid.Options + [goRowSelect];
    lGrid.Cells[0, 0] := 'Order';
    lGrid.Cells[1, 0] := 'Customer';
    lGrid.Cells[2, 0] := 'Status';
    lGrid.Cells[0, 1] := '#24018';
    lGrid.Cells[1, 1] := 'Northwind';
    lGrid.Cells[2, 1] := 'Packed';
    lGrid.Cells[0, 2] := '#24019';
    lGrid.Cells[1, 2] := 'Contoso';
    lGrid.Cells[2, 2] := 'Waiting';
    lGrid.Col := 0;
    lGrid.Row := 1;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);
    lExpectedName := 'Order: #24019' + sLineBreak + sLineBreak + 'Customer: Contoso' + sLineBreak +
      sLineBreak + 'Status: Waiting';

    TAccessibilityManager.Install(lForm);
    lApi.ResetClientsAreListeningCalls;
    lGrid.Perform(WM_KEYDOWN, VK_DOWN, 0);

    Assert.AreEqual(2, lGrid.Row);
    Assert.AreEqual(1, lApi.ClientsAreListeningCalls,
      'Grid keyboard speech should probe UIA client-listening state once for the event burst.');
    Assert.AreEqual(2, lApi.EventCalls);
    Assert.AreEqual(UIA_SelectionItem_ElementSelectedEventId, lApi.LastEventId);
    Assert.AreEqual(0, lApi.NotificationCalls, 'The focused item already supplies its name.');
    Assert.AreEqual(lExpectedName, ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallSkipsStringGridFocusTextWhenNoUiaClients;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(False);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.ColCount := 3;
    lGrid.RowCount := 3;
    lGrid.FixedRows := 1;
    lGrid.Options := lGrid.Options + [goRowSelect];
    lGrid.Cells[0, 0] := 'Order';
    lGrid.Cells[1, 0] := 'Customer';
    lGrid.Cells[2, 0] := 'Status';
    lGrid.Cells[0, 1] := '#24018';
    lGrid.Cells[1, 1] := 'Northwind';
    lGrid.Cells[2, 1] := 'Packed';
    lGrid.Cells[0, 2] := '#24019';
    lGrid.Cells[1, 2] := 'Contoso';
    lGrid.Cells[2, 2] := 'Waiting';
    lGrid.Col := 0;
    lGrid.Row := 1;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lGrid.Perform(WM_KEYDOWN, VK_DOWN, 0);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;

    Assert.AreEqual(2, lGrid.Row);
    Assert.AreEqual(0, lApi.EventCalls);
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual(0, lMetrics.StringGridRowTextBuildCount,
      'Grid keyboard path should not build row speech text when no UIA clients are listening.');
    Assert.AreEqual(0, lMetrics.ProviderEventBatchCount,
      'Grid keyboard path should not open a provider event batch when no UIA clients are listening.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallLeavesListBoxArrowKeySpeechToNativeWindow;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lListBox: TListBox;
  lMetrics: TAccessibilityListBoxFocusMetrics;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lListBox := TListBox.Create(lForm);
    lListBox.Parent := lForm;
    lListBox.Items.Add('Queued order');
    lListBox.Items.Add('Audit warning');
    lListBox.Items.Add('Completed action');
    lListBox.ItemIndex := 1;
    lListBox.HandleNeeded;
    lForm.ActiveControl := lListBox;

    TAccessibilityManager.Install(lForm);
    TAccessibilityDiagnostics.EnableListBoxFocusMetrics;
    TAccessibilityDiagnostics.ResetListBoxFocusMetrics;
    lApi.ResetClientsAreListeningCalls;
    lListBox.Perform(WM_KEYDOWN, VK_DOWN, 0);
    lMetrics := TAccessibilityDiagnostics.ListBoxFocusMetrics;

    Assert.AreEqual(2, lListBox.ItemIndex);
    Assert.AreEqual(0, lApi.EventCalls);
    Assert.AreEqual(0, lApi.NotificationCalls);
    Assert.AreEqual('', lApi.LastNotificationText);
    Assert.AreEqual(0, lApi.ClientsAreListeningCalls,
      'Native-listbox arrow-key handling should not ask UIA listener state when native HWND speech owns it.');
    Assert.AreEqual(0, lMetrics.NativeHandlePublicationCheckCount,
      'Native-listbox arrow-key handling should not re-check framework HWND publication on the key path.');
    Assert.AreEqual(0, lMetrics.ItemIndexProbeCount,
      'Native-listbox arrow-key handling should not probe framework item state on the key path.');
  finally
    TAccessibilityDiagnostics.DisableListBoxFocusMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallTracksListBoxSelectionOncePerMutation;
const
  cNavigationCount = 100;
  cSelectedCount = 300;
var
  lFixture: TManagerListBoxFixture;
  lPattern: IUnknown;
  lSelectionItem: ISelectionItemProvider;
begin
  lFixture := CreateManagerListBoxFixture(cSelectedCount);
  try
    lFixture.fListBox.ResetBulkSelectionMessageCount;
    NavigateManagerListBox(lFixture, cNavigationCount, 'Initial stable');
    Assert.IsTrue(lFixture.fListBox.BulkSelectionMessageCount <= 2,
      Format('Stable traversal used %d bulk selection messages.',
      [lFixture.fListBox.BulkSelectionMessageCount]));

    lFixture.fListBox.Perform(WM_KEYDOWN, VK_SHIFT, 0);
    AssertManagerListBoxReconcilesOnce(lFixture, 'A no-op native key message');

    lFixture.fListBox.Selected[Pred(cSelectedCount)] := False;
    lFixture.fListBox.Selected[599] := True;
    AssertManagerListBoxReconcilesOnce(lFixture, 'A same-count native selection mutation');

    lFixture.fCurrent := FirstChildFragment(lFixture.fListBoxFragment);
    lPattern := ProviderPattern(lFixture.fCurrent, UIA_SelectionItemPatternId);
    Assert.IsTrue(Supports(lPattern, ISelectionItemProvider, lSelectionItem));
    Assert.AreEqual(S_OK, lSelectionItem.RemoveFromSelection);
    lFixture.fListBox.ItemIndex := 0;
    AssertManagerListBoxReconcilesOnce(lFixture, 'A framework selection-item mutation');
  finally
    lFixture.fForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallDoesNotRaiseGridMsaaFocusWinEventWhenUnfocused;
var
  lForm: TForm;
  lGrid: TStringGrid;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.Create(nil);
  try
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.ColCount := 2;
    lGrid.RowCount := 3;
    lGrid.FixedRows := 1;
    lGrid.Cells[1, 1] := 'Alice';
    lGrid.Cells[1, 2] := 'Contoso';
    lGrid.Col := 1;
    lGrid.Row := 1;
    lGrid.HandleNeeded;
    lForm.ActiveControl := lGrid;

    TAccessibilityManager.Install(lForm);
    lGrid.Row := 2;
    lGrid.Perform(WM_KEYDOWN, VK_DOWN, 0);

    Assert.AreEqual(0, lWinEvents.Calls);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesGridCellFocusEventAfterAdvStringGridCellChangeMessage;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TAdvStringGrid;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.ColCount := 2;
    lGrid.RowCount := 3;
    lGrid.FixedRows := 1;
    lGrid.Cells[1, 1] := 'Alice TMS';
    lGrid.Cells[1, 2] := 'Contoso TMS';
    lGrid.Col := 1;
    lGrid.Row := 1;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    lGrid.Row := 2;
    lGrid.Perform(CM_CHANGED, 0, 0);

    Assert.AreEqual(2, lGrid.Row);
    Assert.AreEqual(2, lApi.EventCalls);
    Assert.AreEqual(UIA_SelectionItem_ElementSelectedEventId, lApi.LastEventId);
    Assert.AreEqual(0, lApi.NotificationCalls, 'The focused item already supplies its name.');
    Assert.AreEqual('Contoso TMS', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallRaisesGridCellFocusEventAfterAdvStringGridArrowKey;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lMetrics: TAccessibilityProviderHotspotMetrics;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.ColCount := 2;
    lGrid.RowCount := 3;
    lGrid.FixedRows := 1;
    lGrid.Cells[1, 1] := 'Alice TMS';
    lGrid.Cells[1, 2] := 'Contoso TMS';
    lGrid.Col := 1;
    lGrid.Row := 1;
    lForm.Show;
    lGrid.SetFocus;
    Assert.AreEqual<HWND>(lGrid.Handle, GetFocus);

    TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lGrid.Perform(WM_KEYDOWN, VK_DOWN, 0);

    Assert.AreEqual(2, lGrid.Row);
    Assert.AreEqual(2, lApi.EventCalls);
    Assert.AreEqual(UIA_SelectionItem_ElementSelectedEventId, lApi.LastEventId);
    Assert.AreEqual(0, lApi.NotificationCalls, 'The focused item already supplies its name.');
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.TmsAdvStringGridRefreshCount,
      'TMS grid keyboard speech should use the provider native focused-item path, not refresh visible cells.');
    Assert.AreEqual('Contoso TMS', ProviderStringProperty(FragmentFromSimple(lApi.LastEventProvider),
      UIA_NamePropertyId));
    Assert.AreEqual(0, lMetrics.ProviderGetPatternProviderCount,
      'TMS grid keyboard speech should not probe generic toggle/selection patterns on the grid provider.');
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.LaterWindowProcHookCanCallManagerAfterUninstallWithoutUiaReturn;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lLabel: TLabel;
  lMessage: TMessage;
  lOriginalWindowProc: TWndMethod;
  lProbe: TWindowProcProbe;
begin
  ResetManager;
  lForm := nil;
  lOriginalWindowProc := nil;
  lProbe := nil;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  try
    lForm := TForm.Create(nil);
    lProbe := TWindowProcProbe.Create;
    lOriginalWindowProc := lForm.WindowProc;
    lLabel := TLabel.Create(lForm);
    lLabel.Caption := '&Customer';
    lLabel.Parent := lForm;

    TAccessibilityManager.Install(lForm);
    lForm.HandleNeeded;
    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lForm.WindowProc(lMessage);
    Assert.AreEqual(1, lApi.ReturnCalls);
    lProbe.Prior := lForm.WindowProc;
    lForm.WindowProc := lProbe.WindowProc;

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(lApi.DisconnectCalls > 0);
    TUIAutomationCoreInternals.ResetExportCache;
    TWinControlAccess(lForm).RecreateWnd;
    lForm.HandleNeeded;
    Assert.AreEqual(0,
      TUIAutomationCoreInternals.ExportResolveCount(uiceReturnRawElementProvider),
      'A passive retained hook must not call the default UIA API after uninstall.');
    Assert.AreEqual(1, lApi.ReturnCalls);

    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lForm.WindowProc(lMessage);

    Assert.IsTrue(lProbe.Calls > 0);
    Assert.AreEqual(1, lApi.ReturnCalls);
    Assert.AreEqual<LRESULT>(0, lMessage.Result);
  finally
    if (lForm <> nil) and Assigned(lOriginalWindowProc) then
    begin
      lForm.WindowProc := lOriginalWindowProc;
    end;
    lForm.Free;
    ResetManager;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.LaterChildWindowProcHookCanCallManagerAfterUninstallWithoutUiaReturn;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lGrid: TStringGrid;
  lMessage: TMessage;
  lOriginalWindowProc: TWndMethod;
  lProbe: TWindowProcProbe;
begin
  ResetManager;
  lForm := nil;
  lGrid := nil;
  lOriginalWindowProc := nil;
  lProbe := nil;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  try
    lForm := TForm.Create(nil);
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.HandleNeeded;
    lProbe := TWindowProcProbe.Create;
    lOriginalWindowProc := lGrid.WindowProc;

    TAccessibilityManager.Install(lForm);
    lMessage := Default(TMessage);
    lMessage.Msg := WM_GETOBJECT;
    lMessage.LParam := UiaRootObjectId;
    lGrid.WindowProc(lMessage);
    Assert.AreEqual(1, lApi.ReturnCalls);
    lProbe.Prior := lGrid.WindowProc;
    lGrid.WindowProc := lProbe.WindowProc;

    TAccessibilityManager.Uninstall;
    Assert.IsTrue(lApi.DisconnectCalls > 0);
    TUIAutomationCoreInternals.ResetExportCache;
    TWinControlAccess(lGrid).RecreateWnd;
    lGrid.HandleNeeded;
    Assert.AreEqual(0,
      TUIAutomationCoreInternals.ExportResolveCount(uiceReturnRawElementProvider),
      'A passive retained child hook must not call the default UIA API after uninstall.');
    Assert.AreEqual(1, lApi.ReturnCalls);
    Assert.IsTrue(lProbe.Calls > 0);
  finally
    if (lGrid <> nil) and Assigned(lOriginalWindowProc) then
    begin
      lGrid.WindowProc := lOriginalWindowProc;
    end;
    lForm.Free;
    ResetManager;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.DestroyedFormIsRemovedFromInstallState;
var
  lForm: TForm;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);

  lForm := TForm.Create(nil);
  TAccessibilityManager.Install(lForm);
  Assert.AreEqual(1, TAccessibilityManagerInternals.InstalledFormCount);
  lForm.Free;

  Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);
  ResetManager;
end;

procedure TAccessibilityManagerTests.InstallerFailureDoesNotMarkFormInstalled;
var
  lForm: TForm;
  lRaised: Boolean;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lRecorder := TFormInstallRecorder.Create;
  TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
  lForm := TForm.Create(nil);
  try
    lRecorder.FailNextInstall;
    lRaised := False;
    try
      TAccessibilityManager.Install(lForm);
    except
      on EInvalidOperation do
      begin
        lRaised := True;
      end;
    end;
    Assert.IsTrue(lRaised);

    Assert.AreEqual(0, lRecorder.CountFor(lForm));
    Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);

    TAccessibilityManager.Install(lForm);

    Assert.AreEqual(1, lRecorder.CountFor(lForm));
    Assert.AreEqual(1, TAccessibilityManagerInternals.InstalledFormCount);
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.LaterHookStillCallsOriginalAfterManagerUninstallWithoutScanning;
var
  lExternalProbe: TChainedActiveFormChangeProbe;
  lForm: TForm;
  lOriginalActiveFormChange: TNotifyEvent;
  lOriginalProbe: TActiveFormChangeProbe;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lOriginalProbe := TActiveFormChangeProbe.Create;
  lExternalProbe := TChainedActiveFormChangeProbe.Create;
  lRecorder := TFormInstallRecorder.Create;
  try
    TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
    Screen.OnActiveFormChange := lOriginalProbe.HandleActiveFormChange;
    TAccessibilityManager.Install(Application);
    lExternalProbe.Prior := Screen.OnActiveFormChange;
    Screen.OnActiveFormChange := lExternalProbe.HandleActiveFormChange;

    TAccessibilityManager.Uninstall;
    lForm := TForm.Create(nil);
    try
      Screen.OnActiveFormChange(Screen);

      Assert.AreEqual(1, lExternalProbe.Calls);
      Assert.AreEqual(1, lOriginalProbe.Calls);
      Assert.AreEqual(0, lRecorder.CountFor(lForm));
    finally
      lForm.Free;
    end;
  finally
    Screen.OnActiveFormChange := lOriginalProbe.HandleActiveFormChange;
    TAccessibilityManager.Uninstall;
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
    TAccessibilityManagerInternals.SetFormInstaller(nil);
    lExternalProbe.Free;
    lOriginalProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.UninstallRestoresOriginalActiveFormChangeHandler;
var
  lOriginalActiveFormChange: TNotifyEvent;
  lProbe: TActiveFormChangeProbe;
  lRecorder: IFormInstallRecorder;
begin
  ResetManager;
  lOriginalActiveFormChange := Screen.OnActiveFormChange;
  lProbe := TActiveFormChangeProbe.Create;
  lRecorder := TFormInstallRecorder.Create;
  try
    TAccessibilityManagerInternals.SetFormInstaller(lRecorder);
    Screen.OnActiveFormChange := lProbe.HandleActiveFormChange;

    TAccessibilityManager.Install(Application);
    TAccessibilityManager.Uninstall;

    Assert.IsTrue(Assigned(Screen.OnActiveFormChange));
    Screen.OnActiveFormChange(Screen);
    Assert.AreEqual(1, lProbe.Calls);
  finally
    Screen.OnActiveFormChange := lOriginalActiveFormChange;
    ResetManager;
    lProbe.Free;
  end;
end;

type
  TNativeLabelWindows = array[TNativeLabelInput] of HWND;

  TNativeNameRecorder = class(TInterfacedObject, IAccessibilityNativeNameAnnotator)
  public
    fBeginCalls: Integer;
    fBeginFailure: HRESULT;
    fClearFailure: HRESULT;
    fClearWindows: TArray<HWND>;
    fDeadClearCalls: Integer;
    fDelegate: IAccessibilityNativeNameAnnotator;
    fEndCalls: Integer;
    fOnSet: TProc;
    fSetFailure: HRESULT;
    fSetWindows: TArray<HWND>;
    procedure Reset;
    function BeginBatch: HRESULT;
    function SetName(aHwnd: HWND; const aName: string): HRESULT;
    function ClearName(aHwnd: HWND): HRESULT;
    procedure EndBatch;
  end;

const
  cNativeLabelExpected: array[TNativeLabelInput.nliLabeledEdit..TNativeLabelInput.nliMemo] of string =
    ('Reference', 'Customer', 'Queue edit', 'Queue edit', 'Queue list', 'Declared name', 'Notes');
  cNativeLabelUnqualified: array[0..2] of TNativeLabelInput =
    (TNativeLabelInput.nliStatic, TNativeLabelInput.nliUnlabeled, TNativeLabelInput.nliListBox);
  cNativeLabelChildSwitch = '--include:NativeLabelNamesCrossProcessChild';
  cNativeLabelChildRequest = 'MAXLOGIC_NATIVE_LABEL_NAMES_TEST';

function UiaHasServerSideProvider(aWindow: HWND): BOOL; stdcall; external 'UIAutomationCore.dll';

procedure TNativeNameRecorder.Reset;
begin
  fBeginCalls := 0;
  fDeadClearCalls := 0;
  fEndCalls := 0;
  fSetWindows := nil;
  fClearWindows := nil;
end;

function TNativeNameRecorder.BeginBatch: HRESULT;
begin
  Inc(fBeginCalls);
  if Failed(fBeginFailure) then
  begin
    Exit(fBeginFailure);
  end;
  if fDelegate = nil then
  begin
    Exit(CO_E_NOTINITIALIZED);
  end;
  Result := fDelegate.BeginBatch;
end;

function TNativeNameRecorder.SetName(aHwnd: HWND; const aName: string): HRESULT;
begin
  fSetWindows := fSetWindows + [aHwnd];
  if fDelegate = nil then
  begin
    Exit(E_UNEXPECTED);
  end;
  if Failed(fSetFailure) then
  begin
    Exit(fSetFailure);
  end;
  Result := fDelegate.SetName(aHwnd, aName);
  if Assigned(fOnSet) then
  begin
    fOnSet;
  end;
end;

function TNativeNameRecorder.ClearName(aHwnd: HWND): HRESULT;
begin
  fClearWindows := fClearWindows + [aHwnd];
  if not IsWindow(aHwnd) then
  begin
    Inc(fDeadClearCalls);
  end;
  if fDelegate = nil then
  begin
    Exit(E_UNEXPECTED);
  end;
  if Failed(fClearFailure) then
  begin
    Exit(fClearFailure);
  end;
  Result := fDelegate.ClearName(aHwnd);
end;

procedure TNativeNameRecorder.EndBatch;
begin
  Inc(fEndCalls);
  if fDelegate <> nil then
  begin
    fDelegate.EndBatch;
  end;
end;

function AddNativeLabelRow(aForm: TForm; aInput: TNativeLabelInput): TPanel;
begin
  Result := TPanel.Create(aForm);
  Result.Parent := aForm;
  Result.TabOrder := Ord(aInput);
  // Each input gets an independent sibling group for the Windows and scanner label heuristics.
  Result.SetBounds(0, aForm.ScaleValue(32 * Ord(aInput)), aForm.ClientWidth, aForm.ScaleValue(32));
end;

procedure AddNativeTestLabel(aParent: TWinControl; aTarget: TWinControl; const aCaption: string;
  aWindowed: Boolean);
var
  lLabel: TLabel;
  lStatic: TStaticText;
begin
  if aWindowed then
  begin
    lStatic := TStaticText.Create(aParent);
    lStatic.Parent := aParent;
    lStatic.Caption := aCaption;
    lStatic.HandleNeeded;
  end else begin
    lLabel := TLabel.Create(aParent);
    lLabel.Parent := aParent;
    lLabel.Caption := aCaption;
    lLabel.FocusControl := aTarget;
  end;
end;

function CreateNativeLabelWindows(aForm: TForm): TNativeLabelWindows;
var
  lCombo: TComboBox;
  lComboInfo: TComboBoxInfo;
  lControl: TWinControl;
  lLabeledEdit: TLabeledEdit;
  lParent: TPanel;
  lInput: TNativeLabelInput;
begin
  aForm.ClientHeight := aForm.ScaleValue(32 * (Ord(High(TNativeLabelInput)) + 1));
  for lInput := Low(TNativeLabelInput) to High(TNativeLabelInput) do
  begin
    if lInput = TNativeLabelInput.nliComboChild then
    begin
      Continue;
    end;
    lParent := AddNativeLabelRow(aForm, lInput);
    case lInput of
      TNativeLabelInput.nliLabeledEdit:
        begin
          lLabeledEdit := TLabeledEdit.Create(lParent);
          lLabeledEdit.EditLabel.Caption := '&Reference';
          lControl := lLabeledEdit;
        end;
      TNativeLabelInput.nliEditableCombo, TNativeLabelInput.nliListCombo:
        begin
          lCombo := TComboBox.Create(lParent);
          if lInput = TNativeLabelInput.nliListCombo then
          begin
            lCombo.Style := csDropDownList;
          end;
          lControl := lCombo;
        end;
      TNativeLabelInput.nliRichEdit: lControl := TRichEdit.Create(lParent);
      TNativeLabelInput.nliListBox: lControl := TListBox.Create(lParent);
      TNativeLabelInput.nliMemo: lControl := TMemo.Create(lParent);
    else
      lControl := TEdit.Create(lParent);
      TEdit(lControl).Text := 'Unlabeled sample';
      TEdit(lControl).TextHint := 'Hint text';
    end;
    lControl.Parent := lParent;
    if lControl is TComboBox then
    begin
      TComboBox(lControl).Items.Add('Intake');
      TComboBox(lControl).ItemIndex := 0;
    end;
    lControl.SetBounds(aForm.ScaleValue(140), 0, aForm.ScaleValue(140), aForm.ScaleValue(24));
    lControl.HandleNeeded;
    Result[lInput] := lControl.Handle;
    case lInput of
      TNativeLabelInput.nliExplicitOverStatic, TNativeLabelInput.nliStatic:
        // Match the demo's input-before-static creation order for the native heuristic.
        AddNativeTestLabel(lParent, nil, 'Native static name', True);
    end;
    case lInput of
      TNativeLabelInput.nliEdit: AddNativeTestLabel(lParent, lControl, '&Customer', False);
      TNativeLabelInput.nliEditableCombo: AddNativeTestLabel(lParent, lControl, 'Queue &edit', False);
      TNativeLabelInput.nliListCombo: AddNativeTestLabel(lParent, lControl, 'Queue &list', False);
      TNativeLabelInput.nliExplicitOverStatic: AddNativeTestLabel(lParent, lControl, 'Declared name', False);
      TNativeLabelInput.nliInferred:
        begin
          // Place the input beside its unbound label within the scanner's inference range.
          lControl.Left := aForm.ScaleValue(104);
          AddNativeTestLabel(lParent, nil, 'Inferred caption', False);
        end;
      TNativeLabelInput.nliRichEdit: AddNativeTestLabel(lParent, lControl, 'Rich text', False);
      TNativeLabelInput.nliMemo: AddNativeTestLabel(lParent, lControl, 'Notes', False);
    end;
  end;
  lComboInfo := Default(TComboBoxInfo);
  lComboInfo.cbSize := SizeOf(lComboInfo);
  Assert.IsTrue(GetComboBoxInfo(Result[TNativeLabelInput.nliEditableCombo], lComboInfo));
  Assert.AreNotEqual<HWND>(0, lComboInfo.hwndItem, 'Editable combo must have an inner edit HWND');
  Result[TNativeLabelInput.nliComboChild] := lComboInfo.hwndItem;
  Assert.IsTrue(SetWindowPos(aForm.Handle, 0, 0, 0, 0, 0,
    SWP_SHOWWINDOW or SWP_NOSIZE or SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE));
end;

function ReadNativeAccName(aWindow: HWND): string;
var
  lAccessible: IAccessible;
  lName: WideString;
begin
  OleCheck(AccessibleObjectFromWindow(aWindow, DWORD(OBJID_CLIENT), IAccessible, lAccessible));
  OleCheck(lAccessible.Get_accName(CHILDID_SELF, lName));
  Result := lName;
end;

function ReadNativeUiaName(aWindow: HWND): string;
var
  lName: string;
begin
  JoinUiaClient(StartUiaClient(
    procedure(const aClient: IUnknown)
    var
      lElement: IUnknown;
      lValue: OleVariant;
    begin
      OleCheck(UiaElementFromHandle(aClient, aWindow, lElement));
      OleCheck(UiaCurrentProperty(lElement, UIA_NamePropertyId, lValue));
      lName := VarToStr(lValue);
    end));
  Result := lName;
end;

procedure TAccessibilityManagerTests.InitiallyLazyWindowsBindOnFirstShowAndRecreation;
var
  lAdvGrid: TAdvStringGrid;
  lApi: IManagerTestUiaApi;
  lEdit: TEdit;
  lForm: TForm;
  lGrid: TStringGrid;
  lGroup: TGroupBox;
  lLabel: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lRadio: TRadioButton;
  lRoot: IRawElementProviderSimple;
  lWindow: HWND;
  lPrevious: HWND;
  lReturnCalls: Integer;
  lControl: TWinControl;
  lNativeWindow: IAccessibilityProviderNativeWindow;
  lProvider: IRawElementProviderSimple;
  i: Integer;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lForm.Caption := 'Lazy routing';
    lEdit := TEdit.Create(lForm);
    lEdit.Parent := lForm;
    lLabel := TLabel.Create(lForm);
    lLabel.Parent := lForm;
    lLabel.Caption := 'Reference';
    lLabel.FocusControl := lEdit;
    lGrid := TStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lAdvGrid := TAdvStringGrid.Create(lForm);
    lAdvGrid.Parent := lForm;
    lGroup := TGroupBox.Create(lForm);
    lGroup.Parent := lForm;
    lGroup.Caption := 'Choices';
    lRadio := TRadioButton.Create(lForm);
    lRadio.Parent := lGroup;
    lRadio.Caption := 'Standard';
    Assert.AreEqual(0, AllocatedFixtureWindowCount([lForm, lEdit, lGrid, lAdvGrid, lGroup, lRadio]),
      'Fixture HWNDs before install.');
    TAccessibilityManager.Install(lForm, [TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters]);
    Assert.AreEqual(0, AllocatedFixtureWindowCount([lForm, lEdit, lGrid, lAdvGrid, lGroup, lRadio]),
      Format('Fixture HWNDs after install (form=%d edit=%d VCL=%d TMS=%d group=%d radio=%d).', [
      Ord(lForm.HandleAllocated), Ord(lEdit.HandleAllocated), Ord(lGrid.HandleAllocated),
      Ord(lAdvGrid.HandleAllocated), Ord(lGroup.HandleAllocated), Ord(lRadio.HandleAllocated)]));

    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lForm, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    lForm.Show;
    for i := 1 to 2 do
    begin
      for lControl in TArray<TWinControl>.Create(lForm, lGrid, lAdvGrid, lGroup, lRadio) do
      begin
        Assert.IsTrue(lControl.HandleAllocated, 'The VCL must create the window before checking routing.');
        if lControl = lForm then
        begin
          lProvider := lRoot;
        end else begin
          Assert.IsTrue(lLookup.TryFindProviderForControl(lControl, lProvider));
        end;
        Assert.IsTrue(Supports(lProvider, IAccessibilityProviderNativeWindow, lNativeWindow));
        Assert.AreEqual<HWND>(lControl.Handle, lNativeWindow.NativeWindowHandle,
          lControl.ClassName + ' must bind before the first WM_GETOBJECT request.');
        AssertUiaGetObjectRepresentations(lControl.Handle, lApi);
        Assert.IsTrue(lApi.ReturnedProvider = lProvider);
        AssertMsaaGetObjectRepresentations(lControl.Handle);
      end;
      Assert.IsTrue(lEdit.HandleAllocated);
      lWindow := lEdit.Handle;
      lReturnCalls := lApi.ReturnCalls;
      Assert.AreEqual<LRESULT>(0, SendMessage(lWindow, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));
      Assert.AreEqual<LRESULT>(0, SendMessage(lWindow, WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
      Assert.AreEqual(lReturnCalls, lApi.ReturnCalls, 'The annotated edit must retain the native window path.');
      Assert.AreEqual('Reference', ReadNativeAccName(lWindow));
      Assert.AreEqual('Reference', ReadNativeUiaName(lWindow));
      if i = 1 then
      begin
        lPrevious := lForm.Handle;
        TWinControlAccess(lForm).RecreateWnd;
        Assert.IsTrue(lForm.HandleAllocated);
        Assert.AreNotEqual<HWND>(lPrevious, lForm.Handle);
      end;
    end;
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.StreamedRadioGroupBindsNewButtonsAtFirstShow;
const
  cRadioGroupDfm = 'object Choices: TRadioGroup'#13#10 +
    '  Caption = ''Choices'''#13#10 +
    '  Items.Strings = ('#13#10 +
    '    ''First choice'''#13#10 +
    '    ''Second choice'')'#13#10 +
    'end';
var
  lApi: IManagerTestUiaApi;
  lBinary: TMemoryStream;
  lDfm: TStringStream;
  lForm: TForm;
  lGroup: TRadioGroup;
  lWindow: HWND;
  i: Integer;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.Create(nil);
  try
    lGroup := TRadioGroup.Create(lForm);
    lGroup.Parent := lForm;
    lDfm := TStringStream.Create(cRadioGroupDfm);
    try
      lBinary := TMemoryStream.Create;
      try
        ObjectTextToBinary(lDfm, lBinary);
        lBinary.Position := 0;
        lBinary.ReadComponent(lGroup);
      finally
        lBinary.Free;
      end;
    finally
      lDfm.Free;
    end;
    Assert.AreEqual(2, lGroup.Items.Count);
    Assert.AreEqual(0, lGroup.ControlCount, 'Streaming must leave native radio controls for CreateWnd.');
    TAccessibilityManager.Install(lForm);
    Assert.IsFalse(lForm.HandleAllocated);
    Assert.IsFalse(lGroup.HandleAllocated);
    Assert.AreEqual(0, lGroup.ControlCount);

    lForm.Show;
    for i := 1 to 2 do
    begin
      Assert.AreEqual(2, lGroup.ControlCount);
      Assert.IsTrue(lGroup.Buttons[0].HandleAllocated);
      lWindow := lGroup.Buttons[0].Handle;
      AssertUiaGetObjectRepresentations(lWindow, lApi);
      AssertMsaaGetObjectRepresentations(lWindow);
      if i = 1 then
      begin
        TWinControlAccess(lForm).RecreateWnd;
      end;
    end;
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure AssertNativeLabelWindowRoutes(aWindow: HWND);
begin
  Assert.AreEqual<LRESULT>(0, SendMessage(aWindow, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));
  Assert.AreEqual<LRESULT>(0, SendMessage(aWindow, WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
  Assert.IsFalse(UiaHasServerSideProvider(aWindow));
end;

procedure TAccessibilityManagerTests.NativeLabelNamesExposeExplicitNamesAndClearOnUninstall(aInput: TNativeLabelInput);
var
  lExpected: string;
  lForm: TForm;
  lNativeAccName: string;
  lNativeUiaName: string;
  lWindow: HWND;
begin
  ResetManager;
  OleCheck(CoInitializeEx(nil, COINIT_APARTMENTTHREADED));
  try
    lForm := TForm.CreateNew(nil);
    try
      lWindow := CreateNativeLabelWindows(lForm)[aInput];
      AssertNativeLabelWindowRoutes(lWindow);
      lNativeAccName := ReadNativeAccName(lWindow);
      lNativeUiaName := ReadNativeUiaName(lWindow);
      if aInput = TNativeLabelInput.nliExplicitOverStatic then
      begin
        Assert.AreEqual('Native static name', lNativeAccName, 'Pre-install windowed static MSAA name');
      end;

      TAccessibilityManager.Install(lForm);
      AssertNativeLabelWindowRoutes(lWindow);
      lExpected := cNativeLabelExpected[aInput];
      Assert.AreEqual(lExpected, ReadNativeAccName(lWindow), 'Installed MSAA accName');
      Assert.AreEqual(lExpected, ReadNativeUiaName(lWindow), 'Installed UIA Name');

      TAccessibilityManager.Uninstall;
      Assert.AreEqual(lNativeAccName, ReadNativeAccName(lWindow), 'MSAA accName after uninstall');
      Assert.AreEqual(lNativeUiaName, ReadNativeUiaName(lWindow), 'UIA Name after uninstall');
    finally
      TAccessibilityManager.Uninstall;
      lForm.Free;
    end;
  finally
    CoUninitialize;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesAnnotateInferredEditAndPreserveUnqualifiedInputs;
var
  lAccNames: array[TNativeLabelInput.nliStatic..TNativeLabelInput.nliListBox] of string;
  lForm: TForm;
  lInput: TNativeLabelInput;
  lInferredNode: IAccessibilityScanNode;
  lTree: IAccessibilityScanTree;
  lUiaNames: array[TNativeLabelInput.nliStatic..TNativeLabelInput.nliListBox] of string;
  lWindows: TNativeLabelWindows;
begin
  ResetManager;
  OleCheck(CoInitializeEx(nil, COINIT_APARTMENTTHREADED));
  try
    lForm := TForm.CreateNew(nil);
    try
      lWindows := CreateNativeLabelWindows(lForm);
      lTree := TAccessibilityScanner.ScanForm(lForm);
      lInferredNode := lTree.FindNode(FindControl(lWindows[TNativeLabelInput.nliInferred]));
      Assert.IsTrue(lInferredNode <> nil);
      Assert.AreEqual('Inferred caption', lInferredNode.Name, 'Fixture must exercise scanner inference');
      for lInput in cNativeLabelUnqualified do
      begin
        lAccNames[lInput] := ReadNativeAccName(lWindows[lInput]);
        lUiaNames[lInput] := ReadNativeUiaName(lWindows[lInput]);
      end;
      Assert.AreEqual('Native static name', lAccNames[TNativeLabelInput.nliStatic]);

      TAccessibilityManager.Install(lForm);
      for lInput in cNativeLabelUnqualified do
      begin
        Assert.AreEqual(lAccNames[lInput], ReadNativeAccName(lWindows[lInput]), 'Unqualified MSAA accName');
        Assert.AreEqual(lUiaNames[lInput], ReadNativeUiaName(lWindows[lInput]), 'Unqualified UIA Name');
      end;
      Assert.AreEqual(lInferredNode.Name, ReadNativeAccName(lWindows[TNativeLabelInput.nliInferred]));
      Assert.AreEqual(lInferredNode.Name, ReadNativeUiaName(lWindows[TNativeLabelInput.nliInferred]));
    finally
      TAccessibilityManager.Uninstall;
      lForm.Free;
    end;
  finally
    CoUninitialize;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesOptOutLeavesMemoAndRichEditNative;
var
  lAnnotator: IAccessibilityNativeNameAnnotator;
  lForm: TForm;
  lMemo: HWND;
  lNativeMemoAccName: string;
  lNativeMemoUiaName: string;
  lRecorder: TNativeNameRecorder;
  lRichEdit: HWND;
  lRichEditAccName: string;
  lRichEditUiaName: string;
  lWindow: HWND;
  lWindows: TNativeLabelWindows;
begin
  ResetManager;
  Assert.IsTrue(TAccessibilityManager.NativeLabelNames, 'Native label names must default to enabled');
  OleCheck(CoInitializeEx(nil, COINIT_APARTMENTTHREADED));
  try
    lForm := TForm.CreateNew(nil);
    try
      lWindows := CreateNativeLabelWindows(lForm);
      lMemo := lWindows[TNativeLabelInput.nliMemo];
      lRichEdit := lWindows[TNativeLabelInput.nliRichEdit];
      lNativeMemoAccName := ReadNativeAccName(lMemo);
      lNativeMemoUiaName := ReadNativeUiaName(lMemo);
      lRichEditAccName := ReadNativeAccName(lRichEdit);
      lRichEditUiaName := ReadNativeUiaName(lRichEdit);
      lRecorder := TNativeNameRecorder.Create;
      lAnnotator := lRecorder;
      lRecorder.fDelegate := TAccessibilityMsaaBridge.CreateNativeNameAnnotator;
      TAccessibilityManagerInternals.SetNativeNameAnnotator(lAnnotator);

      TAccessibilityManager.SetNativeLabelNames(False);
      TAccessibilityManager.Install(lForm);
      AssertNativeLabelWindowRoutes(lMemo);
      Assert.AreEqual(lNativeMemoAccName, ReadNativeAccName(lMemo), 'Opted-out memo MSAA name');
      Assert.AreEqual(lNativeMemoUiaName, ReadNativeUiaName(lMemo), 'Opted-out memo UIA name');
      Assert.AreEqual(lRichEditAccName, ReadNativeAccName(lRichEdit), 'Opted-out rich edit MSAA name');
      Assert.AreEqual(lRichEditUiaName, ReadNativeUiaName(lRichEdit), 'Opted-out rich edit UIA name');
      TAccessibilityManager.Uninstall;
      Assert.AreEqual(0, lRecorder.fBeginCalls, 'Opt-out must bypass the annotator');
      Assert.AreEqual(0, lRecorder.fEndCalls);
      Assert.AreEqual<NativeInt>(0, Length(lRecorder.fSetWindows));
      Assert.AreEqual<NativeInt>(0, Length(lRecorder.fClearWindows));

      TAccessibilityManager.SetNativeLabelNames(True);
      TAccessibilityManager.Install(lForm);
      AssertNativeLabelWindowRoutes(lMemo);
      Assert.AreEqual('Notes', ReadNativeAccName(lMemo));
      Assert.AreEqual('Notes', ReadNativeUiaName(lMemo));
      Assert.AreEqual('Rich text', ReadNativeAccName(lRichEdit));
      Assert.AreEqual('Rich text', ReadNativeUiaName(lRichEdit));
      Assert.AreEqual(1, lRecorder.fBeginCalls, 'All install annotations use one batch');
      Assert.AreEqual(1, lRecorder.fEndCalls);
      Assert.AreEqual<NativeInt>(8, Length(lRecorder.fSetWindows), 'Only the eight eligible outer HWNDs may be annotated');
      for lWindow in lRecorder.fSetWindows do
      begin
        Assert.AreNotEqual<HWND>(lWindows[TNativeLabelInput.nliComboChild], lWindow,
          'The inner edit inherits the outer combo name');
      end;
      TAccessibilityManager.Uninstall;
      Assert.AreEqual(2, lRecorder.fBeginCalls, 'All uninstall clears use one batch');
      Assert.AreEqual(2, lRecorder.fEndCalls);
      Assert.AreEqual<NativeInt>(8, Length(lRecorder.fClearWindows));
    finally
      TAccessibilityManager.Uninstall;
      TAccessibilityManagerInternals.SetNativeNameAnnotator(nil);
      TAccessibilityManager.SetNativeLabelNames(True);
      lForm.Free;
    end;
  finally
    CoUninitialize;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesHandleUnavailableCom;
var
  lAnnotator: IAccessibilityNativeNameAnnotator;
  lForm: TForm;
  lLogFile: string;
  lRecorder: TNativeNameRecorder;
  lUnavailableLines: Integer;
begin
  ResetManager;
  lForm := TForm.CreateNew(nil);
  try
    CreateNativeLabelWindows(lForm);
    lRecorder := TNativeNameRecorder.Create;
    lAnnotator := lRecorder;
    TAccessibilityManagerInternals.SetNativeNameAnnotator(lAnnotator);
    lLogFile := TPath.GetTempFileName;
    try
      TAccessibilityDiagnostics.Configure(lLogFile);
      TAccessibilityManager.Install(lForm);
      Assert.AreEqual(1, TAccessibilityManagerInternals.InstalledFormCount);
      TAccessibilityManager.Uninstall;
      Assert.AreEqual(1, lRecorder.fBeginCalls);
      Assert.AreEqual<NativeInt>(0, Length(lRecorder.fSetWindows));
      Assert.AreEqual<NativeInt>(0, Length(lRecorder.fClearWindows));
      RequireDiagnosticsFlush;
      TAccessibilityDiagnostics.Disable;
      lUnavailableLines := 0;
      for var lLine in TFile.ReadAllLines(lLogFile, TEncoding.UTF8) do
      begin
        if lLine.Contains('Native label names unavailable') then
        begin
          Inc(lUnavailableLines);
          Assert.IsTrue(lLine.ToUpper.Contains('800401F0'), 'Expected CO_E_NOTINITIALIZED in the diagnostic');
        end;
      end;
      Assert.AreEqual(1, lUnavailableLines);
    finally
      TAccessibilityDiagnostics.Disable;
      TFile.Delete(lLogFile);
    end;
  finally
    TAccessibilityManager.Uninstall;
    TAccessibilityManagerInternals.SetNativeNameAnnotator(nil);
    lForm.Free;
  end;
end;

type
  TNativeLabelRuntimeFixture = class
  private
    fAnnotator: IAccessibilityNativeNameAnnotator;
    fComInitialized: Boolean;
  public
    Form: TForm;
    Recorder: TNativeNameRecorder;
    constructor Create;
    destructor Destroy; override;
    procedure Install(aResetCalls: Boolean = True);
    procedure CheckCalls(const aSetWindows, aClearWindows: array of HWND);
  end;

constructor TNativeLabelRuntimeFixture.Create;
begin
  inherited Create;
  ResetManager;
  OleCheck(CoInitializeEx(nil, COINIT_APARTMENTTHREADED));
  fComInitialized := True;
  Form := TForm.CreateNew(nil);
  Recorder := TNativeNameRecorder.Create;
  fAnnotator := Recorder;
  Recorder.fDelegate := TAccessibilityMsaaBridge.CreateNativeNameAnnotator;
  TAccessibilityManagerInternals.SetNativeNameAnnotator(fAnnotator);
end;

destructor TNativeLabelRuntimeFixture.Destroy;
begin
  TAccessibilityManager.Uninstall;
  TAccessibilityManagerInternals.SetNativeNameAnnotator(nil);
  fAnnotator := nil;
  Form.Free;
  if fComInitialized then
  begin
    CoUninitialize;
  end;
  inherited Destroy;
end;

procedure TNativeLabelRuntimeFixture.Install(aResetCalls: Boolean);
begin
  TAccessibilityManager.Install(Form);
  Assert.AreEqual(1, TAccessibilityManagerInternals.InstalledFormCount);
  if aResetCalls then
  begin
    Recorder.Reset;
  end;
end;

procedure TNativeLabelRuntimeFixture.CheckCalls(const aSetWindows, aClearWindows: array of HWND);
begin
  Assert.AreEqual(Length(aSetWindows), Length(Recorder.fSetWindows), 'SetName calls');
  Assert.AreEqual(Length(aClearWindows), Length(Recorder.fClearWindows), 'ClearName calls');
  Assert.AreEqual(0, Recorder.fDeadClearCalls, 'ClearName calls on dead HWNDs');
  Assert.AreEqual(Recorder.fBeginCalls, Recorder.fEndCalls, 'Every batch must end');
  if (Length(aSetWindows) = 0) and (Length(aClearWindows) = 0) then
  begin
    Assert.AreEqual(0, Recorder.fBeginCalls, 'No annotation batch should start');
  end;
  for var i := 0 to High(aSetWindows) do
  begin
    Assert.AreEqual(aSetWindows[i], Recorder.fSetWindows[i], 'SetName HWND');
  end;
  for var i := 0 to High(aClearWindows) do
  begin
    Assert.AreEqual(aClearWindows[i], Recorder.fClearWindows[i], 'ClearName HWND');
  end;
  Recorder.Reset;
end;

procedure RunNativeLabelIdle;
var
  lDone: Boolean; //PALOFF WARN5 var argument exercises the installed idle handler
begin
  Assert.IsTrue(Assigned(Application.OnIdle));
  lDone := True;
  Application.OnIdle(Application, lDone);
end;

function AddBoundNativeEdit(aParent: TWinControl; const aCaption: string): TLabeledEdit;
begin
  Result := TLabeledEdit.Create(aParent);
  Result.Parent := aParent;
  Result.EditLabel.Caption := aCaption;
end;

var
  gNativeLabelEventWindow: HWND;
  gNativeLabelEventCount: Integer;
  gNativeLabelEventName: string;

procedure ReadNameFromNativeWinEvent(aHook: THandle; aEvent: DWORD; aHwnd: HWND;
  aObjectId, aChildId: Longint; aEventThread, aEventTime: DWORD); stdcall;
begin
  if (aHwnd = gNativeLabelEventWindow) and (aEvent = EVENT_OBJECT_NAMECHANGE) and
    (DWORD(aObjectId) = DWORD(OBJID_CLIENT)) and (aChildId = CHILDID_SELF) then
  begin
    Inc(gNativeLabelEventCount);
    try
      gNativeLabelEventName := ReadNativeAccName(aHwnd);
    except
      on E: Exception do
      begin
        gNativeLabelEventName := E.ClassName + ': ' + E.Message;
      end;
    end;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesFollowAdjacentLabel(aMemo: Boolean);
var
  lFixture: TNativeLabelRuntimeFixture;
  lHook: THandle;
  lInput: TCustomEdit;
  lLabel: TLabel;
  lLabelLeft: Integer;
  lNativeAccName: string;
  lNativeUiaName: string;
  lOldWindow: HWND;
  lWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    if aMemo then
    begin
      lInput := TMemo.Create(lFixture.Form);
    end else begin
      lInput := TEdit.Create(lFixture.Form);
    end;
    lInput.Parent := lFixture.Form;
    lInput.SetBounds(160, 80, 120, 24);
    lInput.Text := 'Input value';
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.AutoSize := False;
    lLabel.Caption := '&Name';
    if aMemo then
    begin
      lLabel.SetBounds(160, 58, 60, 16);
    end else begin
      lLabel.SetBounds(94, 84, 60, 16);
    end;
    lLabelLeft := lLabel.Left;

    lWindow := lInput.Handle;
    lNativeAccName := ReadNativeAccName(lWindow);
    lNativeUiaName := ReadNativeUiaName(lWindow);
    TAccessibilityManager.SetNativeLabelNames(False);
    lFixture.Install(False);
    lFixture.CheckCalls([], []);
    Assert.AreEqual(lNativeAccName, ReadNativeAccName(lWindow), 'Opted-out native name');
    TAccessibilityManager.Uninstall;
    TAccessibilityManager.SetNativeLabelNames(True);

    lFixture.Install(False);
    AssertNativeLabelWindowRoutes(lWindow);
    Assert.AreEqual('Name', ReadNativeAccName(lWindow), 'Installed adjacent label MSAA name');
    Assert.AreEqual('Name', ReadNativeUiaName(lWindow), 'Installed adjacent label UIA name');
    lFixture.CheckCalls([lWindow], []);

    gNativeLabelEventWindow := lWindow;
    gNativeLabelEventCount := 0;
    gNativeLabelEventName := '';
    lHook := SetWinEventHook(EVENT_OBJECT_NAMECHANGE, EVENT_OBJECT_NAMECHANGE,
      FindHInstance(@ReadNameFromNativeWinEvent), ReadNameFromNativeWinEvent, GetCurrentProcessId,
      GetCurrentThreadId, WINEVENT_INCONTEXT);
    Assert.IsTrue(lHook <> 0, 'The name WinEvent recorder must be installed');
    try
      lLabel.Caption := '&New name';
      RunNativeLabelIdle;
      lFixture.CheckCalls([lWindow], []);
      Assert.AreEqual(1, gNativeLabelEventCount, 'One name event after changing the caption');
      Assert.AreEqual('New name', gNativeLabelEventName);
      Assert.AreEqual('New name', ReadNativeUiaName(lWindow));
      RunNativeLabelIdle;
      lFixture.CheckCalls([], []);
      Assert.AreEqual(1, gNativeLabelEventCount, 'Stable idle must not repeat the name event');

      lLabel.Left := 0;
      RunNativeLabelIdle;
      lFixture.CheckCalls([], [lWindow]);
      Assert.AreEqual(lNativeAccName, ReadNativeAccName(lWindow), 'Label moved out of range');
      Assert.AreEqual(lNativeUiaName, ReadNativeUiaName(lWindow));
      lLabel.Left := lLabelLeft;
      RunNativeLabelIdle;
      lFixture.CheckCalls([lWindow], []);

      lLabel.Hide;
      RunNativeLabelIdle;
      lFixture.CheckCalls([], [lWindow]);
      Assert.AreEqual(lNativeAccName, ReadNativeAccName(lWindow), 'Hidden adjacent label');
      Assert.AreEqual(lNativeUiaName, ReadNativeUiaName(lWindow));
      lLabel.Show;
      RunNativeLabelIdle;
      lFixture.CheckCalls([lWindow], []);
    finally
      UnhookWinEvent(lHook);
      gNativeLabelEventWindow := 0;
      gNativeLabelEventName := '';
    end;

    lOldWindow := lWindow;
    TWinControlAccess(lInput).RecreateWnd;
    lWindow := lInput.Handle;
    Assert.AreNotEqual(lOldWindow, lWindow);
    Assert.IsFalse(IsWindow(lOldWindow));
    AssertNativeLabelWindowRoutes(lWindow);
    Assert.AreEqual('New name', ReadNativeAccName(lWindow), 'Replacement HWND before idle');
    Assert.AreEqual('New name', ReadNativeUiaName(lWindow));
    lFixture.CheckCalls([lWindow], [lOldWindow]);
    RunNativeLabelIdle;
    lFixture.CheckCalls([], []);
    TAccessibilityManager.Uninstall;
    lFixture.CheckCalls([], [lWindow]);
    Assert.AreEqual(lNativeAccName, ReadNativeAccName(lWindow), 'Native name after uninstall');
    Assert.AreEqual(lNativeUiaName, ReadNativeUiaName(lWindow));
  finally
    TAccessibilityManager.SetNativeLabelNames(True);
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesDoNotInferWithUnusableExplicitLabel(aMemo: Boolean;
  aScenario: Integer);
var
  lExplicitLabel: TLabel;
  lFixture: TNativeLabelRuntimeFixture;
  lInput: TCustomEdit;
  lInputProvider: IRawElementProviderSimple;
  lLabelProvider: IRawElementProviderSimple;
  lLookup: IAccessibilityVclProviderLookup;
  lNativeAccName: string;
  lNativeUiaName: string;
  lNeighbour: TLabel;
  lPanel: TPanel;
  lRootProvider: IRawElementProviderSimple;
  lValue: OleVariant;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    if aMemo then
    begin
      lInput := TMemo.Create(lFixture.Form);
    end else begin
      lInput := TEdit.Create(lFixture.Form);
    end;
    lInput.Parent := lFixture.Form;
    lInput.SetBounds(160, 80, 120, 24);

    lNeighbour := TLabel.Create(lFixture.Form);
    lNeighbour.Parent := lFixture.Form;
    lNeighbour.AutoSize := False;
    lNeighbour.SetBounds(74, 84, 80, 16);
    lNeighbour.Caption := '(required)';

    lExplicitLabel := TLabel.Create(lFixture.Form);
    lExplicitLabel.Parent := lFixture.Form;
    lExplicitLabel.SetBounds(30, 12, 80, 16);
    lExplicitLabel.Caption := 'Customer';
    lExplicitLabel.FocusControl := lInput;
    case aScenario of
      0: lExplicitLabel.Hide;
      1: lExplicitLabel.Caption := '';
      2:
        begin
          lPanel := TPanel.Create(lFixture.Form);
          lPanel.Parent := lFixture.Form;
          lPanel.SetBounds(0, 110, 200, 80);
          lExplicitLabel.Parent := lPanel;
        end;
    end;

    lNativeAccName := ReadNativeAccName(lInput.Handle);
    lNativeUiaName := ReadNativeUiaName(lInput.Handle);
    lFixture.Install(False);

    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lFixture.Form, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lInput, lInputProvider));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lNeighbour, lLabelProvider));
    Assert.IsTrue(ElementProviderProperty(lInputProvider, UIA_LabeledByPropertyId) = lLabelProvider,
      'The framework fragment keeps its inferred relationship');
    Assert.AreEqual(S_OK, lInputProvider.GetPropertyValue(UIA_NamePropertyId, lValue));
    Assert.AreEqual('(required)', string(lValue), 'The framework fragment keeps its inferred name');

    Assert.AreEqual(lNativeAccName, ReadNativeAccName(lInput.Handle), 'An explicit link blocks native MSAA inference');
    Assert.AreEqual(lNativeUiaName, ReadNativeUiaName(lInput.Handle), 'An explicit link blocks native UIA inference');
    lFixture.CheckCalls([], []);

    lExplicitLabel.FocusControl := nil;
    RunNativeLabelIdle;
    Assert.AreEqual('(required)', ReadNativeAccName(lInput.Handle), 'Removing the link permits inference');
    lFixture.CheckCalls([lInput.Handle], []);
    lExplicitLabel.FocusControl := lInput;
    RunNativeLabelIdle;
    Assert.AreEqual(lNativeAccName, ReadNativeAccName(lInput.Handle), 'Adding the link clears the inferred name');
    lFixture.CheckCalls([], [lInput.Handle]);
  finally
    lFixture.Free;
  end;
end;

function AgentBridgeControlName(aControl: TWinControl): string;
var
  lControl: TJSONObject;
  lMap: TJSONObject;
  lTarget: string;
begin
  lTarget := UIntToStr(NativeUInt(GetParentForm(aControl).Handle));
  lMap := TJSONObject.ParseJSONValue(TAccessibilityAgentBridge.Execute(
    '{"cmd":"form.map","target":"handle","handle":' + lTarget +
    ',"includeAccessibility":true,"visibleOnly":false}')) as TJSONObject;
  try
    Assert.IsNotNull(lMap);
    Assert.IsTrue(lMap.GetValue<Boolean>('ok'));
    for var lItem in lMap.GetValue<TJSONArray>('controls') do
    begin
      lControl := lItem as TJSONObject;
      if lControl.GetValue<string>('name') = aControl.Name then
      begin
        Exit(lControl.GetValue<string>('accessibleName'));
      end;
    end;
    Assert.Fail('Agent bridge map must contain the input');
    Result := '';
  finally
    lMap.Free;
  end;
end;

procedure TAccessibilityManagerTests.ScannerLabelCompatibilityPreservesFrameworkAndAgentNames(aInput: Integer);
var
  lFixture: TNativeLabelRuntimeFixture;
  lInput: TWinControl;
  lInputProvider: IRawElementProviderSimple;
  lBefore: string;
  lAfter: string;
  lLinked: TLabel;
  lLookup: IAccessibilityVclProviderLookup;
  lNeighbour: TLabel;
  lOwner: TEdit;
  lRootProvider: IRawElementProviderSimple;

  function ReadOutputs: string;
  var
    lLabel: IRawElementProviderSimple;
    lInputName: OleVariant;
    lLabelName: OleVariant;
  begin
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lFixture.Form, lRootProvider));
    Assert.IsTrue(Supports(lRootProvider, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsTrue(lLookup.TryFindProviderForControl(lInput, lInputProvider), 'Framework input fragment');
    Assert.AreEqual(S_OK, lInputProvider.GetPropertyValue(UIA_NamePropertyId, lInputName), 'Framework Name query');
    lLabel := ElementProviderProperty(lInputProvider, UIA_LabeledByPropertyId);
    if lLabel = nil then
    begin
      lLabelName := '<none>';
    end else begin
      Assert.AreEqual(S_OK, lLabel.GetPropertyValue(UIA_NamePropertyId, lLabelName), 'LabeledBy Name query');
    end;
    Result := string(lInputName) + ' | ' + string(lLabelName) + ' | ' + AgentBridgeControlName(lInput);
  end;

begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    case aInput of
      0: lInput := TEdit.Create(lFixture.Form);
      1: lInput := TMemo.Create(lFixture.Form);
      2: lInput := TRichEdit.Create(lFixture.Form);
      3:
        begin
          lInput := TLabeledEdit.Create(lFixture.Form);
          (lInput as TLabeledEdit).EditLabel.Caption := '';
        end;
      4, 5:
        begin
          lInput := TComboBox.Create(lFixture.Form);
          if aInput = 5 then
          begin
            (lInput as TComboBox).Style := csDropDownList;
          end;
        end;
      else
        raise EArgumentOutOfRangeException.Create('aInput');
    end;
    lInput.Name := 'Input';
    lInput.Hint := '|Additional information';
    lInput.Parent := lFixture.Form;
    lInput.SetBounds(160, 80, 120, 24);
    lOwner := TEdit.Create(lFixture.Form);
    lOwner.Parent := lFixture.Form;
    lOwner.SetBounds(160, 16, 120, 24);

    lLinked := TLabel.Create(lFixture.Form);
    lLinked.Parent := lFixture.Form;
    lLinked.AutoSize := False;
    lLinked.SetBounds(74, 84, 80, 16);
    lLinked.Caption := 'Linked';
    lLinked.FocusControl := lOwner;
    lNeighbour := TLabel.Create(lFixture.Form);
    lNeighbour.Parent := lFixture.Form;
    lNeighbour.AutoSize := False;
    lNeighbour.BoundsRect := lLinked.BoundsRect;
    lNeighbour.Caption := 'Neighbour';
    lNeighbour.Hide;

    lInput.HandleNeeded;
    lFixture.Install;
    lBefore := ReadOutputs;
    lInputProvider := nil;
    lLookup := nil;
    lRootProvider := nil;
    TAccessibilityManager.Uninstall;
    lNeighbour.Show;
    lFixture.Install;
    lAfter := ReadOutputs;
    Assert.AreEqual('Linked | Linked | Linked -> Input | <none> | Input', lBefore + ' -> ' + lAfter,
      'Framework Name | LabeledBy Name | agent accessibleName, with the linked label alone then with a tie');
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesSelectUnambiguousUnlinkedLabel;
var
  lFirst: TEdit;
  lFixture: TNativeLabelRuntimeFixture;
  lLinked: TLabel;
  lNativeSecond: string;
  lNeighbour: TLabel;
  lSecond: TEdit;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lFirst := TEdit.Create(lFixture.Form);
    lFirst.Parent := lFixture.Form;
    lFirst.SetBounds(160, 16, 120, 24);
    lSecond := TEdit.Create(lFixture.Form);
    lSecond.Parent := lFixture.Form;
    lSecond.SetBounds(160, 80, 120, 24);
    lLinked := TLabel.Create(lFixture.Form);
    lLinked.Parent := lFixture.Form;
    lLinked.AutoSize := False;
    lLinked.SetBounds(94, 84, 60, 16);
    lLinked.Caption := 'Linked';
    lLinked.FocusControl := lFirst;
    lNeighbour := TLabel.Create(lFixture.Form);
    lNeighbour.Parent := lFixture.Form;
    lNeighbour.AutoSize := False;
    lNeighbour.BoundsRect := lLinked.BoundsRect;
    lNeighbour.Caption := 'Neighbour';
    lNeighbour.Hide;
    lFirst.HandleNeeded;
    lNativeSecond := ReadNativeAccName(lSecond.Handle);

    lFixture.Install(False);
    lFixture.CheckCalls([lFirst.Handle], []);
    Assert.AreEqual('Linked', ReadNativeAccName(lFirst.Handle));
    Assert.AreEqual(lNativeSecond, ReadNativeAccName(lSecond.Handle), 'Label points to the first input');

    lNeighbour.Show;
    RunNativeLabelIdle;
    lFixture.CheckCalls([lSecond.Handle], []);
    Assert.AreEqual('Neighbour', ReadNativeAccName(lSecond.Handle), 'Exclude the linked label from the tie');

    lLinked.FocusControl := lSecond;
    RunNativeLabelIdle;
    lFixture.CheckCalls([lSecond.Handle], [lFirst.Handle]);
    Assert.AreEqual('Linked', ReadNativeAccName(lSecond.Handle), 'Explicit link wins over the adjacent label');

    lLinked.FocusControl := nil;
    RunNativeLabelIdle;
    lFixture.CheckCalls([], [lSecond.Handle]);
    Assert.AreEqual(lNativeSecond, ReadNativeAccName(lSecond.Handle), 'Equal scores leave Windows naming in place');
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesUpdateBeforeNameWinEvent;
var
  lEdit: TLabeledEdit;
  lFixture: TNativeLabelRuntimeFixture;
  lHook: THandle;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lEdit := AddBoundNativeEdit(lFixture.Form, 'Before');
    gNativeLabelEventWindow := lEdit.Handle;
    lFixture.Install;
    gNativeLabelEventCount := 0;
    gNativeLabelEventName := '';
    lHook := SetWinEventHook(EVENT_OBJECT_NAMECHANGE, EVENT_OBJECT_NAMECHANGE,
      FindHInstance(@ReadNameFromNativeWinEvent), ReadNameFromNativeWinEvent, GetCurrentProcessId,
      GetCurrentThreadId, WINEVENT_INCONTEXT);
    Assert.IsTrue(lHook <> 0, 'The name WinEvent recorder must be installed');
    try
      lEdit.EditLabel.Caption := '&After';
      RunNativeLabelIdle;
      Assert.AreEqual(1, gNativeLabelEventCount, 'Exactly one native name WinEvent');
      Assert.AreEqual('After', gNativeLabelEventName, 'MSAA name at WinEvent dispatch');
      Assert.AreEqual('After', ReadNativeAccName(lEdit.Handle));
      Assert.AreEqual('After', ReadNativeUiaName(lEdit.Handle));
      lFixture.CheckCalls([lEdit.Handle], []);
    finally
      UnhookWinEvent(lHook);
      gNativeLabelEventWindow := 0;
      gNativeLabelEventName := '';
    end;
  finally
    lFixture.Free;
  end;
end;

function AddNativeLabelCollection(aForm: TForm; aCollection: TNativeLabelCollection): TWinControl;
const
  cClasses: array[TNativeLabelCollection] of TWinControlClass = (TListBox, TCheckListBox, TTreeView, TListView);
begin
  Result := cClasses[aCollection].Create(aForm);
  Result.Parent := aForm;
  Result.SetBounds(aForm.ScaleValue(160), aForm.ScaleValue(80), aForm.ScaleValue(120), aForm.ScaleValue(80));
end;

procedure TAccessibilityManagerTests.NativeLabelNamesFollowNativeCollectionLabel(
  aCollection: TNativeLabelCollection);
var
  lControl: TWinControl;
  lFixture: TNativeLabelRuntimeFixture;
  lHook: THandle;
  lLabel: TLabel;
  lOldWindow: HWND;
  lReplacement: TLabel;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lControl := AddNativeLabelCollection(lFixture.Form, aCollection);
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.Caption := '&Items';
    lLabel.FocusControl := lControl;
    lControl.HandleNeeded;
    AssertNativeLabelWindowRoutes(lControl.Handle);
    Assert.AreEqual('', ReadNativeUiaName(lControl.Handle), 'Native UIA name with a linked VCL label');

    lFixture.Install(False);
    AssertNativeLabelWindowRoutes(lControl.Handle);
    Assert.AreEqual('Items', ReadNativeUiaName(lControl.Handle), 'Installed native UIA name');
    Assert.AreEqual('Items', ReadNativeAccName(lControl.Handle), 'Installed native MSAA name');
    lOldWindow := lControl.Handle;
    lFixture.CheckCalls([lOldWindow], []);

    lLabel.FocusControl := nil;
    RunNativeLabelIdle;
    Assert.AreEqual('', ReadNativeUiaName(lOldWindow), 'Native name without a label');
    lFixture.CheckCalls([], [lOldWindow]);

    lReplacement := TLabel.Create(lFixture.Form);
    lReplacement.Parent := lFixture.Form;
    lReplacement.Caption := 'Replacement';
    lReplacement.FocusControl := lControl;
    RunNativeLabelIdle;
    Assert.AreEqual('Replacement', ReadNativeUiaName(lOldWindow));
    lFixture.CheckCalls([lOldWindow], []);

    gNativeLabelEventWindow := lOldWindow;
    gNativeLabelEventCount := 0;
    lHook := SetWinEventHook(EVENT_OBJECT_NAMECHANGE, EVENT_OBJECT_NAMECHANGE,
      FindHInstance(@ReadNameFromNativeWinEvent), ReadNameFromNativeWinEvent, GetCurrentProcessId,
      GetCurrentThreadId, WINEVENT_INCONTEXT);
    Assert.IsTrue(lHook <> 0, 'The name WinEvent recorder must be installed');
    try
      lReplacement.Caption := '&Renamed';
      RunNativeLabelIdle;
      lFixture.CheckCalls([lOldWindow], []);
      Assert.AreEqual(1, gNativeLabelEventCount, 'Exactly one name WinEvent for the label caption change');
      Assert.AreEqual('Renamed', gNativeLabelEventName, 'MSAA name at WinEvent dispatch');
      Assert.AreEqual('Renamed', ReadNativeUiaName(lOldWindow));
    finally
      UnhookWinEvent(lHook);
      gNativeLabelEventWindow := 0;
      gNativeLabelEventName := '';
    end;

    TWinControlAccess(lControl).RecreateWnd;
    lControl.HandleNeeded;
    Assert.AreNotEqual(lOldWindow, lControl.Handle);
    Assert.IsFalse(IsWindow(lOldWindow));
    AssertNativeLabelWindowRoutes(lControl.Handle);
    Assert.AreEqual('Renamed', ReadNativeUiaName(lControl.Handle), 'Replacement HWND before idle');
    lFixture.CheckCalls([lControl.Handle], [lOldWindow]);
    RunNativeLabelIdle;
    lFixture.CheckCalls([], []);

    TAccessibilityManager.Uninstall;
    lFixture.CheckCalls([], [lControl.Handle]);
    Assert.AreEqual('', ReadNativeUiaName(lControl.Handle), 'Native UIA name after uninstall');
    Assert.AreEqual('', ReadNativeAccName(lControl.Handle), 'Native MSAA name after uninstall');
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesInferOnlyUnambiguousCollectionLabel(
  aCollection: TNativeLabelCollection);
var
  lAdjacent: TLabel;
  lControl: TWinControl;
  lExplicit: TLabel;
  lFixture: TNativeLabelRuntimeFixture;
  lTie: TLabel;
  lWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lControl := AddNativeLabelCollection(lFixture.Form, aCollection);
    lWindow := lControl.Handle;
    lAdjacent := TLabel.Create(lFixture.Form);
    lAdjacent.Parent := lFixture.Form;
    lAdjacent.AutoSize := False;
    lAdjacent.SetBounds(lControl.Left, lControl.Top - lFixture.Form.ScaleValue(24),
      lFixture.Form.ScaleValue(100), lFixture.Form.ScaleValue(16));
    lAdjacent.Caption := '&Adjacent';
    lExplicit := TLabel.Create(lFixture.Form);
    lExplicit.Parent := lFixture.Form;
    lExplicit.Caption := 'Explicit';
    lExplicit.FocusControl := lControl;

    lFixture.Install(False);
    Assert.AreEqual('Explicit', ReadNativeUiaName(lWindow), 'Explicit link wins over the adjacent label');
    lFixture.CheckCalls([lWindow], []);

    lExplicit.Visible := False;
    RunNativeLabelIdle;
    Assert.AreEqual('', ReadNativeUiaName(lWindow), 'A hidden explicit link blocks adjacency');
    lFixture.CheckCalls([], [lWindow]);

    lExplicit.FocusControl := nil;
    RunNativeLabelIdle;
    Assert.AreEqual('Adjacent', ReadNativeUiaName(lWindow), 'An unlinked label above the control is inferred');
    lFixture.CheckCalls([lWindow], []);

    lTie := TLabel.Create(lFixture.Form);
    lTie.Parent := lFixture.Form;
    lTie.AutoSize := False;
    lTie.BoundsRect := lAdjacent.BoundsRect;
    lTie.Caption := 'Tie';
    RunNativeLabelIdle;
    Assert.AreEqual('', ReadNativeUiaName(lWindow), 'Equal-score labels are ambiguous');
    lFixture.CheckCalls([], [lWindow]);

    lTie.Visible := False;
    RunNativeLabelIdle;
    Assert.AreEqual('Adjacent', ReadNativeUiaName(lWindow));
    lFixture.CheckCalls([lWindow], []);

    lControl.Top := lControl.Top + lFixture.Form.ScaleValue(56);
    RunNativeLabelIdle;
    Assert.AreEqual('', ReadNativeUiaName(lWindow), 'Moving the control outside the inference range clears its name');
    lFixture.CheckCalls([], [lWindow]);

    lControl.Top := lControl.Top - lFixture.Form.ScaleValue(56);
    RunNativeLabelIdle;
    Assert.AreEqual('Adjacent', ReadNativeUiaName(lWindow));
    lFixture.CheckCalls([lWindow], []);
    TAccessibilityManager.Uninstall;
    lFixture.CheckCalls([], [lWindow]);

    TAccessibilityManager.SetNativeLabelNames(False);
    lFixture.Install(False);
    AssertNativeLabelWindowRoutes(lWindow);
    Assert.AreEqual('', ReadNativeUiaName(lWindow), 'Opt-out leaves the native name alone');
    lFixture.CheckCalls([], []);
  finally
    lFixture.Free;
    TAccessibilityManager.SetNativeLabelNames(True);
  end;
end;

procedure TAccessibilityManagerTests.NativeLabeledListNavigationDoesNotSynchronize(
  aCollection: TNativeLabelCollection);
var
  lFixture: TNativeLabelRuntimeFixture;
  lLabel: TLabel;
  lList: TCustomListBox;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lScanMetrics: TAccessibilityScannerMetrics;
  lWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.EnableScannerMetrics;
  try
    lList := AddNativeLabelCollection(lFixture.Form, aCollection) as TCustomListBox;
    lList.Items.AddStrings(['One', 'Two', 'Three']);
    lList.ItemIndex := 0;
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.Caption := 'Items';
    lLabel.FocusControl := lList;
    lWindow := lList.Handle;
    lFixture.Install(False);
    Assert.AreEqual('Items', ReadNativeUiaName(lWindow));
    lFixture.CheckCalls([lWindow], []);

    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetScannerMetrics;
    for var i := 1 to 2 do
    begin
      SendMessage(lWindow, WM_KEYDOWN, VK_DOWN, 0);
      Assert.AreEqual<Integer>(i, lList.ItemIndex, 'Native navigation advances the selection');
      Assert.AreEqual<LRESULT>(0, SendMessage(lWindow, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));
      Assert.AreEqual<LRESULT>(0, SendMessage(lWindow, WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
      RunNativeLabelIdle;
    end;

    lFixture.CheckCalls([], []);
    Assert.AreEqual(0, TAccessibilityDiagnosticsInternals.NativeLabelNameSynchronizationCount);
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.ProviderGetPatternProviderCount);
    Assert.AreEqual(0, lMetrics.ProviderGetPropertyValueCount);
    Assert.AreEqual(0, lMetrics.ProviderEventBatchCount);
    lScanMetrics := TAccessibilityDiagnostics.ScannerMetrics;
    Assert.AreEqual(0, lScanMetrics.SortedChildrenCallCount, 'No control tree scan');
    Assert.AreEqual(0, lScanMetrics.FlattenedNodesBuildCount, 'No provider tree rebuild');
    Assert.AreEqual(0, lScanMetrics.FlattenedNodesSnapshotCount, 'No provider tree snapshot');
  finally
    TAccessibilityDiagnostics.DisableScannerMetrics;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeCollectionLabelsResizeWithoutRescan(
  aCollection: TNativeLabelCollection; aScenario: Integer);
const
  cResizeSteps = 5;
var
  lControl: TWinControl;
  lFixture: TNativeLabelRuntimeFixture;
  lLabel: TLabel;
  lMetrics: TAccessibilityScannerMetrics;
  lSamples: string;
  lSynchronizations: Integer;
  lTotalScans: Integer;
  lWidth: Integer;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  TAccessibilityDiagnostics.EnableScannerMetrics;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  try
    lFixture.Form.ClientWidth := lFixture.Form.ScaleValue(400);
    lControl := AddNativeLabelCollection(lFixture.Form, aCollection);
    lControl.HandleNeeded;
    if aScenario = 0 then
    begin
      lControl.Align := alClient;
    end else
    begin
      lLabel := TLabel.Create(lFixture.Form);
      lLabel.Parent := lFixture.Form;
      lLabel.Caption := 'Items';
      lLabel.Left := lControl.Left;
      lLabel.Top := lControl.Top - lFixture.Form.ScaleValue(24);
      if aScenario = 2 then
      begin
        lLabel.Top := lControl.Top + lFixture.Form.ScaleValue(100);
      end else if aScenario = 3 then
      begin
        lLabel.FocusControl := lControl;
      end;
    end;
    TAccessibilityManager.SetNativeLabelNames(aScenario <> 1);
    lFixture.Install;
    lSamples := '';
    lTotalScans := 0;
    lSynchronizations := 0;
    for var i := 1 to cResizeSteps do
    begin
      TAccessibilityDiagnostics.ResetScannerMetrics;
      TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
      if aScenario = 0 then
      begin
        lFixture.Form.ClientWidth := lFixture.Form.ClientWidth + lFixture.Form.ScaleValue(4);
      end else begin
        lWidth := lControl.Width + lFixture.Form.ScaleValue(4);
        lControl.SetBounds(lControl.Left + lFixture.Form.ScaleValue(2), lControl.Top, lWidth, lControl.Height);
      end;
      RunNativeLabelIdle;
      lMetrics := TAccessibilityDiagnostics.ScannerMetrics;
      lSynchronizations := lSynchronizations + TAccessibilityDiagnosticsInternals.NativeLabelNameSynchronizationCount;
      lTotalScans := lTotalScans + lMetrics.SortedChildrenCallCount;
      lSamples := lSamples + Format(' %d=%d/%d', [i,
        TAccessibilityDiagnosticsInternals.NativeLabelNameSynchronizationCount, lMetrics.SortedChildrenCallCount]);
    end;
    System.Writeln(Format('COLLECTION_RESIZE class=%s scenario=%d sync/sort per step:%s',
      [lControl.ClassName, aScenario, lSamples]));
    Assert.AreEqual(0, lSynchronizations, 'No scan revisions during five move/resize steps');
    Assert.AreEqual(0, lTotalScans, 'No scanning during five move/resize steps');
    lFixture.CheckCalls([], []);
  finally
    TAccessibilityDiagnostics.DisableScannerMetrics;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lFixture.Free;
    TAccessibilityManager.SetNativeLabelNames(True);
  end;
end;

procedure TAccessibilityManagerTests.NativeCollectionLabelsUpgradePopulatedListHook(aCollection: TNativeLabelCollection);
var
  lFixture: TNativeLabelRuntimeFixture;
  lFragmentHook: TMethod;
  lHook: THandle;
  lLabel: TLabel;
  lLifetimeHook: TMethod;
  lList: TCustomListBox;
  lLookup: IAccessibilityVclProviderLookup;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lProbe: TWindowProcProbe;
  lProvider: IRawElementProviderSimple;
  lRoot: IRawElementProviderSimple;
  lWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  lProbe := TWindowProcProbe.Create;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  try
    lList := AddNativeLabelCollection(lFixture.Form, aCollection) as TCustomListBox;
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.Caption := 'Items';
    lLabel.FocusControl := lList;
    lWindow := lList.Handle;
    lFixture.Install(False);
    lFixture.CheckCalls([lWindow], []);
    Assert.AreEqual('Items', ReadNativeUiaName(lWindow));
    Assert.IsTrue(TAccessibilityManagerInternals.TryGetInstalledFormProvider(lFixture.Form, lRoot));
    Assert.IsTrue(Supports(lRoot, IAccessibilityVclProviderLookup, lLookup));
    Assert.IsFalse(lLookup.TryFindProviderForControl(lList, lProvider), 'An empty list has no framework fragment');
    lLifetimeHook := TMethod(lList.WindowProc);
    // Keep the old hook chained so its object address cannot be reused by the replacement.
    lProbe.Prior := lList.WindowProc;
    lList.WindowProc := lProbe.WindowProc;

    lList.Items.AddStrings(['One', 'Two', 'Three']);
    lList.ItemIndex := 0;
    TPanel.Create(lFixture.Form).Parent := lFixture.Form;
    RunNativeLabelIdle;
    Assert.IsTrue(lLookup.TryFindProviderForControl(lList, lProvider), 'The populated list has a framework fragment');
    lFragmentHook := TMethod(lList.WindowProc);
    Assert.IsTrue((lFragmentHook.Data <> lLifetimeHook.Data) and (lFragmentHook.Data <> Pointer(lProbe)),
      'The provider hook is installed above the forwarding probe and the retired lifetime hook');
    lFixture.CheckCalls([], []);
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    SendMessage(lWindow, WM_KEYDOWN, VK_DOWN, 0);
    Assert.AreEqual<Integer>(1, lList.ItemIndex);
    AssertNativeLabelWindowRoutes(lWindow);
    RunNativeLabelIdle;
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.ProviderGetPatternProviderCount);
    Assert.AreEqual(0, lMetrics.ProviderGetPropertyValueCount);
    Assert.AreEqual(0, lMetrics.ProviderEventBatchCount);
    lFixture.CheckCalls([], []);

    gNativeLabelEventWindow := lWindow;
    gNativeLabelEventCount := 0;
    lHook := SetWinEventHook(EVENT_OBJECT_NAMECHANGE, EVENT_OBJECT_NAMECHANGE,
      FindHInstance(@ReadNameFromNativeWinEvent), ReadNameFromNativeWinEvent, GetCurrentProcessId,
      GetCurrentThreadId, WINEVENT_INCONTEXT);
    Assert.IsTrue(lHook <> 0, 'The name WinEvent recorder must be installed');
    try
      lLabel.Caption := 'Renamed';
      RunNativeLabelIdle;
      lFixture.CheckCalls([lWindow], []);
      Assert.AreEqual(1, gNativeLabelEventCount, 'Exactly one name WinEvent on the populated list');
      Assert.AreEqual('Renamed', gNativeLabelEventName);
    finally
      UnhookWinEvent(lHook);
      gNativeLabelEventWindow := 0;
      gNativeLabelEventName := '';
    end;
    TWinControlAccess(lList).RecreateWnd;
    lList.HandleNeeded;
    Assert.AreNotEqual(lWindow, lList.Handle);
    AssertNativeLabelWindowRoutes(lList.Handle);
    Assert.AreEqual(3, lList.Items.Count);
    Assert.AreEqual('Renamed', ReadNativeUiaName(lList.Handle), 'The populated replacement HWND is named before idle');
    lFixture.CheckCalls([lList.Handle], [lWindow]);
  finally
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lFixture.Free;
    lProbe.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeCollectionLabelsFollowTreeAcrossInstalledForms(aSourceFirst: Boolean);
var
  lAfterIdle: string;
  lBeforeIdle: string;
  lDestination: TForm;
  lDestinationLabel: TLabel;
  lFixture: TNativeLabelRuntimeFixture;
  lOther: TForm;
  lSource: TForm;
  lSourceLabel: TLabel;
  lTree: TWinControl;
  lWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  lOther := TForm.CreateNew(nil);
  try
    if aSourceFirst then
    begin
      lSource := lFixture.Form;
      lDestination := lOther;
    end else begin
      lSource := lOther;
      lDestination := lFixture.Form;
    end;
    lTree := AddNativeLabelCollection(lSource, nlcTreeView);
    lSourceLabel := TLabel.Create(lSource);
    lSourceLabel.Parent := lSource;
    lSourceLabel.Caption := 'Source';
    lSourceLabel.FocusControl := lTree;
    lDestinationLabel := TLabel.Create(lDestination);
    lDestinationLabel.Parent := lDestination;
    lDestinationLabel.Caption := 'Destination';
    lTree.HandleNeeded;
    lWindow := lTree.Handle;
    TAccessibilityManager.Install(lSource);
    TAccessibilityManager.Install(lDestination);
    Assert.AreEqual(2, TAccessibilityManagerInternals.InstalledFormCount);
    lFixture.CheckCalls([lWindow], []);
    Assert.AreEqual('Source', ReadNativeUiaName(lWindow));

    lTree.Parent := lDestination;
    lDestinationLabel.FocusControl := lTree;
    lTree.HandleNeeded;
    Assert.AreNotEqual(lWindow, lTree.Handle, 'Cross-form reparent creates a new HWND');
    Assert.IsFalse(IsWindow(lWindow));
    lBeforeIdle := ReadNativeUiaName(lTree.Handle);
    RunNativeLabelIdle;
    lAfterIdle := ReadNativeUiaName(lTree.Handle);
    Assert.AreEqual(' -> Destination', lBeforeIdle + ' -> ' + lAfterIdle,
      'Native name of the new HWND before and after both forms synchronize');
    lFixture.CheckCalls([lTree.Handle], [lWindow]);

    lWindow := lTree.Handle;
    TWinControlAccess(lTree).RecreateWnd;
    lTree.HandleNeeded;
    Assert.AreEqual('Destination', ReadNativeUiaName(lTree.Handle), 'The destination now owns HWND recreation');
    lFixture.CheckCalls([lTree.Handle], [lWindow]);
  finally
    TAccessibilityManager.Uninstall;
    lOther.Free;
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeCollectionLabelsEstablishRuntimeWindowNameSilently;
var
  lCollection: TWinControl;
  lFixture: TNativeLabelRuntimeFixture;
  lHook: THandle;
  lLabel: TLabel;
  lWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lFixture.Install;
    lCollection := AddNativeLabelCollection(lFixture.Form, nlcTreeView);
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.Caption := 'Items';
    lLabel.FocusControl := lCollection;
    lWindow := lCollection.Handle;
    gNativeLabelEventWindow := lWindow;
    gNativeLabelEventCount := 0;
    lHook := SetWinEventHook(EVENT_OBJECT_NAMECHANGE, EVENT_OBJECT_NAMECHANGE,
      FindHInstance(@ReadNameFromNativeWinEvent), ReadNameFromNativeWinEvent, GetCurrentProcessId,
      GetCurrentThreadId, WINEVENT_INCONTEXT);
    Assert.IsTrue(lHook <> 0, 'The name WinEvent recorder must be installed');
    try
      RunNativeLabelIdle;
      Assert.AreEqual('Items', ReadNativeUiaName(lWindow));
      lFixture.CheckCalls([lWindow], []);
      Assert.AreEqual(0, gNativeLabelEventCount, 'Establishing the first name of a new HWND is silent');
      lLabel.Caption := 'Renamed';
      RunNativeLabelIdle;
      Assert.AreEqual(1, gNativeLabelEventCount, 'Exactly one name WinEvent on the subsequent caption change');
      Assert.AreEqual('Renamed', gNativeLabelEventName);
      lFixture.CheckCalls([lWindow], []);
    finally
      UnhookWinEvent(lHook);
      gNativeLabelEventWindow := 0;
      gNativeLabelEventName := '';
    end;
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeMemoLabelFollowsCaptionRelationAndRecreatedWindow;
var
  lFixture: TNativeLabelRuntimeFixture;
  lHook: THandle;
  lLabel: TLabel;
  lMemo: TMemo;
  lNativeAccName: string;
  lNativeUiaName: string;
  lOldWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lMemo := TMemo.Create(lFixture.Form);
    lMemo.Parent := lFixture.Form;
    lMemo.Text := 'Deliver Friday';
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.Caption := 'Notes';
    lLabel.FocusControl := lMemo;
    lOldWindow := lMemo.Handle;
    lNativeAccName := ReadNativeAccName(lOldWindow);
    lNativeUiaName := ReadNativeUiaName(lOldWindow);
    lFixture.Install(False);
    lFixture.CheckCalls([lOldWindow], []);
    Assert.AreEqual('Notes', ReadNativeAccName(lOldWindow));
    Assert.AreEqual('Notes', ReadNativeUiaName(lOldWindow));

    gNativeLabelEventWindow := lOldWindow;
    gNativeLabelEventCount := 0;
    gNativeLabelEventName := '';
    lHook := SetWinEventHook(EVENT_OBJECT_NAMECHANGE, EVENT_OBJECT_NAMECHANGE,
      FindHInstance(@ReadNameFromNativeWinEvent), ReadNameFromNativeWinEvent, GetCurrentProcessId,
      GetCurrentThreadId, WINEVENT_INCONTEXT);
    Assert.IsTrue(lHook <> 0, 'The name WinEvent recorder must be installed');
    try
      lLabel.Caption := '&Updated notes';
      RunNativeLabelIdle;
      lFixture.CheckCalls([lOldWindow], []);
      Assert.AreEqual(1, gNativeLabelEventCount, 'Exactly one memo name WinEvent for a caption change');
      Assert.AreEqual('Updated notes', gNativeLabelEventName);
      Assert.AreEqual('Updated notes', ReadNativeUiaName(lOldWindow));

      gNativeLabelEventCount := 0;
      lLabel.FocusControl := nil;
      RunNativeLabelIdle;
      lFixture.CheckCalls([], [lOldWindow]);
      Assert.AreEqual(1, gNativeLabelEventCount, 'Exactly one memo name WinEvent when the relation is cleared');
      Assert.AreEqual(lNativeAccName, gNativeLabelEventName);
      Assert.AreEqual(lNativeUiaName, ReadNativeUiaName(lOldWindow));

      gNativeLabelEventCount := 0;
      lMemo.Text := 'Text with no label';
      RunNativeLabelIdle;
      Assert.AreEqual(0, gNativeLabelEventCount, 'Editing unlabeled memo content does not announce a new name');
      lFixture.CheckCalls([], []);
    finally
      UnhookWinEvent(lHook);
      gNativeLabelEventWindow := 0;
      gNativeLabelEventName := '';
    end;

    lLabel.FocusControl := lMemo;
    RunNativeLabelIdle;
    lFixture.CheckCalls([lOldWindow], []);
    TWinControlAccess(lMemo).RecreateWnd;
    lMemo.HandleNeeded;
    Assert.AreNotEqual(lOldWindow, lMemo.Handle);
    Assert.IsFalse(IsWindow(lOldWindow));
    AssertNativeLabelWindowRoutes(lMemo.Handle);
    Assert.AreEqual('Updated notes', ReadNativeAccName(lMemo.Handle), 'Replacement memo HWND before idle');
    lFixture.CheckCalls([lMemo.Handle], [lOldWindow]);
    Assert.AreEqual('Updated notes', ReadNativeUiaName(lMemo.Handle));
    RunNativeLabelIdle;
    lFixture.CheckCalls([], []);
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeMemoAnnotationBaselineDoesNotPublishNameChange(aRecreate: Boolean);
var
  lFixture: TNativeLabelRuntimeFixture;
  lHook: THandle;
  lLabel: TLabel;
  lMemo: TMemo;
  lOldWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lMemo := TMemo.Create(lFixture.Form);
    lMemo.Parent := lFixture.Form;
    lMemo.Text := 'Deliver Friday';
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.Caption := 'Notes';
    lLabel.FocusControl := lMemo;
    lOldWindow := lMemo.Handle;
    if aRecreate then
    begin
      lFixture.Recorder.fSetFailure := E_FAIL;
    end;
    lFixture.Install(False);
    lFixture.CheckCalls([lOldWindow], []);
    if aRecreate then
    begin
      Assert.AreEqual('', ReadNativeAccName(lOldWindow), 'The initial annotation must have failed');
      lFixture.Recorder.fSetFailure := S_OK;
      TWinControlAccess(lMemo).RecreateWnd;
      lMemo.HandleNeeded;
      Assert.AreNotEqual(lOldWindow, lMemo.Handle);
      lFixture.CheckCalls([lMemo.Handle], []);
    end;
    Assert.AreEqual('Notes', ReadNativeAccName(lMemo.Handle));
    gNativeLabelEventWindow := lMemo.Handle;
    gNativeLabelEventCount := 0;
    lHook := SetWinEventHook(EVENT_OBJECT_NAMECHANGE, EVENT_OBJECT_NAMECHANGE,
      FindHInstance(@ReadNameFromNativeWinEvent), ReadNameFromNativeWinEvent, GetCurrentProcessId,
      GetCurrentThreadId, WINEVENT_INCONTEXT);
    Assert.IsTrue(lHook <> 0, 'The name WinEvent recorder must be installed');
    try
      lMemo.Width := lMemo.Width + 10;
      lMemo.Text := 'Deliver Tuesday';
      RunNativeLabelIdle;
      Assert.AreEqual(0, gNativeLabelEventCount, 'The memo label did not change after annotation');
      Assert.AreEqual('Notes', ReadNativeAccName(lMemo.Handle));
      lFixture.CheckCalls([], []);
    finally
      UnhookWinEvent(lHook);
      gNativeLabelEventWindow := 0;
      gNativeLabelEventName := '';
    end;
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeMemoTextChangeUsesOnlyNativeValueEvents;
var
  lApi: IManagerTestUiaApi;
  lForm: TForm;
  lMemo: TMemo;
  lWinEvents: TWinEventRecorder;
begin
  ResetManager;
  lApi := TManagerTestUiaApi.Create;
  lApi.SetClientsAreListening(True);
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lWinEvents := TWinEventRecorder.Create;
  TAccessibilityManagerInternals.SetWinEventSink(lWinEvents); //PALOFF WARN53 test retains the concrete recorder
  lForm := TForm.CreateNew(nil);
  try
    lMemo := TMemo.Create(lForm);
    lMemo.Parent := lForm;
    lMemo.Text := 'Deliver Friday';
    lMemo.HandleNeeded;
    TAccessibilityManager.Install(lForm);
    Assert.AreEqual(0, lWinEvents.Calls);
    Assert.AreEqual(0, lApi.PropertyChangedCalls);

    lMemo.Text := 'Deliver Tuesday';
    RunNativeLabelIdle;
    Assert.IsTrue((lWinEvents.Calls = 0) and (lApi.PropertyChangedCalls = 0),
      Format('Memo text emitted %d framework WinEvents (last $%x) and %d UIA property changes (last %d).',
        [lWinEvents.Calls, lWinEvents.LastEvent, lApi.PropertyChangedCalls, lApi.LastPropertyChangedPropertyId]));
  finally
    lForm.Free;
    ResetManager;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesFollowLabelRelation(aFreeLabel: Boolean);
var
  lFirst: TEdit;
  lFixture: TNativeLabelRuntimeFixture;
  lLabel: TLabel;
  lNativeFirst: string;
  lNativeSecond: string;
  lSecond: TEdit;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lFirst := TEdit.Create(lFixture.Form);
    lFirst.Parent := lFixture.Form;
    lSecond := TEdit.Create(lFixture.Form);
    lSecond.Parent := lFixture.Form;
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.Caption := 'Account';
    lLabel.FocusControl := lFirst;
    lNativeFirst := ReadNativeAccName(lFirst.Handle);
    lNativeSecond := ReadNativeAccName(lSecond.Handle);
    lFixture.Install;
    Assert.AreEqual('Account', ReadNativeAccName(lFirst.Handle));

    if aFreeLabel then
    begin
      lLabel.Free;
      RunNativeLabelIdle;
      Assert.AreEqual(lNativeFirst, ReadNativeAccName(lFirst.Handle), 'After label destruction');
      lFixture.CheckCalls([], [lFirst.Handle]);
      Exit;
    end;

    lLabel.FocusControl := lSecond;
    RunNativeLabelIdle;
    Assert.AreEqual(lNativeFirst, ReadNativeAccName(lFirst.Handle), 'Previous focus target');
    Assert.AreEqual('Account', ReadNativeAccName(lSecond.Handle), 'New focus target');
    lFixture.CheckCalls([lSecond.Handle], [lFirst.Handle]);

    lLabel.Hide;
    RunNativeLabelIdle;
    Assert.AreEqual(lNativeSecond, ReadNativeAccName(lSecond.Handle), 'Hidden label');
    lFixture.CheckCalls([], [lSecond.Handle]);

    lLabel.Show;
    RunNativeLabelIdle;
    Assert.AreEqual('Account', ReadNativeAccName(lSecond.Handle), 'Shown label');
    lFixture.CheckCalls([lSecond.Handle], []);
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesFollowBoundCaption;
var
  lEdit: TLabeledEdit;
  lFixture: TNativeLabelRuntimeFixture;
  lNativeName: string;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lEdit := AddBoundNativeEdit(lFixture.Form, 'Reference');
    lNativeName := ReadNativeAccName(lEdit.Handle);
    lFixture.Install;
    Assert.AreEqual('Reference', ReadNativeAccName(lEdit.Handle));

    lEdit.EditLabel.Caption := '';
    RunNativeLabelIdle;
    Assert.AreEqual(lNativeName, ReadNativeAccName(lEdit.Handle), 'Empty EditLabel caption');
    lFixture.CheckCalls([], [lEdit.Handle]);

    lEdit.EditLabel.Caption := 'Reference';
    RunNativeLabelIdle;
    Assert.AreEqual('Reference', ReadNativeAccName(lEdit.Handle), 'Restored EditLabel caption');
    lFixture.CheckCalls([lEdit.Handle], []);
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesRetainFailedClear(aBatchFails: Boolean;
  aRecovery: TNativeLabelClearRecovery);
var
  lEdit: TLabeledEdit;
  lFixture: TNativeLabelRuntimeFixture;
  lNativeName: string;
  lWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lEdit := AddBoundNativeEdit(lFixture.Form, 'Reference');
    lEdit.Text := 'Reference value';
    lWindow := lEdit.Handle;
    lNativeName := ReadNativeAccName(lWindow);
    lFixture.Install;
    Assert.AreEqual('Reference', ReadNativeAccName(lWindow));

    if aBatchFails then
    begin
      lFixture.Recorder.fBeginFailure := E_FAIL;
    end else begin
      lFixture.Recorder.fClearFailure := E_FAIL;
    end;
    lEdit.EditLabel.Caption := '';
    RunNativeLabelIdle;
    Assert.AreEqual('Reference', ReadNativeAccName(lWindow), 'Failed clear leaves the old native name');
    if aBatchFails then
    begin
      Assert.AreEqual(1, lFixture.Recorder.fBeginCalls);
      Assert.AreEqual(0, lFixture.Recorder.fEndCalls);
      Assert.AreEqual<NativeInt>(0, Length(lFixture.Recorder.fClearWindows));
      Assert.AreEqual<NativeInt>(0, Length(lFixture.Recorder.fSetWindows));
      lFixture.Recorder.Reset;
    end else begin
      lFixture.CheckCalls([], [lWindow]);
    end;

    RunNativeLabelIdle;
    lFixture.CheckCalls([], []);
    lFixture.Recorder.fBeginFailure := S_OK;
    if aRecovery = nlcrRecreate then
    begin
      // The final clear also fails, but Windows drops the old annotation when the HWND dies.
      TWinControlAccess(lEdit).RecreateWnd;
      lEdit.HandleNeeded;
      Assert.AreNotEqual(lWindow, lEdit.Handle);
      Assert.IsFalse(IsWindow(lWindow));
      Assert.AreEqual(lNativeName, ReadNativeAccName(lEdit.Handle));
      lFixture.CheckCalls([], [lWindow]);
      RunNativeLabelIdle;
      TAccessibilityManager.Uninstall;
      lFixture.CheckCalls([], []);
      Exit;
    end;

    lFixture.Recorder.fClearFailure := S_OK;
    if aRecovery = nlcrRevision then
    begin
      lEdit.EditLabel.Hide;
      RunNativeLabelIdle;
      Assert.AreEqual(lNativeName, ReadNativeAccName(lWindow), 'The next revision retries the failed clear');
      lFixture.CheckCalls([], [lWindow]);
      lEdit.EditLabel.Show;
      RunNativeLabelIdle;
      lFixture.CheckCalls([], []);
      TAccessibilityManager.Uninstall;
      lFixture.CheckCalls([], []);
    end else begin
      TAccessibilityManager.Uninstall;
      Assert.AreEqual(lNativeName, ReadNativeAccName(lWindow), 'Uninstall retries the failed clear');
      lFixture.CheckCalls([], [lWindow]);
    end;
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesSkipClearAfterFailedSet;
var
  lEdit: TLabeledEdit;
  lFixture: TNativeLabelRuntimeFixture;
  lWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lEdit := AddBoundNativeEdit(lFixture.Form, 'Reference');
    lWindow := lEdit.Handle;
    lFixture.Recorder.fSetFailure := E_FAIL;
    lFixture.Install(False);
    lFixture.CheckCalls([lWindow], []);
    lFixture.Recorder.fClearFailure := E_INVALIDARG;
    lEdit.EditLabel.Caption := '';
    RunNativeLabelIdle;
    lFixture.CheckCalls([], []);
    TAccessibilityManager.Uninstall;
    lFixture.CheckCalls([], []);
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesFollowRecreatedWindow(aRecreation: TNativeLabelRecreation);
var
  lEdit: TLabeledEdit;
  lFixture: TNativeLabelRuntimeFixture;
  lOldTarget: HWND;
  lOldWindow: HWND;
  lPanel: TPanel;
  lTarget: TWinControl;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lPanel := TPanel.Create(lFixture.Form);
    lPanel.Parent := lFixture.Form;
    lEdit := AddBoundNativeEdit(lPanel, 'Reference');
    lOldWindow := lEdit.Handle;
    lFixture.Install;
    Assert.AreEqual('Reference', ReadNativeAccName(lOldWindow));

    case aRecreation of
      nlrwInput: lTarget := lEdit;
      nlrwParent: lTarget := lPanel;
    else
      lTarget := lFixture.Form;
    end;
    lOldTarget := lTarget.Handle;
    TWinControlAccess(lTarget).RecreateWnd;
    lEdit.HandleNeeded;
    Assert.AreNotEqual(lOldTarget, lTarget.Handle, 'The recreation target must have a replacement HWND');
    Assert.AreNotEqual(lOldWindow, lEdit.Handle, 'The edit must have a replacement HWND');
    Assert.IsFalse(IsWindow(lOldWindow));
    Assert.AreEqual('Reference', ReadNativeAccName(lEdit.Handle), 'Replacement HWND before idle');
    lFixture.CheckCalls([lEdit.Handle], [lOldWindow]);
    Assert.AreEqual('Reference', ReadNativeUiaName(lEdit.Handle));
    RunNativeLabelIdle;
    lFixture.CheckCalls([], []);
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesFollowFirstTabActivation;
var
  lEdit: TLabeledEdit;
  lFirst: TTabSheet;
  lFixture: TNativeLabelRuntimeFixture;
  lPages: TPageControl;
  lSecond: TTabSheet;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lPages := TPageControl.Create(lFixture.Form);
    lPages.Parent := lFixture.Form;
    lFirst := TTabSheet.Create(lFixture.Form);
    lFirst.PageControl := lPages;
    lSecond := TTabSheet.Create(lFixture.Form);
    lSecond.PageControl := lPages;
    lPages.ActivePage := lFirst;
    lEdit := AddBoundNativeEdit(lSecond, 'Deferred reference');
    lPages.HandleNeeded;
    Assert.IsFalse(lEdit.HandleAllocated);
    lFixture.Install(False);
    lFixture.CheckCalls([], []);
    lFixture.Form.Show;
    Assert.IsFalse(lEdit.HandleAllocated, 'Showing the first tab must keep the other tab input lazy.');
    lPages.ActivePage := lSecond;
    RunNativeLabelIdle;

    Assert.IsTrue(lEdit.HandleAllocated, 'VCL must create the input HWND when visiting the tab');
    Assert.AreEqual('Deferred reference', ReadNativeAccName(lEdit.Handle));
    lFixture.CheckCalls([lEdit.Handle], []);
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesStayIdleDuringNativeInput(aInferred: Boolean);
var
  lEdit: TCustomEdit;
  lFixture: TNativeLabelRuntimeFixture;
  lLabel: TLabel;
  lList: TListBox;
  lMetrics: TAccessibilityProviderHotspotMetrics;
  lScanMetrics: TAccessibilityScannerMetrics;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
  TAccessibilityDiagnostics.EnableScannerMetrics;
  try
    if aInferred then
    begin
      lEdit := TEdit.Create(lFixture.Form);
      lEdit.Parent := lFixture.Form;
      lEdit.SetBounds(160, 80, 120, 24);
      lLabel := TLabel.Create(lFixture.Form);
      lLabel.Parent := lFixture.Form;
      lLabel.AutoSize := False;
      lLabel.SetBounds(94, 84, 60, 16);
      lLabel.Caption := 'Reference';
    end else begin
      lEdit := AddBoundNativeEdit(lFixture.Form, 'Reference');
    end;
    lEdit.HandleNeeded;
    lList := TListBox.Create(lFixture.Form);
    lList.Parent := lFixture.Form;
    lList.Items.AddStrings(['One', 'Two', 'Three']);
    lList.ItemIndex := 0;
    lList.HandleNeeded;
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lFixture.Install;
    Assert.AreEqual(1, TAccessibilityDiagnosticsInternals.NativeLabelNameSynchronizationCount,
      'Installation exercises the synchronization counter');
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    Assert.AreEqual('Reference', ReadNativeAccName(lEdit.Handle));

    for var i := 1 to 50 do
    begin
      RunNativeLabelIdle;
    end;
    lFixture.CheckCalls([], []);
    Assert.AreEqual(0, TAccessibilityDiagnosticsInternals.NativeLabelNameSynchronizationCount, 'Unchanged idle');

    for var i := 1 to 20 do
    begin
      SendMessage(lEdit.Handle, WM_CHAR, Ord('a'), 0);
    end;
    RunNativeLabelIdle;
    Assert.AreEqual(StringOfChar('a', 20), lEdit.Text);
    lFixture.CheckCalls([], []);
    Assert.AreEqual(0, TAccessibilityDiagnosticsInternals.NativeLabelNameSynchronizationCount, 'Typing and idle');

    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    TAccessibilityDiagnostics.ResetScannerMetrics;
    for var i := 1 to 2 do
    begin
      SendMessage(lList.Handle, WM_KEYDOWN, VK_DOWN, 0);
      Assert.AreEqual<Integer>(i, lList.ItemIndex);
      Assert.AreEqual<LRESULT>(0, SendMessage(lList.Handle, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId)));
      Assert.AreEqual<LRESULT>(0, SendMessage(lList.Handle, WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT)));
    end;
    Assert.AreEqual(Pred(lList.Items.Count), lList.ItemIndex, 'Navigation reached the last item');
    RunNativeLabelIdle;
    lMetrics := TAccessibilityDiagnostics.ProviderHotspotMetrics;
    Assert.AreEqual(0, lMetrics.ProviderGetPatternProviderCount);
    Assert.AreEqual(0, lMetrics.ProviderGetPropertyValueCount);
    Assert.AreEqual(0, lMetrics.ProviderEventBatchCount);
    Assert.AreEqual(0, TAccessibilityDiagnosticsInternals.NativeLabelNameSynchronizationCount, 'List navigation and idle');
    lFixture.CheckCalls([], []);
    lScanMetrics := TAccessibilityDiagnostics.ScannerMetrics;
    Assert.AreEqual(0, lScanMetrics.SortedChildrenCallCount, 'List navigation and idle must not rebuild the scan');
    Assert.AreEqual(0, lScanMetrics.FlattenedNodesBuildCount, 'List navigation and idle must not rebuild the tree');
  finally
    TAccessibilityDiagnostics.DisableScannerMetrics;
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesAllowReentrantIdle;
var
  lEdit: TLabeledEdit;
  lFixture: TNativeLabelRuntimeFixture;
  lOldWindow: HWND;
  lReentries: Integer;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lEdit := AddBoundNativeEdit(lFixture.Form, 'Reference');
    lOldWindow := lEdit.Handle;
    lFixture.Install;
    lReentries := 0;
    lFixture.Recorder.fOnSet :=
      procedure
      begin
        Inc(lReentries);
        if lReentries = 1 then
        begin
          lEdit.EditLabel.Caption := 'Current reference';
          RunNativeLabelIdle;
        end;
      end;
    try
      // Creation calls out before any idle dispatch has started.
      TWinControlAccess(lEdit).RecreateWnd;
      lEdit.HandleNeeded;
      Assert.AreEqual(1, lReentries, 'Only the replacement HWND should call SetName');
    finally
      lFixture.Recorder.fOnSet := nil;
    end;
    Assert.AreEqual(2, lFixture.Recorder.fBeginCalls, 'Only the destroy and create batches should start');
    lFixture.CheckCalls([lEdit.Handle], [lOldWindow]);
    Assert.AreEqual('Reference', ReadNativeAccName(lEdit.Handle), 'Nested idle leaves the revision pending');
    RunNativeLabelIdle;
    Assert.AreEqual('Current reference', ReadNativeAccName(lEdit.Handle), 'Next idle applies the pending revision');
    lFixture.CheckCalls([lEdit.Handle], []);
    TAccessibilityManager.Uninstall;
    lFixture.CheckCalls([], [lEdit.Handle]);
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesAllowInstalledFormDestruction;
var
  lEdit: TLabeledEdit;
  lEditHook: TActionMenuHookLifetimeProbe;
  lFixture: TNativeLabelRuntimeFixture;
  lFormHook: TActionMenuHookLifetimeProbe;
  lFreedEdit: TLabeledEdit;
  lFreedWindow: HWND;
  lOldWindow: HWND;
  lWindow: HWND;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lFreedEdit := AddBoundNativeEdit(lFixture.Form, 'Free first');
    lEdit := AddBoundNativeEdit(lFixture.Form, 'Form-owned edit');
    lFreedWindow := lFreedEdit.Handle;
    lOldWindow := lEdit.Handle;
    lFixture.Install;
    Assert.AreEqual('Free first', ReadNativeAccName(lFreedWindow));
    Assert.AreEqual('Form-owned edit', ReadNativeAccName(lOldWindow));

    lFreedEdit.Free;
    Assert.IsFalse(IsWindow(lFreedWindow));
    lFixture.CheckCalls([], [lFreedWindow]);
    RunNativeLabelIdle;
    lFixture.CheckCalls([], []);
    TWinControlAccess(lEdit).RecreateWnd;
    lWindow := lEdit.Handle;
    Assert.AreNotEqual(lOldWindow, lWindow);
    Assert.IsFalse(IsWindow(lOldWindow));
    lFixture.CheckCalls([lWindow], [lOldWindow]);

    TAccessibilityManager.Uninstall;
    lFixture.CheckCalls([], [lWindow]);
    lFixture.Install;
    Assert.AreEqual('Form-owned edit', ReadNativeAccName(lWindow));
    lFormHook := TActionMenuHookLifetimeProbe.Create(nil);
    try
      lEditHook := TActionMenuHookLifetimeProbe.Create(nil);
      try
        lFormHook.Watch(lFixture.Form.WindowProc);
        lEditHook.Watch(lEdit.WindowProc);
        FreeAndNil(lFixture.Form);
        Assert.AreEqual(1, lFormHook.ReleaseCount, 'Form hook release');
        Assert.AreEqual(1, lEditHook.ReleaseCount, 'Input hook release');
      finally
        lEditHook.Free;
      end;
    finally
      lFormHook.Free;
    end;
    Assert.IsFalse(IsWindow(lWindow));
    Assert.AreEqual(0, TAccessibilityManagerInternals.InstalledFormCount);
    Assert.AreEqual(1, lFixture.Recorder.fBeginCalls, 'Only the live child HWND starts a clear batch');
    lFixture.CheckCalls([], [lWindow]);
    TAccessibilityManager.Uninstall;
    lFixture.CheckCalls([], []);
  finally
    lFixture.Free;
  end;
end;

procedure RunNativeLabelChild(const aRequest: string);
const
  cDescription = 'cross-process native label reader';
  cTimeoutMs = 30000;
var
  lDeadline: UInt64;
  lId: TGUID;
  lProcess: THandle;
  lReady: THandle;
  lSignal: string;
begin
  Assert.AreEqual<HRESULT>(S_OK, CreateGUID(lId));
  lSignal := 'Local\MaxLogic.Accessibility.NativeLabel.' + GUIDToString(lId);
  lReady := CreateEvent(nil, True, False, PChar(lSignal));
  Assert.IsTrue(lReady <> 0, 'Could not create the native label client ready event.');
  try
    Assert.IsTrue(SetEnvironmentVariable(cNativeLabelChildRequest, PChar(lSignal + #10 + aRequest)));
    try
      lProcess := StartUiaChild(cNativeLabelChildSwitch, cDescription);
    finally
      SetEnvironmentVariable(cNativeLabelChildRequest, nil);
    end;
    try
      lDeadline := GetTickCount64 + cTimeoutMs;
      RequireUiaChildReady(lProcess, lReady, lDeadline, cDescription);
      RequireUiaChildExit(lProcess, lDeadline, 'The cross-process MSAA and UIA name read');
    finally
      StopUiaChild(lProcess, cDescription);
    end;
  finally
    CloseHandle(lReady);
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesAreVisibleAcrossProcesses;
var
  lForm: TForm;
  lInput: TNativeLabelInput;
  lName: string;
  lPath: string;
  lRequest: string;
  lResult: TArray<string>;
  lWindows: TNativeLabelWindows;
begin
  ResetManager;
  OleCheck(CoInitializeEx(nil, COINIT_APARTMENTTHREADED));
  try
    lForm := TForm.CreateNew(nil);
    try
      lWindows := CreateNativeLabelWindows(lForm);
      TAccessibilityManager.Install(lForm);
      lPath := TPath.Combine(TPath.GetTempPath, TPath.GetRandomFileName);
      Assert.IsTrue(CreateDirectory(PChar(lPath), nil), 'Could not create the native label reader output directory');
      try
        lRequest := TPath.Combine(lPath, 'names.txt');
        for lInput := Low(cNativeLabelExpected) to High(cNativeLabelExpected) do
        begin
          lRequest := lRequest + #10 + UIntToStr(lWindows[lInput]);
        end;
        RunNativeLabelChild(lRequest);
        lResult := TFile.ReadAllLines(TPath.Combine(lPath, 'names.txt'), TEncoding.UTF8);
        Assert.AreEqual<NativeInt>(Length(cNativeLabelExpected), Length(lResult));
        for lInput := Low(cNativeLabelExpected) to High(cNativeLabelExpected) do
        begin
          lName := cNativeLabelExpected[lInput];
          Assert.AreEqual(lName + #9 + lName, lResult[Ord(lInput)],
            'Cross-process MSAA accName and UIA Name');
        end;
      finally
        Winapi.Windows.DeleteFile(PChar(TPath.Combine(lPath, 'names.txt')));
        Winapi.Windows.RemoveDirectory(PChar(lPath));
      end;
    finally
      TAccessibilityManager.Uninstall;
      lForm.Free;
    end;
  finally
    CoUninitialize;
  end;
end;

procedure TAccessibilityManagerTests.NativeLabelNamesCrossProcessChild;
var
  i: Integer;
  lReady: THandle;
  lRequest: TArray<string>;
  lResult: TArray<string>;
  lWindow: HWND;
begin
  if ParamStr(1) <> cNativeLabelChildSwitch then
  begin
    Assert.IsEmpty(GetEnvironmentVariable(cNativeLabelChildRequest));
    Exit;
  end;
  lRequest := GetEnvironmentVariable(cNativeLabelChildRequest).Split([#10]);
  Assert.AreEqual<NativeInt>(Length(cNativeLabelExpected) + 2, Length(lRequest));
  SetLength(lResult, Length(cNativeLabelExpected));
  OleCheck(CoInitializeEx(nil, COINIT_APARTMENTTHREADED));
  try
    lReady := OpenEvent(EVENT_MODIFY_STATE, False, PChar(lRequest[0]));
    Assert.IsTrue(lReady <> 0, 'Could not open the native label client ready event.');
    try
      Assert.IsTrue(SetEvent(lReady), 'Could not signal that the native label client is ready.');
    finally
      CloseHandle(lReady);
    end;
    for i := 2 to High(lRequest) do
    begin
      lWindow := HWND(StrToUInt64(lRequest[i]));
      lResult[i - 2] := ReadNativeAccName(lWindow) + #9 + ReadNativeUiaName(lWindow);
    end;
    TFile.WriteAllLines(lRequest[1], lResult, TEncoding.UTF8);
  finally
    CoUninitialize;
  end;
end;

procedure TAccessibilityManagerTests.FormInstallForwardsBothGetObjectIdRepresentationsToNativeRichEdit(
  aUia: Boolean);
var
  lApi: IManagerTestUiaApi;
  lCoInit: HRESULT;
  lForm: TForm;
  lGetObjectCalls: Integer;
  lObjectId: Longint;
  lRichEdit: TNativeAccessibleProbeRichEdit;
begin
  ResetManager;
  lCoInit := CoInitialize(nil);
  lApi := TManagerTestUiaApi.Create;
  TAccessibilityManagerInternals.SetUiaApi(lApi);
  lForm := TForm.CreateNew(nil);
  try
    lRichEdit := TNativeAccessibleProbeRichEdit.Create(lForm);
    lRichEdit.Parent := lForm;
    lRichEdit.Lines.Text := 'Rich alpha line';
    lRichEdit.HandleNeeded;
    TAccessibilityManager.Install(lForm);

    if aUia then
    begin
      lObjectId := UiaRootObjectId;
    end else begin
      lObjectId := Longint(OBJID_CLIENT);
    end;
    lGetObjectCalls := lRichEdit.GetObjectCalls;
    Assert.AreEqual<LRESULT>(71803, SendMessage(lRichEdit.Handle, WM_GETOBJECT, 0, LPARAM(lObjectId)),
      'Sign-extended object ID must reach the native rich edit procedure');
    Assert.AreEqual<LRESULT>(71803, SendMessage(lRichEdit.Handle, WM_GETOBJECT, 0, LPARAM(DWORD(lObjectId))),
      'Zero-extended object ID must reach the native rich edit procedure');
    Assert.AreEqual(lGetObjectCalls + 2, lRichEdit.GetObjectCalls);
    Assert.AreEqual(0, lApi.ReturnCalls);
  finally
    lForm.Free;
    ResetManager;
    if Succeeded(lCoInit) then
    begin
      CoUninitialize;
    end;
  end;
end;

function ReadNativeAccValue(aWindow: HWND): string;
var
  lAccessible: IAccessible;
  lValue: WideString;
begin
  OleCheck(AccessibleObjectFromWindow(aWindow, DWORD(OBJID_CLIENT), IAccessible, lAccessible));
  OleCheck(lAccessible.Get_accValue(CHILDID_SELF, lValue));
  Result := lValue;
end;

procedure TAccessibilityManagerTests.NativeRichEditExposesLinkedLabelAndNativeValueWithoutFocusHint;
var
  lApi: IManagerTestUiaApi;
  lFixture: TNativeLabelRuntimeFixture;
  lLabel: TLabel;
  lRichEdit: TRichEdit;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lApi := TManagerTestUiaApi.Create;
    TAccessibilityManagerInternals.SetUiaApi(lApi);

    lRichEdit := TRichEdit.Create(lFixture.Form);
    lRichEdit.Parent := lFixture.Form;
    lRichEdit.SetBounds(16, 40, 220, 80);
    lRichEdit.Lines.Text := 'Rich alpha line';
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.SetBounds(16, 16, 120, 16);
    lLabel.Caption := 'Rich Summary';
    lLabel.FocusControl := lRichEdit;
    lRichEdit.HandleNeeded;

    lFixture.Install(False);
    lFixture.CheckCalls([lRichEdit.Handle], []);
    SendMessage(lRichEdit.Handle, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId));
    SendMessage(lRichEdit.Handle, WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT));
    Assert.AreEqual(0, lApi.ReturnCalls, 'Rich edit WM_GETOBJECT must not return a framework provider');
    Assert.AreEqual('Rich Summary', ReadNativeAccName(lRichEdit.Handle));
    Assert.AreEqual('Rich Summary', ReadNativeUiaName(lRichEdit.Handle));
    Assert.AreEqual('Rich alpha line', TrimRight(ReadNativeAccValue(lRichEdit.Handle)));

    lRichEdit.Perform(WM_SETFOCUS, 0, 0);
    lRichEdit.Perform(CM_ENTER, 0, 0);
    Assert.AreEqual(0, lApi.NotificationCalls, 'Focusing a native rich edit must not emit vcl-focus-hint');

    lRichEdit.Lines.Clear;
    Assert.AreEqual('Rich Summary', ReadNativeAccName(lRichEdit.Handle));
    Assert.AreEqual('Rich Summary', ReadNativeUiaName(lRichEdit.Handle));
    Assert.AreEqual('', TrimRight(ReadNativeAccValue(lRichEdit.Handle)));

    lLabel.Caption := '&Updated Summary';
    RunNativeLabelIdle;
    lFixture.CheckCalls([lRichEdit.Handle], []);
    Assert.AreEqual('Updated Summary', ReadNativeAccName(lRichEdit.Handle));
    Assert.AreEqual('Updated Summary', ReadNativeUiaName(lRichEdit.Handle));
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeRichEditFollowsAdjacentLabel;
var
  lFixture: TNativeLabelRuntimeFixture;
  lLabel: TLabel;
  lRichEdit: TRichEdit;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    lLabel.SetBounds(16, 16, 140, 16);
    lLabel.Caption := 'Adjacent Summary';

    lRichEdit := TRichEdit.Create(lFixture.Form);
    lRichEdit.Parent := lFixture.Form;
    lRichEdit.SetBounds(16, 36, 220, 80);
    lRichEdit.Lines.Text := 'Rich alpha line';
    lRichEdit.HandleNeeded;

    lFixture.Install(False);
    lFixture.CheckCalls([lRichEdit.Handle], []);
    Assert.AreEqual('Adjacent Summary', ReadNativeAccName(lRichEdit.Handle));
    Assert.AreEqual('Adjacent Summary', ReadNativeUiaName(lRichEdit.Handle));
  finally
    lFixture.Free;
  end;
end;

procedure TAccessibilityManagerTests.NativeRichEditClearsNameOnUninstallAndLabelChange(aLinked: Boolean);
var
  lExpectedName: string;
  lFixture: TNativeLabelRuntimeFixture;
  lLabel: TLabel;
  lPreInstallAccName: string;
  lPreInstallUiaName: string;
  lRichEdit: TRichEdit;
begin
  lFixture := TNativeLabelRuntimeFixture.Create;
  try
    lRichEdit := TRichEdit.Create(lFixture.Form);
    lRichEdit.Parent := lFixture.Form;
    lRichEdit.SetBounds(16, 40, 220, 80);
    lRichEdit.Lines.Text := 'Rich alpha line';

    lLabel := TLabel.Create(lFixture.Form);
    lLabel.Parent := lFixture.Form;
    if aLinked then
    begin
      // Keep the linked label out of adjacent range so unlinking clears the name instead of falling back to adjacency.
      lLabel.SetBounds(280, 180, 140, 16);
      lLabel.Caption := 'Rich Summary';
      lLabel.FocusControl := lRichEdit;
      lExpectedName := 'Rich Summary';
    end else begin
      lLabel.SetBounds(16, 16, 140, 16);
      lLabel.Caption := 'Adjacent Summary';
      lExpectedName := 'Adjacent Summary';
    end;
    lRichEdit.HandleNeeded;

    lPreInstallAccName := ReadNativeAccName(lRichEdit.Handle);
    lPreInstallUiaName := ReadNativeUiaName(lRichEdit.Handle);

    lFixture.Install(False);
    Assert.AreEqual(lExpectedName, ReadNativeAccName(lRichEdit.Handle), 'Installed MSAA name');
    Assert.AreEqual(lExpectedName, ReadNativeUiaName(lRichEdit.Handle), 'Installed UIA name');

    if aLinked then
    begin
      lLabel.FocusControl := nil;
      RunNativeLabelIdle;
      Assert.AreEqual(lPreInstallAccName, ReadNativeAccName(lRichEdit.Handle), 'MSAA name after unlink');
      Assert.AreEqual(lPreInstallUiaName, ReadNativeUiaName(lRichEdit.Handle), 'UIA name after unlink');

      lLabel.FocusControl := lRichEdit;
      RunNativeLabelIdle;
      Assert.AreEqual(lExpectedName, ReadNativeAccName(lRichEdit.Handle), 'MSAA name after relink');
      Assert.AreEqual(lExpectedName, ReadNativeUiaName(lRichEdit.Handle), 'UIA name after relink');
    end;

    lLabel.Visible := False;
    RunNativeLabelIdle;
    Assert.AreEqual(lPreInstallAccName, ReadNativeAccName(lRichEdit.Handle), 'MSAA name after hiding label');
    Assert.AreEqual(lPreInstallUiaName, ReadNativeUiaName(lRichEdit.Handle), 'UIA name after hiding label');

    lLabel.Visible := True;
    RunNativeLabelIdle;
    Assert.AreEqual(lExpectedName, ReadNativeAccName(lRichEdit.Handle), 'MSAA name after showing label');
    Assert.AreEqual(lExpectedName, ReadNativeUiaName(lRichEdit.Handle), 'UIA name after showing label');

    TAccessibilityManager.Uninstall;
    Assert.AreEqual(lPreInstallAccName, ReadNativeAccName(lRichEdit.Handle), 'MSAA name after uninstall');
    Assert.AreEqual(lPreInstallUiaName, ReadNativeUiaName(lRichEdit.Handle), 'UIA name after uninstall');
  finally
    lFixture.Free;
  end;
end;

type
  TNativeCheckListStateRecorder = class(TInterfacedObject, IAccessibilityNativeCheckListStateAnnotator)
  private
    fAttachCalls: Integer;
    fDetachCalls: Integer;
    fDelegate: IAccessibilityNativeCheckListStateAnnotator;
  public
    function Attach(aHwnd: HWND): HResult;
    function Detach(aHwnd: HWND): HResult;
  end;

function TNativeCheckListStateRecorder.Attach(aHwnd: HWND): HResult;
begin
  Inc(fAttachCalls);
  if fDelegate <> nil then
  begin
    Result := fDelegate.Attach(aHwnd);
  end else begin
    Result := S_OK;
  end;
end;

function TNativeCheckListStateRecorder.Detach(aHwnd: HWND): HResult;
begin
  Inc(fDetachCalls);
  if fDelegate <> nil then
  begin
    Result := fDelegate.Detach(aHwnd);
  end else begin
    Result := S_OK;
  end;
end;

function ReadNativeAccChildState(aWindow: HWND; aChildId: Integer): Integer;
var
  lAccessible: IAccessible;
  lState: OleVariant;
begin
  OleCheck(AccessibleObjectFromWindow(aWindow, DWORD(OBJID_CLIENT), IAccessible, lAccessible));
  OleCheck(lAccessible.Get_accState(OleVariant(aChildId), lState));
  Result := Integer(lState);
end;

var
  gCheckListStateEventWindow: HWND;
  gCheckListStateEventChildId: Longint;
  gCheckListStateEventCount: Integer;

procedure RecordCheckListStateWinEvent(aHook: THandle; aEvent: DWORD; aWindow: HWND;
  aObjectId, aChildId: Longint; aEventThread, aEventTime: DWORD); stdcall;
begin
  if (aEvent = EVENT_OBJECT_STATECHANGE) and (aWindow = gCheckListStateEventWindow) and
    (aObjectId = Longint(OBJID_CLIENT)) and (aChildId > 0) then
  begin
    Inc(gCheckListStateEventCount);
    gCheckListStateEventChildId := aChildId;
  end;
end;

procedure TAccessibilityManagerTests.NativeCheckListBoxExposesCheckAndGrayedStatesViaMsaa;
var
  lApi: IManagerTestUiaApi;
  lCoInit: HRESULT;
  lForm: TForm;
  lList: TCheckListBox;
  lState1: Integer;
  lState2: Integer;
  lState3: Integer;
begin
  ResetManager;
  lCoInit := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lApi := TManagerTestUiaApi.Create;
    TAccessibilityManagerInternals.SetUiaApi(lApi);
    lForm := TForm.CreateNew(nil);
    try
      lList := TCheckListBox.Create(lForm);
      lList.Parent := lForm;
      lList.SetBounds(16, 16, 200, 120);
      lList.AllowGrayed := True;
      lList.Items.Add('Alpha');
      lList.Items.Add('Beta');
      lList.Items.Add('Gamma');
      lList.Checked[0] := True;
      lList.Checked[1] := False;
      lList.State[2] := cbGrayed;
      lList.HandleNeeded;

      TAccessibilityManager.Install(lForm);
      SendMessage(lList.Handle, WM_GETOBJECT, 0, LPARAM(UiaRootObjectId));
      SendMessage(lList.Handle, WM_GETOBJECT, 0, LPARAM(OBJID_CLIENT));
      Assert.AreEqual(0, lApi.ReturnCalls, 'CheckListBox must stay on native HWND routing');

      lState1 := ReadNativeAccChildState(lList.Handle, 1);
      lState2 := ReadNativeAccChildState(lList.Handle, 2);
      lState3 := ReadNativeAccChildState(lList.Handle, 3);
      Assert.IsTrue((lState1 and STATE_SYSTEM_CHECKED) <> 0, 'Checked item must expose STATE_SYSTEM_CHECKED');
      Assert.IsTrue((lState1 and STATE_SYSTEM_MIXED) = 0, 'Checked item must not expose STATE_SYSTEM_MIXED');
      Assert.IsTrue((lState1 and STATE_SYSTEM_SELECTABLE) <> 0, 'Checked item must preserve native list item states');
      Assert.IsTrue((lState2 and STATE_SYSTEM_CHECKED) = 0, 'Unchecked item must not expose STATE_SYSTEM_CHECKED');
      Assert.IsTrue((lState2 and STATE_SYSTEM_MIXED) = 0, 'Unchecked item must not expose STATE_SYSTEM_MIXED');
      Assert.IsTrue((lState3 and STATE_SYSTEM_MIXED) <> 0, 'Grayed item must expose STATE_SYSTEM_MIXED');
      Assert.IsTrue((lState3 and STATE_SYSTEM_CHECKED) = 0, 'Grayed item must not expose STATE_SYSTEM_CHECKED');

      TAccessibilityManager.Uninstall;
      lState1 := ReadNativeAccChildState(lList.Handle, 1);
      Assert.IsTrue((lState1 and STATE_SYSTEM_CHECKED) = 0, 'Uninstall must clear native check state annotation');
    finally
      TAccessibilityManager.Uninstall;
      lForm.Free;
      ResetManager;
    end;
  finally
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityManagerTests.NativeCheckListBoxToggleRaisesStateChangeWinEvent;
var
  lCoInit: HRESULT;
  lForm: TForm;
  lHook: THandle;
  lItemRect: TRect;
  lList: TCheckListBox;
  lState: Integer;
begin
  ResetManager;
  lCoInit := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lForm := TForm.CreateNew(nil);
    try
      lList := TCheckListBox.Create(lForm);
      lList.Parent := lForm;
      lList.SetBounds(16, 16, 200, 120);
      lList.Items.Add('Alpha');
      lList.Items.Add('Beta');
      lList.Checked[0] := True;
      lList.Checked[1] := False;
      lList.HandleNeeded;
      TAccessibilityManager.Install(lForm);

      gCheckListStateEventWindow := lList.Handle;
      gCheckListStateEventChildId := 0;
      gCheckListStateEventCount := 0;
      lHook := SetWinEventHook(EVENT_OBJECT_STATECHANGE, EVENT_OBJECT_STATECHANGE,
        FindHInstance(@RecordCheckListStateWinEvent), RecordCheckListStateWinEvent,
        GetCurrentProcessId, GetCurrentThreadId, WINEVENT_INCONTEXT);
      Assert.IsTrue(lHook <> 0, 'State-change WinEvent hook must install');
      try
        lList.ItemIndex := 1;
        lList.Perform(WM_CHAR, Ord(' '), 0);
        lState := ReadNativeAccChildState(lList.Handle, 2);
        Assert.IsTrue((lState and STATE_SYSTEM_CHECKED) <> 0, 'Space must check item 2');
        Assert.AreEqual(1, gCheckListStateEventCount, 'Space toggle must raise one STATECHANGE event');
        Assert.AreEqual<Longint>(2, gCheckListStateEventChildId, 'Space toggle must target child id 2');

        gCheckListStateEventCount := 0;
        gCheckListStateEventChildId := 0;
        lItemRect := lList.ItemRect(1);
        lList.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(lItemRect.Left + 4, (lItemRect.Top + lItemRect.Bottom) div 2));
        lList.Perform(WM_LBUTTONUP, 0, MakeLParam(lItemRect.Left + 4, (lItemRect.Top + lItemRect.Bottom) div 2));
        lState := ReadNativeAccChildState(lList.Handle, 2);
        Assert.IsTrue((lState and STATE_SYSTEM_CHECKED) = 0, 'Checkbox click must uncheck item 2');
        Assert.AreEqual(1, gCheckListStateEventCount, 'Checkbox click must raise one STATECHANGE event');
        Assert.AreEqual<Longint>(2, gCheckListStateEventChildId, 'Checkbox click must target child id 2');
      finally
        UnhookWinEvent(lHook);
        gCheckListStateEventWindow := 0;
        gCheckListStateEventChildId := 0;
        gCheckListStateEventCount := 0;
      end;
    finally
      TAccessibilityManager.Uninstall;
      lForm.Free;
      ResetManager;
    end;
  finally
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityManagerTests.NativeCheckListBoxScrolledClickRaisesAbsoluteChildIdStateChange;
var
  i: Integer;
  lCoInit: HRESULT;
  lForm: TForm;
  lHook: THandle;
  lItemRect: TRect;
  lList: TCheckListBox;
  lState: Integer;
  lTargetIndex: Integer;
begin
  ResetManager;
  lCoInit := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lForm := TForm.CreateNew(nil);
    try
      lList := TCheckListBox.Create(lForm);
      lList.Parent := lForm;
      lList.SetBounds(16, 16, 200, 60);
      for i := 0 to 14 do
      begin
        lList.Items.Add(Format('Item %d', [i]));
      end;
      lList.HandleNeeded;
      TAccessibilityManager.Install(lForm);

      lList.TopIndex := 5;
      Assert.IsTrue(lList.TopIndex > 0, 'Checklist must be scrolled before clicking');
      lTargetIndex := lList.TopIndex + 1;

      gCheckListStateEventWindow := lList.Handle;
      gCheckListStateEventChildId := 0;
      gCheckListStateEventCount := 0;
      lHook := SetWinEventHook(EVENT_OBJECT_STATECHANGE, EVENT_OBJECT_STATECHANGE,
        FindHInstance(@RecordCheckListStateWinEvent), RecordCheckListStateWinEvent,
        GetCurrentProcessId, GetCurrentThreadId, WINEVENT_INCONTEXT);
      Assert.IsTrue(lHook <> 0, 'State-change WinEvent hook must install');
      try
        lItemRect := lList.ItemRect(lTargetIndex);
        lList.Perform(WM_LBUTTONDOWN, MK_LBUTTON,
          MakeLParam(lItemRect.Left + 4, (lItemRect.Top + lItemRect.Bottom) div 2));
        lList.Perform(WM_LBUTTONUP, 0,
          MakeLParam(lItemRect.Left + 4, (lItemRect.Top + lItemRect.Bottom) div 2));
        Assert.IsTrue(lList.Checked[lTargetIndex], 'Click on scrolled item checkbox must check it');
        lState := ReadNativeAccChildState(lList.Handle, lTargetIndex + 1);
        Assert.IsTrue((lState and STATE_SYSTEM_CHECKED) <> 0,
          'Scrolled checked item must expose STATE_SYSTEM_CHECKED at absolute child id');
        Assert.AreEqual(1, gCheckListStateEventCount,
          'Scrolled checkbox click must raise one STATECHANGE event');
        Assert.AreEqual<Longint>(lTargetIndex + 1, gCheckListStateEventChildId,
          'Scrolled checkbox click must use absolute index + 1 as child id');
      finally
        UnhookWinEvent(lHook);
        gCheckListStateEventWindow := 0;
        gCheckListStateEventChildId := 0;
        gCheckListStateEventCount := 0;
      end;
    finally
      TAccessibilityManager.Uninstall;
      lForm.Free;
      ResetManager;
    end;
  finally
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityManagerTests.NativeCheckListBoxRecreateWndReattachesStateAnnotation;
var
  lAnnotator: IAccessibilityNativeCheckListStateAnnotator;
  lCoInit: HRESULT;
  lForm: TForm;
  lList: TCheckListBox;
  lOldHandle: HWND;
  lRecorder: TNativeCheckListStateRecorder;
  lState: Integer;
begin
  ResetManager;
  lCoInit := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lRecorder := TNativeCheckListStateRecorder.Create;
    lRecorder.fDelegate := TAccessibilityMsaaBridge.CreateNativeCheckListStateAnnotator;
    lAnnotator := lRecorder;
    TAccessibilityManagerInternals.SetNativeCheckListStateAnnotator(lAnnotator);
    lForm := TForm.CreateNew(nil);
    try
      lList := TCheckListBox.Create(lForm);
      lList.Parent := lForm;
      lList.SetBounds(16, 16, 200, 120);
      lList.Items.Add('Alpha');
      lList.Items.Add('Beta');
      lList.Checked[0] := True;
      lList.Checked[1] := False;
      lList.HandleNeeded;

      TAccessibilityManager.Install(lForm);
      Assert.AreEqual(1, lRecorder.fAttachCalls, 'Initial install must attach once');
      Assert.AreEqual(0, lRecorder.fDetachCalls, 'Initial install must not detach');

      lOldHandle := lList.Handle;
      TWinControlAccess(lList).RecreateWnd;
      lList.HandleNeeded;
      Assert.AreNotEqual<HWND>(lOldHandle, lList.Handle, 'RecreateWnd must allocate a new HWND');
      Assert.AreEqual(2, lRecorder.fAttachCalls, 'RecreateWnd must reattach the checklist state server');
      Assert.AreEqual(1, lRecorder.fDetachCalls, 'RecreateWnd must detach the destroyed HWND');

      lState := ReadNativeAccChildState(lList.Handle, 1);
      Assert.IsTrue((lState and STATE_SYSTEM_CHECKED) <> 0,
        'Recreated checklist HWND child 1 must expose STATE_SYSTEM_CHECKED');

      TAccessibilityManager.Uninstall;
      Assert.AreEqual(2, lRecorder.fDetachCalls, 'Uninstall must detach the recreated HWND');
    finally
      TAccessibilityManager.Uninstall;
      TAccessibilityManagerInternals.SetNativeCheckListStateAnnotator(nil);
      lForm.Free;
      ResetManager;
    end;
  finally
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityManagerTests.NativeCheckListBoxItemMutationsLeaveNoStaleState;
var
  lCoInit: HRESULT;
  lForm: TForm;
  lList: TCheckListBox;
begin
  ResetManager;
  lCoInit := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lForm := TForm.CreateNew(nil);
    try
      lList := TCheckListBox.Create(lForm);
      lList.Parent := lForm;
      lList.SetBounds(16, 16, 200, 120);
      lList.Items.Add('Alpha');
      lList.Items.Add('Beta');
      lList.Checked[0] := True;
      lList.Checked[1] := False;
      lList.HandleNeeded;
      TAccessibilityManager.Install(lForm);

      Assert.IsTrue((ReadNativeAccChildState(lList.Handle, 1) and STATE_SYSTEM_CHECKED) <> 0);
      lList.Items.Delete(0);
      Assert.IsTrue((ReadNativeAccChildState(lList.Handle, 1) and STATE_SYSTEM_CHECKED) = 0,
        'Deleting checked item 0 must not leave stale checked state on child 1');

      lList.Items.Insert(0, 'Zero');
      lList.Checked[0] := True;
      Assert.IsTrue((ReadNativeAccChildState(lList.Handle, 1) and STATE_SYSTEM_CHECKED) <> 0,
        'Inserted checked item at index 0 must expose STATE_SYSTEM_CHECKED on child 1');
      Assert.IsTrue((ReadNativeAccChildState(lList.Handle, 2) and STATE_SYSTEM_CHECKED) = 0,
        'Shifted unchecked item at index 1 must stay unchecked on child 2');

      lList.Items.Clear;
      lList.Items.Add('Fresh');
      Assert.IsTrue((ReadNativeAccChildState(lList.Handle, 1) and STATE_SYSTEM_CHECKED) = 0,
        'Clearing and re-populating must leave no stale checked state');
    finally
      TAccessibilityManager.Uninstall;
      lForm.Free;
      ResetManager;
    end;
  finally
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

procedure TAccessibilityManagerTests.NativeCheckListBoxNavigationDoesNotWriteStateAnnotations;
var
  lAnnotator: IAccessibilityNativeCheckListStateAnnotator;
  lCoInit: HRESULT;
  lForm: TForm;
  lList: TCheckListBox;
  lRecorder: TNativeCheckListStateRecorder;
begin
  ResetManager;
  lCoInit := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  try
    Assert.IsTrue((lCoInit = S_OK) or (lCoInit = S_FALSE) or (lCoInit = RPC_E_CHANGED_MODE));
    lRecorder := TNativeCheckListStateRecorder.Create;
    lRecorder.fDelegate := TAccessibilityMsaaBridge.CreateNativeCheckListStateAnnotator;
    lAnnotator := lRecorder;
    TAccessibilityManagerInternals.SetNativeCheckListStateAnnotator(lAnnotator);
    lForm := TForm.CreateNew(nil);
    try
      lList := TCheckListBox.Create(lForm);
      lList.Parent := lForm;
      lList.SetBounds(16, 16, 200, 120);
      lList.Items.Add('Alpha');
      lList.Items.Add('Beta');
      lList.Items.Add('Gamma');
      lList.Checked[0] := True;
      lList.ItemIndex := 0;
      lList.HandleNeeded;

      TAccessibilityManager.Install(lForm);
      Assert.AreEqual(1, lRecorder.fAttachCalls, 'Install attaches the checklist state server once');
      Assert.AreEqual(0, lRecorder.fDetachCalls);

      lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
      lList.Perform(WM_KEYDOWN, VK_DOWN, 0);
      lList.Perform(WM_KEYDOWN, VK_UP, 0);
      Assert.AreEqual(1, lRecorder.fAttachCalls, 'Arrow-key navigation must not write state annotations');
      Assert.AreEqual(0, lRecorder.fDetachCalls, 'Arrow-key navigation must not detach state annotations');

      TAccessibilityManager.Uninstall;
      Assert.AreEqual(1, lRecorder.fDetachCalls, 'Uninstall detaches the checklist state server once');
    finally
      TAccessibilityManager.Uninstall;
      TAccessibilityManagerInternals.SetNativeCheckListStateAnnotator(nil);
      lForm.Free;
      ResetManager;
    end;
  finally
    if (lCoInit = S_OK) or (lCoInit = S_FALSE) then
    begin
      CoUninitialize;
    end;
  end;
end;

initialization
  gLiveManagerTestApis := TList<TManagerTestUiaApi>.Create;
  TDUnitX.RegisterTestFixture(TAccessibilityManagerTests);

finalization
  gLiveManagerTestApis.Free;

end.
