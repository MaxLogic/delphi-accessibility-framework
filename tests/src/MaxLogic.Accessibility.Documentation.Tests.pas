unit MaxLogic.Accessibility.Documentation.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Documentation')]
  TAccessibilityDocumentationTests = class
  public
    [Test]
    [Category('AgentBridgeDocumentation')]
    procedure AgentBridgeDocumentationDescribesContract;
    [Test]
    procedure ReadmeDocumentsInstallAndSupportedScenarios;
    [Test]
    procedure ReleaseProjectsUseCompilerCompatibleDebugInformationSetting;
    [Test]
    procedure DemoContainsWrappedAndUnwrappedMemoTabs;
    [Test]
    procedure DemoDocumentsAndWiresAgentBridgeDiagnosticSwitch;
    [Test]
    procedure DemoFileDiagnosticsAreOptIn;
    [Test]
    procedure DemoBuildIsReproducibleForExactCandidateCertification;
    [Test]
    [Category('AgentBridgeDocumentation')]
    procedure AgentBridgeDocumentationSeparatesAccessibilityControlAndAgentModes;
    [Test]
    [Category('AgentBridgeDocumentation')]
    procedure AgentBridgeDocumentationDefinesSafeControlWorkflow;
    [Test]
    [Category('AgentBridgeDocumentation')]
    procedure AgentBridgeDocumentationMakesBackgroundCommandModeDefault;
    [Test]
    [Category('AgentBridgeDocumentation')]
    procedure DemoProvidesAgentControlModalScenario;
    [Test]
    procedure DemoShutdownDisarmsAccessibilityHooksAndTimers;
    [Test]
    procedure TmsAdvStringGridSelectionArrayAvoidsPerElementSafeArrayPutElement;
    [Test]
    procedure UiaProbeDocumentationListsRunnableScenarios;
    [Test]
    procedure NvdaChecklistDocumentsExpectedSpeech;
  end;

implementation

uses
  System.IOUtils, System.SysUtils,
  DUnitX.Assert;

function RepoRoot: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..'));
end;

function ReadRepoText(const aRelativePath: string): string;
var
  lPath: string;
begin
  lPath := TPath.Combine(RepoRoot, aRelativePath);
  Assert.IsTrue(TFile.Exists(lPath), aRelativePath + ' is missing.');
  Result := TFile.ReadAllText(lPath, TEncoding.UTF8);
end;

procedure RequireText(const aText: string; const aExpected: string; const aContext: string);
begin
  Assert.IsTrue(Pos(aExpected, aText) > 0, Format('%s must contain "%s".', [aContext, aExpected]));
end;

procedure RejectText(const aText: string; const aRejected: string; const aContext: string);
begin
  Assert.IsFalse(Pos(aRejected, aText) > 0, Format('%s must not contain "%s".', [aContext, aRejected]));
end;

procedure TAccessibilityDocumentationTests.DemoShutdownDisarmsAccessibilityHooksAndTimers;
var
  lDfmText: string;
  lDprText: string;
  lPasText: string;
begin
  lDfmText := ReadRepoText('demos\AccessibilityDemoMainForm.dfm');
  lDprText := ReadRepoText('demos\AccessibilityComplexDemo.dpr');
  lPasText := ReadRepoText('demos\AccessibilityDemoMainForm.pas');

  RequireText(lDprText, 'Application.Run;', 'demo DPR shutdown');
  RequireText(lDprText, 'TAccessibilityAgentBridgePipeServer.Stop;', 'demo DPR shutdown');
  RequireText(lDprText, 'SetDemoAccessibilityFrameworkEnabled(False);', 'demo DPR shutdown');
  RequireText(lDfmText, 'OnDestroy = FormDestroy', 'demo DFM shutdown');
  RequireText(lPasText, 'procedure TAccessibilityDemoMainForm.FormDestroy(aSender: TObject);' + sLineBreak +
    'begin' + sLineBreak + '  DynamicContentTimer.Enabled := False;' + sLineBreak +
    '  BalloonHint.HideHint;' + sLineBreak + 'end;',
    'demo form shutdown');
end;

procedure TAccessibilityDocumentationTests.DemoBuildIsReproducibleForExactCandidateCertification;
var
  lProjectText: string;
