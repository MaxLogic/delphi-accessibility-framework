program AccessibilityComplexDemo;

{$R *.res}
{$STRONGLINKTYPES ON}

uses
  System.JSON, System.SysUtils,
  {$IF DEFINED(madExcept) AND DEFINED(DEBUG)}
  Winapi.Windows,
  {$IFEND}
  Vcl.Forms,
  {$IF DEFINED(madExcept) AND DEFINED(DEBUG)}
  madExcept, madLinkDisAsm, madListHardware, madListModules, madListProcesses,
  MaxLogic.MadExcept.AiRunner in '..\lib\MaxLogicFoundation\MaxLogic.MadExcept.AiRunner.pas',
  {$IFEND}
  AccessibilityDemoMainForm in 'AccessibilityDemoMainForm.pas' {AccessibilityDemoMainForm},
  MaxLogic.Accessibility.ActionMenus in '..\src\MaxLogic.Accessibility.ActionMenus.pas',
  MaxLogic.Accessibility.AgentBridge in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.pas',
  MaxLogic.Accessibility.AgentBridge.Capture in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.Capture.pas',
  MaxLogic.Accessibility.AgentBridge.LayoutCheck in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.LayoutCheck.pas',
  MaxLogic.Accessibility.AgentBridge.PipeServer in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.PipeServer.pas',
  MaxLogic.Accessibility.AgentBridge.Properties in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.Properties.pas',
  MaxLogic.Accessibility.EditProtection in '..\src\MaxLogic.Accessibility.EditProtection.pas',
  MaxLogic.Accessibility.NativeLabels in '..\src\MaxLogic.Accessibility.NativeLabels.pas',
  MaxLogic.Accessibility.RuntimeSync in '..\src\MaxLogic.Accessibility.RuntimeSync.pas',
  MaxLogic.Accessibility.Diagnostics in '..\src\MaxLogic.Accessibility.Diagnostics.pas',
  MaxLogic.Accessibility.VclControlProvider in '..\src\MaxLogic.Accessibility.VclControlProvider.pas',
  MaxLogic.Accessibility.VclGridCore in '..\src\MaxLogic.Accessibility.VclGridCore.pas',
  MaxLogic.Accessibility.VclHelpers in '..\src\MaxLogic.Accessibility.VclHelpers.pas',
  MaxLogic.Accessibility.VclInvokeDispatch in '..\src\MaxLogic.Accessibility.VclInvokeDispatch.pas',
  MaxLogic.Accessibility.VclListMemoProviders in '..\src\MaxLogic.Accessibility.VclListMemoProviders.pas',
  MaxLogic.Accessibility.VclStringGridProvider in '..\src\MaxLogic.Accessibility.VclStringGridProvider.pas',
  MaxLogic.Accessibility.WindowHooks in '..\src\MaxLogic.Accessibility.WindowHooks.pas',
  MaxLogic.Accessibility.WindowMessages in '..\src\MaxLogic.Accessibility.WindowMessages.pas';

const
  cDemoAgentBridgeMutationsSwitch = '--a11y-agent-bridge-mutations';
  cDemoAgentBridgePipePrefix = '--a11y-agent-bridge-pipe=';
  cDemoAgentBridgeStatusCommand = 'demo.status';
  cDemoAgentBridgeSwitch = '--a11y-agent-bridge';
  cDemoDiagnosticsSwitch = '--a11y-diagnostics';

{$IF DEFINED(madExcept) AND DEFINED(DEBUG)}
procedure RunMadExceptAiProbe;
var
  lBugReport: string;
  lExceptionIntf: IMEException;
begin
  try
    raise Exception.Create('MAD_EXCEPT_AI_PROBE');
  except
    on lException: Exception do
    begin
      lExceptionIntf := madExcept.NewException(etNormal, lException, ExceptAddr, False,
        GetCurrentThreadId, 0, 0, nil, MESettings, esManual);
      lBugReport := lExceptionIntf.GetBugReport(True);
      MaxLogic.MadExcept.AiRunner.SaveAiBugReportAndTerminate(lBugReport);
    end;
  end;
