unit MaxLogic.Accessibility.LeakMonitor.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('LeakMonitor')]
  TAccessibilityLeakMonitorTests = class
  public
    [Test]
    procedure MonitorMeasuresSetUpAndTearDownSeparately;
    [Test]
    procedure MonitorReportsAllocationKeptAfterTheTest;
    [Test]
    procedure MonitorReportsZeroForReleasedAllocation;
    [Test]
    procedure MonitorAccountsExactlyForDetachedMsaaShellsAndStillReportsExtraLeaks;
    [Test]
    procedure MonitorStillReportsAttachedMsaaWrapperLeak;
    [Test]
    procedure MonitorReportsZeroWhenPreviouslyDetachedMsaaShellReleases;
    // The test program registers this monitor; the DUnitX default monitor always reports zero.
    [Test]
    procedure RegisteredMonitorResolvesFromTheDUnitXContainer;
  end;

implementation

uses
  System.Classes, System.SysUtils,
  Winapi.oleacc, Winapi.Windows,
  DUnitX.IoC,
  MaxLogic.Accessibility.LeakMonitor, MaxLogic.Accessibility.Msaa, MaxLogic.Accessibility.ProviderCore,
  MaxLogic.Accessibility.UIAutomationCore;

type
  TLeakMonitorProbeNode = class(TAccessibilityProviderNode)
  public
    class function CreateProbe: IAccessibilityProviderNode; static;
  end;

  TLeakMonitorHostedProbeNode = class(TAccessibilityHostedFragmentRoot)
  public
    class function CreateProbe: IAccessibilityProviderNode; static;
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment):
      HResult; override; stdcall;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; override; stdcall;
  end;

class function TLeakMonitorProbeNode.CreateProbe: IAccessibilityProviderNode;
begin
  Result := TLeakMonitorProbeNode.CreateNode([UiaAppendRuntimeId, 999101], 0, nil, nil);
end;

class function TLeakMonitorHostedProbeNode.CreateProbe: IAccessibilityProviderNode;
begin
  Result := TLeakMonitorHostedProbeNode.CreateNode([999102], HWND(12345), nil, nil);
end;

function TLeakMonitorHostedProbeNode.ElementProviderFromPoint(aX: Double; aY: Double;
  out aRetVal: IRawElementProviderFragment): HResult;
begin
  aRetVal := nil;
  Result := S_OK;
end;

function TLeakMonitorHostedProbeNode.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
begin
  aRetVal := nil;
  Result := S_OK;
end;

procedure TAccessibilityLeakMonitorTests.MonitorMeasuresSetUpAndTearDownSeparately;
var
  lKept: TStringList;
  lMonitor: IMemoryLeakMonitor;
begin
  lMonitor := TAccessibilityLeakMonitor.Create;
  lKept := nil;
  try
    lMonitor.PreSetup;
    lKept := TStringList.Create;
    lMonitor.PostSetUp;
    lMonitor.PreTearDown;
    FreeAndNil(lKept);
    lMonitor.PostTearDown;
    Assert.IsTrue(lMonitor.SetUpMemoryAllocated > 0, 'The set-up allocation must count in the set-up delta.');
    Assert.AreEqual<Int64>(-lMonitor.SetUpMemoryAllocated, lMonitor.TearDownMemoryAllocated,
      'The tear-down delta must give back exactly what set-up allocated.');
  finally
    lKept.Free;
  end;
end;

procedure TAccessibilityLeakMonitorTests.MonitorReportsAllocationKeptAfterTheTest;
var
  lKept: TStringList;
  lMonitor: IMemoryLeakMonitor;
begin
  lMonitor := TAccessibilityLeakMonitor.Create;
  lMonitor.PreTest;
  lKept := TStringList.Create;
  try
    lKept.Add('kept until after PostTest');
    lMonitor.PostTest;
    Assert.IsTrue(lMonitor.TestMemoryAllocated > 0, 'An allocation kept past PostTest must count as leaked.');
  finally
    lKept.Free;
  end;
end;

procedure TAccessibilityLeakMonitorTests.MonitorReportsZeroForReleasedAllocation;
var
  lMonitor: IMemoryLeakMonitor;
  lReleased: TStringList;
begin
  lMonitor := TAccessibilityLeakMonitor.Create;
  lMonitor.PreTest;
  lReleased := TStringList.Create;
  try
    lReleased.Add('released before PostTest');
  finally
    lReleased.Free;
  end;
  lMonitor.PostTest;
  Assert.AreEqual<Int64>(0, lMonitor.TestMemoryAllocated, 'Released allocations must not count as leaked.');
end;

procedure TAccessibilityLeakMonitorTests.MonitorAccountsExactlyForDetachedMsaaShellsAndStillReportsExtraLeaks;
var
  lBaselineRaw: Int64;
  lExtra: TObject;
  lExtraSize: Int64;
  lHostedNode: IAccessibilityProviderNode;
  lHostedShell: IAccessible;
  lMonitor: IMemoryLeakMonitor;
  lNode: IAccessibilityProviderNode;
  lRawNode: IRawElementProviderSimple;
  lShell: IAccessible;