begin
  lProjectText := ReadRepoText('demos\AccessibilityComplexDemo.dproj');

  RequireText(lProjectText, '<VerInfo_AutoIncVersion>false</VerInfo_AutoIncVersion>',
    'demo exact-candidate build');
end;

procedure TAccessibilityDocumentationTests.TmsAdvStringGridSelectionArrayAvoidsPerElementSafeArrayPutElement;
var
  lCoreText: string;
  lGridCoreText: string;
  lTmsText: string;
begin
  lTmsText := ReadRepoText('src\MaxLogic.Accessibility.TmsAdvStringGridAdapters.pas');
  lGridCoreText := ReadRepoText('src\MaxLogic.Accessibility.VclGridCore.pas');
  lCoreText := ReadRepoText('src\MaxLogic.Accessibility.ProviderCore.pas');

  RequireText(lTmsText, 'TAccessibilityHostedGridProvider', 'TMS AdvStringGrid hosted grid inheritance');
  RejectText(lTmsText, 'SafeArrayPutElement', 'TMS AdvStringGrid selection SAFEARRAY hot path');
  RequireText(lGridCoreText, 'CreateProviderSafeArray', 'Hosted grid selection SAFEARRAY helper call');
  RejectText(lGridCoreText, 'SafeArrayPutElement', 'Hosted grid selection SAFEARRAY hot path');
  RequireText(lCoreText, 'SafeArrayAccessData', 'ProviderCore selection SAFEARRAY hot path');
  RejectText(lCoreText, 'SafeArrayPutElement', 'ProviderCore selection SAFEARRAY hot path');
end;

procedure TAccessibilityDocumentationTests.DemoDocumentsAndWiresAgentBridgeDiagnosticSwitch;
var
  lDocText: string;
  lDprText: string;
begin
  lDocText := ReadRepoText('docs\agent-bridge.md');
  lDprText := ReadRepoText('demos\AccessibilityComplexDemo.dpr');

  RequireText(lDprText, '--a11y-agent-bridge', 'demo DPR bridge switch');
  RequireText(lDprText, '--a11y-agent-bridge-pipe=', 'demo DPR bridge switch');
  RequireText(lDprText, '--a11y-agent-bridge-mutations', 'demo DPR bridge switch');
  RequireText(lDprText, 'TAccessibilityAgentBridgePipeServer.Start', 'demo DPR bridge switch');
  RequireText(lDprText, 'TAccessibilityAgentBridgePipeServer.Stop', 'demo DPR bridge switch');
  RequireText(lDprText, 'TAccessibilityAgentBridge.SetMutationEnabled(True)', 'demo DPR bridge switch');
  RequireText(lDocText, 'AccessibilityComplexDemo.exe --a11y-agent-bridge', 'agent bridge demo docs');
  RequireText(lDocText, '--a11y-agent-bridge-pipe=MaxLogicAccessibilityDemo', 'agent bridge demo docs');
  RequireText(lDocText, '--a11y-agent-bridge-mutations', 'agent bridge demo docs');
end;

procedure TAccessibilityDocumentationTests.DemoFileDiagnosticsAreOptIn;
var
  lDocText: string;
  lDprText: string;
begin
  lDocText := ReadRepoText('docs\agent-bridge.md');
  lDprText := ReadRepoText('demos\AccessibilityComplexDemo.dpr');

  RequireText(lDprText, 'cDemoDiagnosticsSwitch = ''--a11y-diagnostics'';', 'demo diagnostics switch');
  RequireText(lDprText, 'if HasCommandLineSwitch(cDemoDiagnosticsSwitch) then', 'demo diagnostics switch');
  RequireText(lDprText, 'TAccessibilityDiagnostics.Disable;', 'demo diagnostics shutdown');
  RequireText(lDocText, 'AccessibilityComplexDemo.exe --a11y-diagnostics', 'demo diagnostics documentation');
  RequireText(lDocText, '8 MiB', 'demo diagnostics documentation');
end;

procedure TAccessibilityDocumentationTests.AgentBridgeDocumentationDescribesContract;
var
  lReadmeText: string;
  lText: string;
