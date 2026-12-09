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
    // The test program registers this monitor; the DUnitX default monitor always reports zero.
    [Test]
    procedure RegisteredMonitorResolvesFromTheDUnitXContainer;
  end;

implementation

uses
  System.Classes, System.SysUtils,
  DUnitX.IoC,
  MaxLogic.Accessibility.LeakMonitor;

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