begin
  lMonitor := TAccessibilityLeakMonitor.Create;
  lShell := nil;
  lHostedShell := nil;
  lExtra := nil;
  try
    lBaselineRaw := TAccessibilityLeakMonitor.AllocatedBytes;
    lMonitor.PreTest;

    lNode := TLeakMonitorProbeNode.CreateProbe;
    lRawNode := lNode.RawElementProvider;
    lShell := TAccessibilityMsaaBridge.CreateAccessible(lRawNode);
    lRawNode := nil;
    lNode.Disconnect;
    lNode := nil;

    lHostedNode := TLeakMonitorHostedProbeNode.CreateProbe;
    lRawNode := lHostedNode.RawElementProvider;
    lHostedShell := TAccessibilityMsaaBridge.CreateAccessible(lRawNode);
    lRawNode := nil;
    lHostedNode.Disconnect;
    lHostedNode := nil;

    lMonitor.PostTest;
    Assert.IsTrue(TAccessibilityLeakMonitor.AllocatedBytes > lBaselineRaw,
      'Detached MSAA shells must still occupy raw heap bytes.');
    Assert.AreEqual<Int64>(0, lMonitor.TestMemoryAllocated,
      'Exact accounting must offset only live detached MSAA shells.');

    // Falsifiability: an extra leaked allocation alongside detached shells must still be reported with its exact size.
    lMonitor.PreTest;
    lExtra := TObject.Create;
    lExtraSize := TAccessibilityLeakMonitor.AllocatedBytes;
    lMonitor.PostTest;
    Assert.IsTrue(lMonitor.TestMemoryAllocated > 0,
      'An extra leak alongside detached MSAA shells must still be reported.');
    lExtra.Free;
    lExtra := nil;
    Assert.AreEqual<Int64>(lExtraSize - TAccessibilityLeakMonitor.AllocatedBytes, lMonitor.TestMemoryAllocated,
      'Reported leak delta must equal the exact extra allocation size.');
  finally
    lExtra.Free;
    lHostedShell := nil;
    lShell := nil;
  end;
end;

procedure TAccessibilityLeakMonitorTests.MonitorStillReportsAttachedMsaaWrapperLeak;
var
  lMonitor: IMemoryLeakMonitor;
  lNode: IAccessibilityProviderNode;
  lWrapper: IAccessible;
begin
  lMonitor := TAccessibilityLeakMonitor.Create;
  lNode := nil;
  lWrapper := nil;
  try
    lMonitor.PreTest;
    lNode := TLeakMonitorProbeNode.CreateProbe;
    lWrapper := TAccessibilityMsaaBridge.CreateAccessible(lNode.RawElementProvider);
    lMonitor.PostTest;
    Assert.IsTrue(lMonitor.TestMemoryAllocated > 0,
      'A live non-detached MSAA wrapper must still be reported as a leak.');
  finally
    if lNode <> nil then
    begin
      lNode.Disconnect;
    end;
    lWrapper := nil;
    lNode := nil;
  end;
end;

procedure TAccessibilityLeakMonitorTests.MonitorReportsZeroWhenPreviouslyDetachedMsaaShellReleases;
var
  lMonitor: IMemoryLeakMonitor;
  lNode: IAccessibilityProviderNode;
  lRawNode: IRawElementProviderSimple;
  lShell: IAccessible;
begin
  lMonitor := TAccessibilityLeakMonitor.Create;
  lNode := TLeakMonitorProbeNode.CreateProbe;
  lRawNode := lNode.RawElementProvider;
  lShell := TAccessibilityMsaaBridge.CreateAccessible(lRawNode);
  lRawNode := nil;
  lNode.Disconnect;
  lNode := nil;
  try
    lMonitor.PreTest;
    lShell := nil;
    lMonitor.PostTest;
    Assert.AreEqual<Int64>(0, lMonitor.TestMemoryAllocated,
      'Releasing a previously detached MSAA shell must not report a negative leak.');
  finally
    lShell := nil;
  end;
end;

procedure TAccessibilityLeakMonitorTests.RegisteredMonitorResolvesFromTheDUnitXContainer;
var
  lKept: TStringList;
  lMonitor: IMemoryLeakMonitor;
begin
  lMonitor := TDUnitXIoC.DefaultContainer.Resolve<IMemoryLeakMonitor>;
  Assert.IsNotNull(lMonitor, 'The test program must register a memory leak monitor.');
  lMonitor.PreTest;
  lKept := TStringList.Create;
  try
    lMonitor.PostTest;
    Assert.IsTrue(lMonitor.TestMemoryAllocated > 0, 'The registered monitor must measure allocations.');
  finally
    lKept.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TAccessibilityLeakMonitorTests);

end.