begin
  lReadmeText := ReadRepoText('README.md');
  lText := ReadRepoText('docs\agent-bridge.md');

  RequireText(lReadmeText, 'MaxLogic.Accessibility.AgentBridge', 'README');
  RequireText(lReadmeText, 'MaxLogic.Accessibility.AgentBridge.PipeServer', 'README');
  RequireText(lReadmeText, 'TAccessibilityAgentBridge.Execute', 'README');
  RequireText(lReadmeText, 'TAccessibilityAgentBridgePipeServer.Start', 'README');
  RequireText(lReadmeText, 'control.click', 'README');
  RequireText(lReadmeText, 'keyboard.tab', 'README');
  RequireText(lText, 'TAccessibilityAgentBridgePipeServer.Start', 'agent bridge documentation');
  RequireText(lText, 'one UTF-8 JSON object per line', 'agent bridge documentation');
  RequireText(lText, 'sequential request/response batch', 'agent bridge documentation');
  RequireText(lText, 'same name leaves a healthy pool running', 'agent bridge documentation');
  RequireText(lText, 'after shutdown has no effect', 'agent bridge documentation');
  RequireText(lText, 'same-name `Start` after a worker exits rebuilds the pool', 'agent bridge documentation');
  RequireText(lText, 'a ninth client gets `ERROR_PIPE_BUSY`', 'agent bridge documentation');
  RequireText(lText, 'five seconds to send a complete line', 'agent bridge documentation');
  RequireText(lText, 'errorCode: "bridge_busy"', 'agent bridge documentation');
  RequireText(lText, '"admissionWaitMs": 1000', 'agent bridge documentation');
  RequireText(lText, 'caps the wait at 5,000 ms', 'agent bridge documentation');
  RequireText(lText, 'Set a client-side read deadline', 'agent bridge documentation');
  RequireText(lText, 'A long capture or a synchronous click that opens a modal', 'agent bridge documentation');
  RequireText(lText, 'another connection can invalidate an element ref between two requests',
    'agent bridge documentation');
  RequireText(lText, 'parsing, capture admission wait, synchronization queue wait, synchronized work, and body serialization',
    'agent bridge documentation');
  RequireText(lText, 'A disconnect after execution starts cannot undo the command', 'agent bridge documentation');
  RequireText(lText, '"cmd":"hello"', 'agent bridge documentation');
  RequireText(lText, '"cmd":"window.info"', 'agent bridge documentation');
  RequireText(lText, 'clientScreenRect', 'agent bridge documentation');
  RequireText(lText, 'pixelsPerInch', 'agent bridge documentation');
  RequireText(lText, '"cmd":"form.map"', 'agent bridge documentation');
  RequireText(lText, '"detail":"geometry"', 'agent bridge documentation');
  RequireText(lText, '"cmd":"controls.info"', 'agent bridge documentation');
  RequireText(lText, '"cmd":"control.resolve"', 'agent bridge documentation');
  RequireText(lText, 'mutationSemantics', 'agent bridge documentation');
  RequireText(lText, 'raw-property-assignment', 'agent bridge documentation');
  RequireText(lText, 'userInputEventsGenerated', 'agent bridge documentation');
  RequireText(lText, 'mayBlockSynchronously', 'agent bridge documentation');
  RequireText(lText, 'recommendedFallback', 'agent bridge documentation');
  RequireText(lText, 'hundreds or thousands of client/provider boundary calls', 'agent bridge documentation');
  RequireText(lText, 'CacheRequest', 'agent bridge documentation');
  RequireText(lText, '"cmd":"hitTest"', 'agent bridge documentation');
  RequireText(lText, '"cmd":"control.focus"', 'agent bridge documentation');
  RequireText(lText, '"cmd":"control.click"', 'agent bridge documentation');
  RequireText(lText, '"cmd":"control.setText"', 'agent bridge documentation');
  RequireText(lText, '"cmd":"control.typeText"', 'agent bridge documentation');
  RequireText(lText, '"cmd":"keyboard.tab"', 'agent bridge documentation');
  RequireText(lText, '"cmd":"diagnostics.providerHotspots"', 'agent bridge documentation');
  RequireText(lText, 'snapshotInvalidated', 'agent bridge documentation');
  RequireText(lText, 'VCL main thread', 'agent bridge documentation');
  RequireText(lText, 'Read-only generic UIA/Win32 inspection may continue', 'agent bridge documentation');
