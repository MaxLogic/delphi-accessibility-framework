unit MaxLogic.Accessibility.TestProcessState;

{ Process-wide state for the per-test leak monitor.

  WarmUp runs once before the first monitored test. Each step loads one named lazy cache or singleton that the RTL,
  VCL, TMS or framework keeps for the rest of the process, or grows one named process list whose capacity never
  shrinks, so the first test that touches it does not report it as a leak.

  ReleaseCaches runs in the TearDown of fixtures that use the framework. It drops framework process caches that a test
  fills (agent-bridge snapshot state, per-class property lookups, empty retained hook lists). Production keeps these
  caches; only tests reset them. }

interface

type
  TAccessibilityTestProcessState = record
  public
    class procedure ReleaseCaches; static;
    class procedure WarmUp; static;
  end;

implementation

uses
  System.Classes, System.Generics.Collections, System.Generics.Defaults, System.Messaging, System.Rtti, System.SysUtils,
  System.TypInfo,
  Winapi.Windows,
  Xml.Win.msxmldom,
  Vcl.Controls, Vcl.DBGrids, Vcl.ExtCtrls, Vcl.Forms, Vcl.Graphics, Vcl.Menus, Vcl.Themes, Vcl.VirtualImageList,
  AdvCustomControl, AdvGrid, AdvPDFViewer, AdvTreeView, DUnitX.Assert,
  MaxLogic.Accessibility.AgentBridge, MaxLogic.Accessibility.AgentBridge.PipeServer,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Hints,
  MaxLogic.Accessibility.Manager, MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner,
  MaxLogic.Accessibility.VclAdapters;

const
  // Peak counts seen in the full test program, with headroom. Each list keeps its capacity after the items go away.
  cWarmCanvasCount = 16384;
  cWarmFormCount = 2048;
  cWarmDataModuleCount = 64;
  cWarmApplicationComponentCount = 256;
  cWarmMenuItemCount = 1024;
  cWarmMonitorWaitObjectCount = 64;
  cWarmDockSiteCount = 16;
  cWarmSaveFocusedCapacity = 16;

type
  TTmsGraphicElementsAccess = class(TAdvCustomControl);

procedure DisableComponentFieldAddressCache;
begin
  // System.Classes TFieldsCache: TComponent.SetReference caches field offsets for up to 100 owner classes and evicts
  // the least used ones. A test that names components on a new owner class adds or evicts entries. The test program
  // uses the uncached TObject.FieldAddress path instead.
  SetComponentFieldAddressCache(True, 0);
end;

function LoadStringBlock(aModule: HMODULE; aType: PChar; aName: PChar; aParam: LONG_PTR): BOOL; stdcall;
var
  i: Integer;
  lBlock: NativeUInt;
  lRec: TResStringRec;
begin
  Result := True;
  if not IS_INTRESOURCE(aName) then
  begin
    Exit;
  end;

  lBlock := NativeUInt(aName);
  for i := 0 to 15 do
  begin
    lRec.Module := @HInstance;
    lRec.Identifier := (lBlock - 1) * 16 + NativeUInt(i);
    LoadResString(@lRec);
  end;
end;

procedure LoadResourceStringCache;
begin
  // System.SysUtils ResStringLoad caches every resourcestring of a module on first use. Load each string-table entry
  // of this executable once.
  EnumResourceNames(HInstance, RT_STRING, @LoadStringBlock, 0);
end;

function HasOwnClassTypeInfo(aCandidate: NativeUInt; aLow: NativeUInt; aHigh: NativeUInt): Boolean;
var
  lTypeInfo: NativeUInt;
begin
  // A class compiled with RTTI points to a tkClass type info whose type data names the class again.
  lTypeInfo := PNativeUInt(aCandidate - NativeUInt(-vmtTypeInfo))^;
  Result := (lTypeInfo >= aLow) and (lTypeInfo + 2 + 255 + SizeOf(Pointer) <= aHigh) and
    (PTypeInfo(lTypeInfo)^.Kind = tkClass) and (GetTypeData(PTypeInfo(lTypeInfo))^.ClassType = TClass(aCandidate));
