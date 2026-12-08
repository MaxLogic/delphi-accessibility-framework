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
    procedure MonitorReportsAllocationKeptAfterTheTest;
    [Test]
    procedure MonitorReportsZeroForReleasedAllocation;
  end;

implementation

uses
  System.Classes,
  MaxLogic.Accessibility.LeakMonitor;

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

initialization
  TDUnitX.RegisterTestFixture(TAccessibilityLeakMonitorTests);

end.
