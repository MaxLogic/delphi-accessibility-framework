program MaxLogicAccessibilityFramework.Tests;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  Winapi.Windows,
  DUnitX.Loggers.Console,
  DUnitX.TestFramework,
  DUnitX.TestRunner,
  MaxLogic.Accessibility.AgentBridge.PipeServer.Tests in 'src\MaxLogic.Accessibility.AgentBridge.PipeServer.Tests.pas',
  MaxLogic.Accessibility.AgentBridge.Tests in 'src\MaxLogic.Accessibility.AgentBridge.Tests.pas',
  MaxLogic.Accessibility.AdvStringGrid.Tests in 'src\MaxLogic.Accessibility.AdvStringGrid.Tests.pas',
  MaxLogic.Accessibility.Diagnostics.Tests in 'src\MaxLogic.Accessibility.Diagnostics.Tests.pas',
  MaxLogic.Accessibility.Documentation.Tests in 'src\MaxLogic.Accessibility.Documentation.Tests.pas',
  MaxLogic.Accessibility.HintNotificationListener in 'src\MaxLogic.Accessibility.HintNotificationListener.pas',
  MaxLogic.Accessibility.Hints.Tests in 'src\MaxLogic.Accessibility.Hints.Tests.pas',
  MaxLogic.Accessibility.LeakMonitor in 'src\MaxLogic.Accessibility.LeakMonitor.pas',
  MaxLogic.Accessibility.LeakMonitor.Tests in 'src\MaxLogic.Accessibility.LeakMonitor.Tests.pas',
  MaxLogic.Accessibility.Manager.Tests in 'src\MaxLogic.Accessibility.Manager.Tests.pas',
  MaxLogic.Accessibility.Msaa.Tests in 'src\MaxLogic.Accessibility.Msaa.Tests.pas',
  MaxLogic.Accessibility.ProviderConstruction.Tests in 'src\MaxLogic.Accessibility.ProviderConstruction.Tests.pas',
  MaxLogic.Accessibility.ProviderCore.Tests in 'src\MaxLogic.Accessibility.ProviderCore.Tests.pas',
  MaxLogic.Accessibility.Scanner.Tests in 'src\MaxLogic.Accessibility.Scanner.Tests.pas',
  MaxLogic.Accessibility.ScreenReaders.Tests in 'src\MaxLogic.Accessibility.ScreenReaders.Tests.pas',
  MaxLogic.Accessibility.Smoke.Tests in 'src\MaxLogic.Accessibility.Smoke.Tests.pas',
  MaxLogic.Accessibility.StringGrid.Tests in 'src\MaxLogic.Accessibility.StringGrid.Tests.pas',
  MaxLogic.Accessibility.TestProcessState in 'src\MaxLogic.Accessibility.TestProcessState.pas',
  MaxLogic.Accessibility.Text.Tests in 'src\MaxLogic.Accessibility.Text.Tests.pas',
  MaxLogic.Accessibility.UIAutomationCore.Tests in 'src\MaxLogic.Accessibility.UIAutomationCore.Tests.pas',
  MaxLogic.Accessibility.UiaClientHarness in 'src\MaxLogic.Accessibility.UiaClientHarness.pas',
  MaxLogic.Accessibility.VclAdapters.Tests in 'src\MaxLogic.Accessibility.VclAdapters.Tests.pas',
  AccessibilityDemoMainForm in '..\demos\AccessibilityDemoMainForm.pas' {AccessibilityDemoMainForm},
  MaxLogic.Accessibility.ActionMenus in '..\src\MaxLogic.Accessibility.ActionMenus.pas',
  MaxLogic.Accessibility.AgentBridge in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.pas',
  MaxLogic.Accessibility.AgentBridge.Capture in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.Capture.pas',
  MaxLogic.Accessibility.AgentBridge.DBGrid in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.DBGrid.pas',
  MaxLogic.Accessibility.AgentBridge.LayoutCheck in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.LayoutCheck.pas',
  MaxLogic.Accessibility.AgentBridge.PipeServer in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.PipeServer.pas',
  MaxLogic.Accessibility.AgentBridge.Properties in '..\src\bridge\MaxLogic.Accessibility.AgentBridge.Properties.pas',
  MaxLogic.Accessibility.EditProtection in '..\src\MaxLogic.Accessibility.EditProtection.pas',
  MaxLogic.Accessibility.NativeLabels in '..\src\MaxLogic.Accessibility.NativeLabels.pas',
  MaxLogic.Accessibility.RuntimeSync in '..\src\MaxLogic.Accessibility.RuntimeSync.pas',
  MaxLogic.Accessibility.VclControlProvider in '..\src\MaxLogic.Accessibility.VclControlProvider.pas',
  MaxLogic.Accessibility.VclGridCore in '..\src\MaxLogic.Accessibility.VclGridCore.pas',
  MaxLogic.Accessibility.VclHelpers in '..\src\MaxLogic.Accessibility.VclHelpers.pas',
  MaxLogic.Accessibility.VclInvokeDispatch in '..\src\MaxLogic.Accessibility.VclInvokeDispatch.pas',
  MaxLogic.Accessibility.VclListMemoProviders in '..\src\MaxLogic.Accessibility.VclListMemoProviders.pas',
  MaxLogic.Accessibility.VclStringGridProvider in '..\src\MaxLogic.Accessibility.VclStringGridProvider.pas',
  MaxLogic.Accessibility.WindowHooks in '..\src\MaxLogic.Accessibility.WindowHooks.pas',
  MaxLogic.Accessibility.WindowMessages in '..\src\MaxLogic.Accessibility.WindowMessages.pas';

var
  lLogger: ITestLogger;
  lResults: IRunResults;
  lRunner: ITestRunner;

begin
  try
    if ParamStr(1) = cGridFocusClientSwitch then
    begin
      try
        System.ExitCode := RunGridFocusClient;
      except
        on lClientError: Exception do
        begin
          OutputDebugString(PChar(lClientError.ClassName + ': ' + lClientError.Message));
          System.ExitCode := 1;
        end;
      end;
      Exit;
    end;
    if ParamStr(1) = cApplicationRunChildSwitch then
    begin
      System.ExitCode := RunApplicationRunChild;
      Exit;
    end;
    if IsManagerShutdownChildSwitch(ParamStr(1)) then
    begin
      // The probe sets the exit code during VCL finalization; it starts from 0 here.
      StartManagerShutdownChild(ParamStr(1));
      Exit;
    end;
    TDUnitX.CheckCommandLine;
    TAccessibilityLeakMonitor.Register;
    TAccessibilityTestProcessState.WarmUp;

    lRunner := TDUnitX.CreateRunner;
    lRunner.UseRTTI := True;
    lRunner.FailsOnNoAsserts := True;

    lLogger := TDUnitXConsoleLogger.Create(False);
    lRunner.AddLogger(lLogger);

    lResults := lRunner.Execute;
    Writeln(Format('DUNITX_RESULT tests=%d passed=%d failures=%d errors=%d ignored=%d',
      [lResults.TestCount, lResults.PassCount, lResults.FailureCount, lResults.ErrorCount, lResults.IgnoredCount]));

    if (not lResults.AllPassed) or (lResults.IgnoredCount > 0) or (lResults.TestCount <= 0) then
    begin
      System.ExitCode := 1;
    end;
  except
    on lException: Exception do
    begin
      Writeln(lException.ClassName, ': ', lException.Message);
      System.ExitCode := 1;
    end;
  end;
end.