end;

function IsModuleClass(aCandidate: NativeUInt; aLow: NativeUInt; aHigh: NativeUInt; aDepth: Integer): Boolean;
var
  lName: NativeUInt;
  lParent: NativeUInt;
begin
  Result := False;
  if (aDepth > 64) or (aCandidate < aLow + NativeUInt(-vmtSelfPtr)) or (aCandidate + SizeOf(Pointer) > aHigh) then
  begin
    Exit;
  end;
  if PNativeUInt(aCandidate - NativeUInt(-vmtSelfPtr))^ <> aCandidate then
  begin
    Exit;
  end;
  if PInteger(aCandidate - NativeUInt(-vmtInstanceSize))^ < SizeOf(Pointer) then
  begin
    Exit;
  end;

  lName := PNativeUInt(aCandidate - NativeUInt(-vmtClassName))^;
  if (lName < aLow) or (lName + 1 >= aHigh) or (PByte(lName)^ = 0) then
  begin
    Exit;
  end;

  lParent := PNativeUInt(aCandidate - NativeUInt(-vmtParent))^;
  if lParent = 0 then
  begin
    Result := aCandidate = NativeUInt(TObject);
  end else if (lParent >= aLow) and (lParent + SizeOf(Pointer) <= aHigh) then
  begin
    Result := IsModuleClass(PNativeUInt(lParent)^, aLow, aHigh, aDepth + 1);
  end;
end;

function ModuleClasses: TArray<TClass>;
var
  i: Integer;
  lAddress: NativeUInt;
  lClasses: TList<TClass>;
  lHigh: NativeUInt;
  lLow: NativeUInt;
  lNtHeaders: PImageNtHeaders;
  lSection: PImageSectionHeader;
  lSectionEnd: NativeUInt;
begin
  // Every class of this executable has a VMT whose self pointer slot holds the class reference. Scan the readable
  // image sections for such slots and keep candidates whose name, parent chain and type info also lie in the image.
  lLow := NativeUInt(HInstance);
  lNtHeaders := PImageNtHeaders(lLow + NativeUInt(PImageDosHeader(lLow)^._lfanew));
  lHigh := lLow + lNtHeaders^.OptionalHeader.SizeOfImage;
  lClasses := TList<TClass>.Create;
  try
    lSection := IMAGE_FIRST_SECTION(lNtHeaders);
    for i := 0 to lNtHeaders^.FileHeader.NumberOfSections - 1 do
    begin
      if (lSection^.Characteristics and IMAGE_SCN_MEM_READ) <> 0 then
      begin
        lAddress := lLow + lSection^.VirtualAddress;
        lSectionEnd := lAddress + lSection^.Misc.VirtualSize;
        while lAddress + SizeOf(Pointer) <= lSectionEnd do
        begin
          if (PNativeUInt(lAddress)^ = lAddress + NativeUInt(-vmtSelfPtr)) and
            IsModuleClass(lAddress + NativeUInt(-vmtSelfPtr), lLow, lHigh, 0) and
            HasOwnClassTypeInfo(lAddress + NativeUInt(-vmtSelfPtr), lLow, lHigh) then
          begin
            lClasses.Add(TClass(lAddress + NativeUInt(-vmtSelfPtr)));
          end;
          Inc(lAddress, SizeOf(Pointer));
        end;
      end;
      Inc(lSection);
    end;
    Result := lClasses.ToArray;
  finally
    lClasses.Free;
  end;
end;

procedure LoadTypeMembers(aType: TRttiType);
begin
  if aType is TRttiInstanceType then
  begin
    aType.GetDeclaredProperties;
    aType.GetDeclaredFields;
  end;
end;

procedure LoadRttiPool;
var
  lClass: TClass;
  lContext: TRttiContext;
  lType: TRttiType;