end;
{$IFEND}

function HasCommandLineSwitch(const aSwitch: string): Boolean;
var
  i: Integer;
begin
  for i := 1 to ParamCount do
  begin
    if SameText(ParamStr(i), aSwitch) then
    begin
      Exit(True);
    end;
  end;

  Result := False;
end;

function DemoAgentBridgePipeName: string;
var
  i: Integer;
  lParam: string;
begin
  for i := 1 to ParamCount do
  begin
    lParam := ParamStr(i);
    if SameText(Copy(lParam, 1, Length(cDemoAgentBridgePipePrefix)), cDemoAgentBridgePipePrefix) then
    begin
      Exit(Copy(lParam, Succ(Length(cDemoAgentBridgePipePrefix)), MaxInt));
    end;
  end;

  Result := '';
end;

procedure StartDemoAgentBridgeIfRequested;
var
  lPipeName: string;
begin
  if not HasCommandLineSwitch(cDemoAgentBridgeSwitch) then
  begin
    Exit;
  end;

  lPipeName := DemoAgentBridgePipeName;
  TAccessibilityAgentBridge.RegisterCommand(cDemoAgentBridgeStatusCommand,
    'Return the active form name and visible form count for the accessibility demo.',
    function(const aArgs: TJSONObject): TJSONValue
    var
      lActiveFormName: string;
      lResult: TJSONObject;
    begin
      lActiveFormName := '';
      if Screen.ActiveCustomForm <> nil then
      begin
        lActiveFormName := Screen.ActiveCustomForm.Name;
      end;
      lResult := TJSONObject.Create;
      lResult.AddPair('activeForm', lActiveFormName);
      lResult.AddPair('formCount', TJSONNumber.Create(Screen.CustomFormCount));
      Result := lResult;
    end);
  TAccessibilityAgentBridgePipeServer.Start(lPipeName);
  TAccessibilityDiagnostics.Log('Agent bridge pipe server started: ' + TAccessibilityAgentBridgePipeServer.PipeName);

  if HasCommandLineSwitch(cDemoAgentBridgeMutationsSwitch) then
  begin
    TAccessibilityAgentBridge.SetMutationEnabled(True);
    TAccessibilityDiagnostics.Log('Agent bridge mutations enabled');
  end;
end;

procedure StopDemoAgentBridge;
begin
  TAccessibilityAgentBridge.SetMutationEnabled(False);
  TAccessibilityAgentBridge.UnregisterCommand(cDemoAgentBridgeStatusCommand);
  TAccessibilityAgentBridgePipeServer.Stop;
end;

begin
  {$IF DEFINED(madExcept) AND DEFINED(DEBUG)}
  MaxLogic.MadExcept.AiRunner.ConfigureFromEnvironment;
  if (ParamCount = 1) and SameText(ParamStr(1), '--madexcept-ai-probe') then
  begin
    RunMadExceptAiProbe;
  end;
  {$IFEND}
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Accessibility Framework Demo';
  if HasCommandLineSwitch(cDemoDiagnosticsSwitch) then
  begin
    TAccessibilityDiagnostics.Configure(ChangeFileExt(Application.ExeName, '.a11y.log'));
    TAccessibilityDiagnostics.Log('AccessibilityComplexDemo starting');
  end;
  Application.CreateForm(TAccessibilityDemoMainForm, AccessibilityDemoMain);
  SetDemoAccessibilityFrameworkEnabled(True);
  StartDemoAgentBridgeIfRequested;
  try
    Application.Run;
  finally
    StopDemoAgentBridge;
    SetDemoAccessibilityFrameworkEnabled(False);
    TAccessibilityDiagnostics.Disable;
  end;
end.