end;

procedure TAccessibilityDocumentationTests.AgentBridgeDocumentationSeparatesAccessibilityControlAndAgentModes;
var
  lBridgeText: string;
  lSkillText: string;
begin
  lBridgeText := ReadRepoText('docs\agent-bridge.md');
  lSkillText := ReadRepoText('agent-skills\windows-desktop-control\SKILL.md');

  RequireText(lBridgeText, 'separate purposes', 'agent bridge documentation');
  RequireText(lBridgeText, 'screen-reader accessibility', 'agent bridge documentation');
  RequireText(lBridgeText, 'application control bridge', 'agent bridge documentation');
  RequireText(lBridgeText, 'agent desktop-control skill', 'agent bridge documentation');
  RequireText(lBridgeText, 'Foreground and background are automation modes', 'agent bridge documentation');
  RequireText(lBridgeText, 'Screenshots belong to the desktop-control helper first', 'agent bridge documentation');
  RequireText(lBridgeText, 'window.info', 'agent bridge documentation');
  RequireText(lSkillText, '`screenshot-window ', 'desktop-control skill');
end;

procedure TAccessibilityDocumentationTests.AgentBridgeDocumentationDefinesSafeControlWorkflow;
var
  lBridgeText: string;
  lChecklistText: string;
  lCommandsText: string;
  lSkillText: string;
begin
  lBridgeText := ReadRepoText('docs\agent-bridge.md');
  lChecklistText := ReadRepoText('docs\agent-control-checklist.md');
  lCommandsText := ReadRepoText('agent-skills\windows-desktop-control\references\commands.md');
  lSkillText := ReadRepoText('agent-skills\windows-desktop-control\SKILL.md');

  RequireText(lSkillText, '`bridge-invoke`', 'desktop-control skill');
  RequireText(lSkillText, '`foreground-session`', 'desktop-control skill');
  RequireText(lSkillText, '(references/commands.md)', 'desktop-control skill');
  RequireText(lCommandsText, '`operationId`', 'desktop-control command reference');
  RequireText(lBridgeText, 'Bridge evidence is not NVDA evidence', 'agent bridge documentation');
  RequireText(lBridgeText, 'refs and geometry expire', 'agent bridge documentation');
  RequireText(lBridgeText, 'modal opener', 'agent bridge documentation');
  RequireText(lChecklistText, 'Bridge-only agent control', 'agent-control checklist');
  RequireText(lChecklistText, 'Slow-form wait', 'agent-control checklist');
  RequireText(lChecklistText, 'MDI activation', 'agent-control checklist');
  RequireText(lChecklistText, 'Modal discovery', 'agent-control checklist');
  RequireText(lChecklistText, 'Guarded mouse and keyboard input', 'agent-control checklist');
  RequireText(lChecklistText, 'Lease expiry and watchdog release', 'agent-control checklist');
  RequireText(lChecklistText, 'Clean application shutdown', 'agent-control checklist');
end;

procedure TAccessibilityDocumentationTests.AgentBridgeDocumentationMakesBackgroundCommandModeDefault;
var
  lBridgeText: string;
  lChangelogText: string;
  lChecklistText: string;
  lReadmeText: string;
  lSkillText: string;