begin
  // System.Rtti keeps one shared pool of RTTI objects while any TRttiContext lives (DUnitX and the scanner hold one
  // for the whole run). Read the declared properties and fields of every class once: the published type list, and
  // the classes it omits (implementation-section and generic instance classes) through their VMTs.
  lContext := TRttiContext.Create;
  try
    for lType in lContext.GetTypes do
    begin
      LoadTypeMembers(lType);
    end;
    for lClass in ModuleClasses do
    begin
      LoadTypeMembers(lContext.GetType(lClass));
    end;
  finally
    lContext.Free;
  end;
end;

procedure LoadRtlSingletons;
begin
  // System.SysUtils creates each standard TEncoding instance and the BoolToStr text arrays on first use.
  TEncoding.ANSI;
  TEncoding.ASCII;
  TEncoding.BigEndianUnicode;
  TEncoding.Default;
  TEncoding.Unicode;
  TEncoding.UTF7;
  TEncoding.UTF8;
  BoolToStr(True, True);
  // System.Generics.Defaults creates the ordinal string comparer on first use.
  TStringComparer.Ordinal;
  // System.Messaging creates the default message manager on first use.
  TMessageManager.DefaultManager;
end;

procedure FillMonitorWaitObjectCache;
var
  i: Integer;
  lWaitObjects: array[1..cWarmMonitorWaitObjectCount] of Pointer;
begin
  // System.SysUtils keeps every TMonitor wait object, and the holder record it allocates when one is returned, in a
  // cache that is never trimmed; its size is the peak count of concurrent waiters.
  for i := Low(lWaitObjects) to High(lWaitObjects) do
  begin
    lWaitObjects[i] := System.MonitorSupport^.NewWaitObject;
  end;
  for i := Low(lWaitObjects) to High(lWaitObjects) do
  begin
    System.MonitorSupport^.FreeWaitObject(lWaitObjects[i]);
  end;
end;

procedure LoadVclSingletons;
begin
  // Vcl.Themes creates the system style (TUxThemeStyle) on the first StyleServices call.
  StyleServices;
  // Vcl.Graphics keeps every pattern bitmap it allocates; TDockTree asks for this one.
  AllocPatternBitmap(clBlack, clWhite);
end;

procedure AllocateFrameworkLockMonitors;
begin
  // System.TMonitor.Create allocates the monitor of an object on its first lock with SysAllocMem (64 bytes), and the
  // monitor lives as long as the object. The framework's unit-lifetime lock objects get theirs on first use: the pipe
  // server lock (Running) and the diagnostics lock (ProviderHotspotMetrics). ReleaseCaches below locks the
  // agent-bridge command and capture-admission locks.
  TAccessibilityAgentBridgePipeServer.Running;
  TAccessibilityDiagnostics.ProviderHotspotMetrics;
end;

procedure LoadDefaultUiaApi;
begin
  // MaxLogic.Accessibility.ProviderCore creates the default UI Automation API wrapper on first use and keeps it.
  TAccessibilityProviderEvents.ClientsAreListening(nil);
end;

procedure GrowCanvasList;
var
  i: Integer;
  lCanvases: TObjectList<TCanvas>;
begin
  // Vcl.Graphics CanvasList holds every live TCanvas; its capacity is the peak count of live canvases.
  lCanvases := TObjectList<TCanvas>.Create(True);
  try
    lCanvases.Capacity := cWarmCanvasCount;
    for i := 1 to cWarmCanvasCount do
    begin
      lCanvases.Add(TCanvas.Create);
    end;
  finally
    lCanvases.Free;
  end;
end;

procedure GrowScreenLists;
var
  i: Integer;
  lComponents: TObjectList<TComponent>;
begin
  // TScreen FForms and FCustomForms hold every live form, FDataModules every live data module. Their capacity is the
  // peak count.
  lComponents := TObjectList<TComponent>.Create(True);
  try
    for i := 1 to cWarmFormCount do
    begin
      lComponents.Add(TForm.CreateNew(nil));
    end;
    for i := 1 to cWarmDataModuleCount do
    begin
      lComponents.Add(TDataModule.CreateNew(nil));
    end;
  finally
    lComponents.Free;
  end;
end;

