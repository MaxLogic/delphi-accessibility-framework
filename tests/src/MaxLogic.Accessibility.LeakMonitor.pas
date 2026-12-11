unit MaxLogic.Accessibility.LeakMonitor;

{ Per-test leak detection for DUnitX on the RTL memory manager.
  DUnitX calls PreTest/PostTest (and the setup/teardown pairs) around each test and reports a
  memory-leak result when the measured allocation changes. The measurement uses
  GetMemoryManagerState from the System unit, so no third-party memory manager is needed. }

interface

uses
  DUnitX.TestFramework;

type
  TAccessibilityLeakMonitor = class(TInterfacedObject, IMemoryLeakMonitor)
  private
    fPostSetupAllocation: Int64;
    fPostTearDownAllocation: Int64;
    fPostTestAllocation: Int64;
    fPreSetupAllocation: Int64;
    fPreTearDownAllocation: Int64;
    fPreTestAllocation: Int64;
  public
    class function AllocatedBytes: Int64; static;
    class function DetachedMsaaShellBytes: Int64; static;
    class function EffectiveAllocatedBytes: Int64; static;
    class procedure Register; static;
    procedure PostSetUp;
    procedure PostTearDown;
    procedure PostTest;
    procedure PreSetup;
    procedure PreTearDown;
    procedure PreTest;
    function SetUpMemoryAllocated: Int64;
    function TearDownMemoryAllocated: Int64;
    function TestMemoryAllocated: Int64;
  end;

implementation

uses
  DUnitX.IoC,
  MaxLogic.Accessibility.Msaa;

var
  gDetachedHostedShellBlockSize: Int64;
  gDetachedShellBlockSize: Int64;

function MeasureAllocatedBlockSize(aRequestedSize: Integer): Int64;
var
  lBefore: Int64;
  lMem: Pointer;
begin
  lBefore := TAccessibilityLeakMonitor.AllocatedBytes;
  GetMem(lMem, aRequestedSize);
  try
    Result := TAccessibilityLeakMonitor.AllocatedBytes - lBefore;
  finally
    FreeMem(lMem);
  end;
end;

class function TAccessibilityLeakMonitor.AllocatedBytes: Int64;
var
  lSmallBlock: TSmallBlockTypeState;
  lState: TMemoryManagerState;
begin
  {$WARN SYMBOL_PLATFORM OFF}
  GetMemoryManagerState(lState);
  {$WARN SYMBOL_PLATFORM ON}
  Result := Int64(lState.TotalAllocatedMediumBlockSize) + Int64(lState.TotalAllocatedLargeBlockSize);
  for lSmallBlock in lState.SmallBlockTypeStates do
  begin
    Result := Result + Int64(lSmallBlock.UseableBlockSize) * Int64(lSmallBlock.AllocatedBlockCount);
  end;
end;

class function TAccessibilityLeakMonitor.DetachedMsaaShellBytes: Int64;
begin
  if gDetachedShellBlockSize = 0 then
  begin
    gDetachedShellBlockSize := MeasureAllocatedBlockSize(TAccessibilityMsaaInternals.DetachedShellInstanceSize);
  end;
  if gDetachedHostedShellBlockSize = 0 then
  begin
    gDetachedHostedShellBlockSize :=
      MeasureAllocatedBlockSize(TAccessibilityMsaaInternals.DetachedHostedShellInstanceSize);
  end;
  Result :=
    (Int64(TAccessibilityMsaaInternals.LiveDetachedShellCount) * gDetachedShellBlockSize) +
    (Int64(TAccessibilityMsaaInternals.LiveDetachedHostedShellCount) * gDetachedHostedShellBlockSize);
end;

class function TAccessibilityLeakMonitor.EffectiveAllocatedBytes: Int64;
begin
  Result := AllocatedBytes - DetachedMsaaShellBytes;
end;

class procedure TAccessibilityLeakMonitor.Register;
begin
  TDUnitXIoC.DefaultContainer.RegisterType<IMemoryLeakMonitor>(
    function: IMemoryLeakMonitor
    begin
      Result := TAccessibilityLeakMonitor.Create;
    end);
end;

procedure TAccessibilityLeakMonitor.PostSetUp;
begin
  fPostSetupAllocation := EffectiveAllocatedBytes;
end;

procedure TAccessibilityLeakMonitor.PostTearDown;
begin
  fPostTearDownAllocation := EffectiveAllocatedBytes;
end;

procedure TAccessibilityLeakMonitor.PostTest;
begin
  fPostTestAllocation := EffectiveAllocatedBytes;
end;

procedure TAccessibilityLeakMonitor.PreSetup;
begin
  fPreSetupAllocation := EffectiveAllocatedBytes;
end;

procedure TAccessibilityLeakMonitor.PreTearDown;
begin
  fPreTearDownAllocation := EffectiveAllocatedBytes;
end;

procedure TAccessibilityLeakMonitor.PreTest;
begin
  fPreTestAllocation := EffectiveAllocatedBytes;
end;

function TAccessibilityLeakMonitor.SetUpMemoryAllocated: Int64;
begin
  Result := fPostSetupAllocation - fPreSetupAllocation;
end;

function TAccessibilityLeakMonitor.TearDownMemoryAllocated: Int64;
begin
  Result := fPostTearDownAllocation - fPreTearDownAllocation;
end;

function TAccessibilityLeakMonitor.TestMemoryAllocated: Int64;
begin
  Result := fPostTestAllocation - fPreTestAllocation;
end;

end.