begin
  lBridgeText := ReadRepoText('docs\agent-bridge.md');
  lChangelogText := ReadRepoText('CHANGELOG.md');
  lChecklistText := ReadRepoText('docs\agent-control-checklist.md');
  lReadmeText := ReadRepoText('README.md');
  lSkillText := ReadRepoText('agent-skills\windows-desktop-control\SKILL.md');

  RequireText(lSkillText, '## Default: work in the background', 'desktop-control skill');
  RequireText(lSkillText, '## Background commands', 'desktop-control skill');
  RequireText(lSkillText, '## Foreground workflow', 'desktop-control skill');
  Assert.IsTrue(
    (Pos('## Default: work in the background', lSkillText) < Pos('## Background commands', lSkillText)) and
    (Pos('## Background commands', lSkillText) < Pos('## Foreground workflow', lSkillText)),
    'The desktop-control skill must cover background work before foreground input.');

  RequireText(lBridgeText, 'background-command-mode', 'agent bridge documentation');
  RequireText(lBridgeText, 'snapshot-refs-v2', 'agent bridge documentation');
  RequireText(lBridgeText, 'atomic-control-targets', 'agent bridge documentation');
  RequireText(lBridgeText, 'intentional protocol-version-2 compatibility breaks',
    'agent bridge documentation');
  RequireText(lBridgeText, 'protocol-v2 refs, atomic targets, and operation-status Boolean fields use ' +
    'strict JSON types', 'agent bridge documentation');
  RequireText(lBridgeText, 'default-wait dismiss invocation already consumes its terminal operation',
    'agent bridge documentation');
  RequireText(lBridgeText, 'consume only the asynchronous opener operation with ' +
    '`bridge-operation-status`', 'agent bridge documentation');
  RequireText(lBridgeText, 'Raw `bridge-request` remains the deliberate escape hatch',
    'agent bridge documentation');
  RequireText(lBridgeText, '"cmd":"control.invoke"', 'agent bridge documentation');
  RequireText(lBridgeText, '"cmd":"control.setChecked"', 'agent bridge documentation');
  RequireText(lBridgeText, '"cmd":"control.select"', 'agent bridge documentation');
  RequireText(lBridgeText, '"cmd":"operation.status"', 'agent bridge documentation');
  RejectText(lBridgeText, '"@a', 'agent bridge documentation');

  RequireText(lChecklistText, '## Background Command Mode', 'agent-control checklist');
  RequireText(lChecklistText, '## Foreground Input Mode', 'agent-control checklist');
  RequireText(lChecklistText, 'Command-mode evidence does not prove external UIA or NVDA behavior.',
    'agent-control checklist');
  RequireText(lChecklistText, '`bridge-invoke --async`', 'agent-control checklist');
  RequireText(lChecklistText, '`wait-form`', 'agent-control checklist');
  RequireText(lChecklistText, 'The default-wait dismiss invocation consumes its own terminal ' +
    'operation', 'agent-control checklist');
  RequireText(lChecklistText, 'consume only the asynchronous opener with ' +
    '`bridge-operation-status`', 'agent-control checklist');
  RequireText(lChecklistText, 'require the lease for every activation and input command',
    'agent-control checklist');
  RequireText(lChecklistText, 'Independent user activity is INCONCLUSIVE',
    'agent-control checklist');
  Assert.IsTrue(Pos('## Background Command Mode', lChecklistText) <
    Pos('## Foreground Input Mode', lChecklistText), 'The background checklist must come first.');

  RequireText(lReadmeText, 'Background Command Mode is the default', 'README');
  RequireText(lReadmeText, 'bridge-invoke', 'README');
  RequireText(lReadmeText, 'Foreground Input Mode', 'README');
  RequireText(lReadmeText, 'Typed helpers fail closed when required protocol or capabilities are ' +
    'unavailable and never escalate to Foreground Input Mode.', 'README');
  RequireText(lReadmeText, 'not human-equivalent input, the external UIA boundary, or NVDA output',
    'README');
  RejectText(lReadmeText, '`@a1`', 'README');
  RequireText(lChangelogText, 'documentation now defaults routine bridge-enabled testing to ' +
    'Background Command Mode', 'changelog');
  RequireText(lChangelogText, 'Generationless snapshot refs and lease-less foreground commands are ' +
    'no longer accepted', 'changelog');
end;

procedure TAccessibilityDocumentationTests.NvdaChecklistDocumentsExpectedSpeech;
var
  lText: string;