procedure GrowDockSiteList;
var
  i: Integer;
  lPanels: TObjectList<TPanel>;
begin
  // Vcl.Controls creates DockSiteList on the first dock site and keeps it; its capacity is the peak dock site count.
  lPanels := TObjectList<TPanel>.Create(True);
  try
    for i := 1 to cWarmDockSiteCount do
    begin
      lPanels.Add(TPanel.Create(nil));
      lPanels.Last.DockSite := True;
    end;
  finally
    lPanels.Free;
  end;
end;

procedure GrowSaveFocusedList;
begin
  // TScreen keeps the previously focused form of each open modal form in SaveFocusedList; its capacity is the peak
  // modal nesting depth.
  if Screen.SaveFocusedList.Capacity < cWarmSaveFocusedCapacity then
  begin
    Screen.SaveFocusedList.Capacity := cWarmSaveFocusedCapacity;
  end;
end;

procedure GrowApplicationComponents;
var
  i: Integer;
  lComponents: TObjectList<TComponent>;
begin
  // Application keeps its component list and, after the first FindComponent, a sorted copy while it owns any
  // component. Both keep their capacity.
  lComponents := TObjectList<TComponent>.Create(True);
  try
    for i := 1 to cWarmApplicationComponentCount do
    begin
      lComponents.Add(TComponent.Create(Application));
    end;
    Application.FindComponent('WarmUpNoSuchComponent');
  finally
    lComponents.Free;
  end;
end;

procedure GrowMenuCommandPool;
var
  i: Integer;
  lItems: TObjectList<TMenuItem>;
begin
  // Vcl.Menus CommandPool (TBits) holds one bit per live menu item command; its size is the peak count.
  lItems := TObjectList<TMenuItem>.Create(True);
  try
    for i := 1 to cWarmMenuItemCount do
    begin
      lItems.Add(TMenuItem.Create(nil));
    end;
  finally
    lItems.Free;
  end;
end;

procedure LoadDbGridIndicators;
var
  i: Integer;
  j: Integer;
  lBitmap: TBitmap;
  lForm: TForm;
  lGrid: TDBGrid;
  lImages: TVirtualImageList;
begin
  // Vcl.DBGrids loads the indicator images into a class-wide TImageCollection on the first grid; each image keeps the
  // bitmap it is first drawn from. The grid's TVirtualImageList subscribes the message classes it listens to.
  lForm := TForm.CreateNew(nil);
  lBitmap := TBitmap.Create;
  try
    lGrid := TDBGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.HandleNeeded;
    for i := 0 to lGrid.ComponentCount - 1 do
    begin
      if lGrid.Components[i] is TVirtualImageList then
      begin
        lImages := TVirtualImageList(lGrid.Components[i]);
        lBitmap.SetSize(lImages.Width, lImages.Height);
        for j := 0 to lImages.Count - 1 do
        begin
          lImages.Draw(lBitmap.Canvas, 0, 0, j);
        end;
      end;
    end;
  finally
    lBitmap.Free;
    lForm.Free;
  end;
end;

procedure LoadTmsRuntimeClasses;
var
  lControl: TAdvCustomControl;
  lControls: TArray<TAdvCustomControl>;
  lForm: TForm;
begin
  // TMS TAdvCustomControl registers its runtime classes (RegisterClass keeps the class names) on first creation, and
  // the PDF viewer loads the MSXML DOM vendor. TAdvCustomControl creates check box and radio button bitmaps in
  // CreateWnd and frees them only in DestroyGraphicElements, never in its destructor; release them here.
  lForm := TForm.CreateNew(nil);
  try
    lControls := [TAdvCustomPDFViewer.Create(lForm), TAdvPDFViewer.Create(lForm), TAdvTreeView.Create(lForm)];
    for lControl in lControls do
    begin
      lControl.Parent := lForm;
      lControl.HandleNeeded;
      TTmsGraphicElementsAccess(lControl).DestroyGraphicElements;
    end;
  finally
    lForm.Free;
  end;
end;