begin
  lText := ReadRepoText('docs\nvda-checklist.md');

  RequireText(lText, 'TLabel', 'NVDA checklist');
  RequireText(lText, 'TButton', 'NVDA checklist');
  RequireText(lText, 'TSpeedButton', 'NVDA checklist');
  RequireText(lText, 'TComboBox', 'NVDA checklist');
  RequireText(lText, 'TCheckBox', 'NVDA checklist');
  RequireText(lText, 'TRadioButton', 'NVDA checklist');
  RequireText(lText, 'TGroupBox', 'NVDA checklist');
  RequireText(lText, 'TRadioGroup', 'NVDA checklist');
  RequireText(lText, 'TPageControl', 'NVDA checklist');
  RequireText(lText, 'TTabSheet', 'NVDA checklist');
  RequireText(lText, 'TToolBar', 'NVDA checklist');
  RequireText(lText, 'TToolButton', 'NVDA checklist');
  RequireText(lText, 'framework-injected English state', 'NVDA checklist');
  RequireText(lText, 'TPanel', 'NVDA checklist');
  RequireText(lText, 'visible hint', 'NVDA checklist');
  RequireText(lText, 'balloon hint', 'NVDA checklist');
  RequireText(lText, 'TStringGrid', 'NVDA checklist');
  RequireText(lText, 'TAdvStringGrid', 'NVDA checklist');
  RequireText(lText, 'Next runtime sync step', 'NVDA checklist');
  RequireText(lText, 'add an explicitly labeled edit', 'NVDA checklist');
  RequireText(lText, 'recreate the `TStringGrid` and form HWNDs', 'NVDA checklist');
  RequireText(lText, 'TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters', 'NVDA checklist');
  RejectText(lText, 'TAccessibilityTmsAdvStringGridAdapters.CreateRegistry', 'NVDA checklist');
  RequireText(lText, 'cell text only', 'NVDA checklist');
  RequireText(lText, 'TAccessibilityScreenReaderDetector', 'NVDA checklist');
  RequireText(lText, 'SPI_GETSCREENREADER', 'NVDA checklist');
  RequireText(lText, 'UiaClientsAreListening', 'NVDA checklist');
  RequireText(lText, 'not a guaranteed screen-reader identity', 'NVDA checklist');
end;

procedure TAccessibilityDocumentationTests.DemoContainsWrappedAndUnwrappedMemoTabs;
var
  lDfmText: string;
  lPasText: string;
begin
  lDfmText := ReadRepoText('demos\AccessibilityDemoMainForm.dfm');
  lPasText := ReadRepoText('demos\AccessibilityDemoMainForm.pas');

  RequireText(lDfmText, 'Caption = ''Memo no wrap''', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''Memo wrap''', 'demo DFM');
  RequireText(lDfmText, 'object memoDetailsUnwrapped: TMemo', 'demo DFM');
  RequireText(lDfmText, 'WordWrap = False', 'demo DFM');
  RequireText(lDfmText, 'object memoDetailsWrapped: TMemo', 'demo DFM');
  RequireText(lDfmText, 'WordWrap = True', 'demo DFM');
  RequireText(lPasText, 'memoDetailsUnwrapped: TMemo;', 'demo form class');
  RequireText(lPasText, 'memoDetailsWrapped: TMemo;', 'demo form class');
  RequireText(lDfmText, 'object btnShowRegularHint: TButton', 'demo DFM');
  RequireText(lDfmText, 'object chkAccessibilityEnabled: TCheckBox', 'demo DFM');
  RequireText(lDfmText, 'object btnApplyFilters: TButton', 'demo DFM');
  RequireText(lDfmText, 'object btnClose: TButton', 'demo DFM');
  RequireText(lDfmText, 'object chkIncludeArchived: TCheckBox', 'demo DFM');
  RequireText(lDfmText, 'object grpViewMode: TGroupBox', 'demo DFM');
  RequireText(lDfmText, 'object rbViewCompact: TRadioButton', 'demo DFM');
  RequireText(lDfmText, 'object rbViewDetailed: TRadioButton', 'demo DFM');
  RequireText(lDfmText, 'object radioGroupDensity: TRadioGroup', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''Regular Hint''', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''Accessibility enabled''', 'demo DFM');
  RequireText(lDfmText, 'Checked = True', 'demo DFM');
  RequireText(lDfmText, 'OnClick = chkAccessibilityEnabledClick', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''Apply Filters''', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''Close''', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''Include archived rows''', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''View mode''', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''Compact''', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''Detailed''', 'demo DFM');
  RequireText(lDfmText, 'Caption = ''Density''', 'demo DFM');
  RequireText(lDfmText, 'Hint = ''Includes archived rows in the demo grids''', 'demo DFM');
  RequireText(lPasText, 'grpViewMode: TGroupBox;', 'demo form class');
  RequireText(lPasText, 'rbViewCompact: TRadioButton;', 'demo form class');
  RequireText(lPasText, 'rbViewDetailed: TRadioButton;', 'demo form class');
  RequireText(lPasText, 'radioGroupDensity: TRadioGroup;', 'demo form class');
  RequireText(lPasText, 'chkAccessibilityEnabled: TCheckBox;', 'demo form class');
  RequireText(lPasText, 'procedure chkAccessibilityEnabledClick(aSender: TObject);', 'demo form class');
  RequireText(lPasText, 'procedure SetDemoAccessibilityFrameworkEnabled(aEnabled: Boolean);',
    'demo form startup helper');
  RequireText(ReadRepoText('demos\AccessibilityComplexDemo.dpr'), 'SetDemoAccessibilityFrameworkEnabled(True);',
    'demo DPR');
end;

procedure TAccessibilityDocumentationTests.DemoProvidesAgentControlModalScenario;
var
  lDfmText: string;
  lPasText: string;
begin
  lDfmText := ReadRepoText('demos\AccessibilityDemoMainForm.dfm');
  lPasText := ReadRepoText('demos\AccessibilityDemoMainForm.pas');

  RequireText(lDfmText, 'object btnShowModal: TButton', 'demo modal scenario');
  RequireText(lDfmText, 'Caption = ''Modal dialog''', 'demo modal scenario');
  RequireText(lDfmText, 'OnClick = btnShowModalClick', 'demo modal scenario');
  RequireText(lPasText, 'procedure TAccessibilityDemoMainForm.btnShowModalClick(aSender: TObject);',
    'demo modal scenario');
  RequireText(lPasText, 'GC(lDialog, CreateMessageDialog(rsAgentControlModalMessage, mtInformation, [mbOK]), g);',
    'demo modal scenario');
  RequireText(lPasText, 'lDialog.ShowModal;',
    'demo modal scenario');
  RejectText(lPasText, 'MessageDlg(rsAgentControlModalMessage, mtInformation, [mbOK], 0);',
    'demo modal scenario');
end;

procedure TAccessibilityDocumentationTests.ReadmeDocumentsInstallAndSupportedScenarios;
var
  lText: string;