procedure AddMsxmlDomProperty;
begin
  // TMS TAdvGraphicsSVGImport.Create (AdvGraphicsSVGEngine.pas) adds the MSXML ProhibitDTD DOM property on first use;
  // Xml.Win.msxmldom keeps it for the process. TAdvStringGrid creates one through its hint picture.
  MSXMLDOMDocumentFactory.AddDOMProperty('ProhibitDTD', False);
end;

procedure SetAdvGridHintFontName;
var
  lForm: TForm;
  lGrid: TAdvStringGrid;
  lHintInfo: Vcl.Controls.THintInfo;
begin
  // TMS TAdvStringGrid.ShowHintProc (AdvGrid.pas) copies the grid font name into the unit variable WideHintFontName on
  // every hint; the string lives until the next hint replaces it. Show one hint so the first hint test only replaces it.
  lForm := TForm.CreateNew(nil);
  try
    lGrid := TAdvStringGrid.Create(lForm);
    lGrid.Parent := lForm;
    lGrid.ShowHint := True;
    lGrid.HandleNeeded;
    lHintInfo := Default(Vcl.Controls.THintInfo);
    lHintInfo.HintControl := lGrid;
    lGrid.Perform(CM_HINTSHOW, 0, LPARAM(@lHintInfo));
  finally
    lForm.Free;
  end;
end;

procedure FilterWorkerThreadAssertCounter;
var
  lOriginalOnAssert: TProc;
begin
  // DUnitX.TestFramework.TDUnitX.Create registers an Assert.OnAssert callback that inserts every calling thread's
  // ThreadID into a process-wide TDictionary<TThreadID, Cardinal> (FAssertCounters) and never removes dead threads.
  // TDUnitXTestRunner only reads GetAssertCount for the test runner's thread (MainThreadID) to enforce FailsOnNoAsserts.
  // Without filtering out ephemeral worker threads (such as UIA client threads), FAssertCounters grows by 384 B
  // (32 -> 64 buckets of 12-byte TPair<Cardinal, Cardinal>) on the 24th worker thread and is misreported as a test leak.
  lOriginalOnAssert := Assert.OnAssert;
  if Assigned(lOriginalOnAssert) then
  begin
    Assert.OnAssert :=
      procedure
      begin
        if TThread.CurrentThread.ThreadID = MainThreadID then
        begin
          lOriginalOnAssert;
        end;
      end;
  end;
  // Seed the main thread's entry before monitored tests start.
  Assert.IsTrue(True);
end;

class procedure TAccessibilityTestProcessState.ReleaseCaches;
begin
  TAccessibilityAgentBridgeInternals.ResetProcessState;
  TAccessibilityScannerInternals.ResetProcessCaches;
  TAccessibilityVclAdaptersInternals.ResetProcessCaches;
  TAccessibilityVclAdaptersInternals.ReleaseIdleInvokeDispatch;
  TAccessibilityManagerInternals.ResetProcessCaches;
  TAccessibilityHintControllerInternals.ResetProcessCaches;
  TAccessibilityDiagnosticsInternals.ReleaseIdleWriter;
  // Run queued TThread.Queue entries that a test left behind, so their closures are freed in the same test.
  CheckSynchronize;
end;

class procedure TAccessibilityTestProcessState.WarmUp;
begin
  FilterWorkerThreadAssertCounter;
  DisableComponentFieldAddressCache;
  LoadResourceStringCache;
  LoadRttiPool;
  LoadRtlSingletons;
  FillMonitorWaitObjectCache;
  LoadVclSingletons;
  LoadDefaultUiaApi;
  AllocateFrameworkLockMonitors;
  GrowCanvasList;
  GrowScreenLists;
  GrowDockSiteList;
  GrowSaveFocusedList;
  GrowApplicationComponents;
  GrowMenuCommandPool;
  LoadDbGridIndicators;
  LoadTmsRuntimeClasses;
  AddMsxmlDomProperty;
  SetAdvGridHintFontName;
  // The cache release locks objects that are created at unit initialization; their monitors are allocated on the
  // first lock.
  ReleaseCaches;
end;

end.