begin
  lText := ReadRepoText('README.md');

  RequireText(lText, '## Overview', 'README');
  RequireText(lText, 'two complementary capabilities', 'README');
  RequireText(lText, '### AI agent application control', 'README');
  RequireText(lText, '### Screen-reader accessibility', 'README');
  Assert.IsTrue(Pos('### AI agent application control', lText) <
    Pos('### Screen-reader accessibility', lText),
    'AI agent application control must be presented before screen-reader accessibility.');
  Assert.IsTrue(Pos('### Screen-reader accessibility', lText) < Pos('## Screen-reader installation', lText),
    'The dual-purpose overview must precede installation details.');
  RequireText(lText, 'TAccessibilityManager.Run(Application)', 'README');
  RequireText(lText, 'TAccessibilityManager.Install(Application)', 'README');
  RequireText(lText, 'TAccessibilityManager.Install(Form)', 'README');
  RequireText(lText, 'TAccessibilityManager.Uninstall', 'README');
  RequireText(lText, 'already owns the `Application.Run` block', 'README');
  RequireText(lText, 'idempotent', 'README');
  RequireText(lText, 'Accessibility enabled', 'README');
  RequireText(lText, 'MaxLogic.Accessibility.ScreenReaders', 'README');
  RequireText(lText, 'TAccessibilityScreenReaderDetector.IsLikelyActive', 'README');
  RequireText(lText, 'SPI_GETSCREENREADER', 'README');
  RequireText(lText, 'UiaClientsAreListening', 'README');
  RequireText(lText, 'not a guaranteed screen-reader identity', 'README');
  RequireText(lText, 'TButton', 'README');
  RequireText(lText, 'TComboBox', 'README');
  RequireText(lText, 'TCheckBox', 'README');
  RequireText(lText, 'TRadioButton', 'README');
  RequireText(lText, 'TGroupBox', 'README');
  RequireText(lText, 'TRadioGroup', 'README');
  RequireText(lText, 'TPageControl', 'README');
  RequireText(lText, 'TTabSheet', 'README');
  RequireText(lText, 'TToolBar', 'README');
  RequireText(lText, 'TToolButton', 'README');
  RequireText(lText, 'MSAA', 'README');
  RequireText(lText, 'MSAA bridge', 'README');
  RejectText(lText, 'MSAA compatibility bridge are deferred', 'README');
  RequireText(lText, 'all current `Screen.Forms`', 'README');
  RequireText(lText, 'future active forms', 'README');
  RequireText(lText, 'BasicVclControls', 'README');
  RequireText(lText, 'Hints', 'README');
  RequireText(lText, 'MemoListStatus', 'README');
  RequireText(lText, 'TStringGridCells', 'README');
  RequireText(lText, 'TAdvStringGridCells', 'README');
  RequireText(lText, 'Known limits', 'README');
  RequireText(lText, 'MaxLogicFoundation', 'README');
  RequireText(lText, 'does not depend on this framework', 'README');
  RequireText(lText, 'Microsoft UI Automation provider fragments attached to forms and returned through ' +
    '`WM_GETOBJECT`', 'README');
  RejectText(lText, 'old overlay/static-text approach', 'README');
  RejectText(lText, 'The older `control.click`', 'README');
  RejectText(lText, 'large legacy application', 'README');
  RequireText(lText, 'TMS', 'README');
  RequireText(lText, 'TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters', 'README');
  RequireText(lText, 'TAccessibilityAdapterRegistry.Compose', 'README');
  RejectText(lText, 'TAccessibilityTmsAdvStringGridAdapters.CreateRegistry', 'README');
  RequireText(lText, 'Use the direct provider builder only for diagnostics', 'README');
  RequireText(lText, 'Native Fallback', 'README');
  RequireText(lText, 'TVirtualStringTree', 'README');
end;

procedure TAccessibilityDocumentationTests.ReleaseProjectsUseCompilerCompatibleDebugInformationSetting;
const
  cNumericSetting = '<DCC_DebugInformation>0</DCC_DebugInformation>';
  cRejectedSetting = '<DCC_DebugInformation>false</DCC_DebugInformation>';
var
  lText: string;
begin
  lText := ReadRepoText('projects\MaxLogicAccessibilityFrameworkSmoke.dproj');
  RequireText(lText, cNumericSetting, 'smoke Release project');
  RejectText(lText, cRejectedSetting, 'smoke Release project');

  lText := ReadRepoText('tests\MaxLogicAccessibilityFramework.Tests.dproj');
  RequireText(lText, cNumericSetting, 'test Release project');
  RejectText(lText, cRejectedSetting, 'test Release project');

  lText := ReadRepoText('demos\AccessibilityComplexDemo.dproj');
  RequireText(lText, cNumericSetting, 'demo Release project');
  RejectText(lText, cRejectedSetting, 'demo Release project');
end;

procedure TAccessibilityDocumentationTests.UiaProbeDocumentationListsRunnableScenarios;
var
  lText: string;
begin
  lText := ReadRepoText('docs\uia-probe.md');

  RequireText(lText, 'scripts\run-uia-probe.ps1 -Scenario All', 'UIA probe documentation');
  RequireText(lText, 'BasicVclControls', 'UIA probe documentation');
  RequireText(lText, 'TButton', 'UIA probe documentation');
  RequireText(lText, 'TCheckBox', 'UIA probe documentation');
  RequireText(lText, 'Hints', 'UIA probe documentation');
  RequireText(lText, 'MemoListStatus', 'UIA probe documentation');
  RequireText(lText, 'native-HWND listbox focus speech routing', 'UIA probe documentation');
  RequireText(lText, 'TStringGridCells', 'UIA probe documentation');
  RequireText(lText, 'TAdvStringGridCells', 'UIA probe documentation');
  RequireText(lText, 'UIA_PROBE_OK', 'UIA probe documentation');
  RequireText(lText, 'CacheRequest', 'UIA probe documentation');
end;

initialization
  TDUnitX.RegisterTestFixture(TAccessibilityDocumentationTests);

end.
