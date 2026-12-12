unit MaxLogic.Accessibility.Msaa;

interface

uses
  Winapi.oleacc, Winapi.Windows,
  MaxLogic.Accessibility.UIAutomationCore;

type
  // Applies native MSAA Name annotations to HWNDs on the calling COM apartment.
  IAccessibilityNativeNameAnnotator = interface
    ['{1B1F6762-ED9D-40E8-8917-60F86019169E}']
    // Opens a batch and returns the HRESULT if annotation services are unavailable.
    function BeginBatch: HResult;
    function SetName(aHwnd: HWND; const aName: string): HResult;
    function ClearName(aHwnd: HWND): HResult;
    procedure EndBatch;
  end;

  // Supplies native MSAA item check state annotations (PROPID_ACC_STATE) to TCustomCheckListBox HWNDs.
  IAccessibilityNativeCheckListStateAnnotator = interface
    ['{3F95E4A2-7D31-4C5E-A2E8-4B18D6E07419}']
    function Attach(aHwnd: HWND): HResult;
    function Detach(aHwnd: HWND): HResult;
  end;

  TAccessibilityMsaaBridge = record
  public
    class function CreateAccessible(const aProvider: IRawElementProviderSimple): IAccessible; static;
    // Creates an annotator that holds the COM service only between BeginBatch and EndBatch.
    class function CreateNativeNameAnnotator: IAccessibilityNativeNameAnnotator; static;
    class function CreateNativeCheckListStateAnnotator: IAccessibilityNativeCheckListStateAnnotator; static;
    class function TryHandleGetObject(aWParam: WPARAM; aLParam: LPARAM;
      const aProvider: IRawElementProviderSimple; out aResult: LRESULT): Boolean; overload; static;
    class function TryHandleGetObject(aWParam: WPARAM; aLParam: LPARAM;
      const aProvider: IRawElementProviderSimple; var aAccessible: IAccessible; out aResult: LRESULT): Boolean;
      overload; static;
  end;

  // Converts a point of aWindow from this thread's logical screen coordinates to physical screen coordinates, with
  // the contract of LogicalToPhysicalPointForPerMonitorDPI.
  TAccessibilityMsaaPointConversion = function(aWindow: HWND; var aPoint: TPoint): BOOL; stdcall;

  // Reports the DPI aWindow is drawn at and the effective DPI of its monitor, with the contract of GetDpiForWindow
  // and GetDpiForMonitor(MDT_EFFECTIVE_DPI).
  TAccessibilityMsaaWindowDpiQuery = function(aWindow: HWND; out aLogicalDpi, aPhysicalDpi: UINT): BOOL; stdcall;

  TAccessibilityMsaaInternals = record
  public
    class function DetachedHostedShellInstanceSize: Integer; static;
    class function DetachedShellInstanceSize: Integer; static;
    class function LiveDetachedHostedShellCount: Integer; static;
    class function LiveDetachedShellCount: Integer; static;
    class function LiveWrapperCount: Integer; static;
    // Replaces the logical-to-physical conversion, so tests can emulate display scaling. Nil restores the default.
    class procedure SetLogicalToPhysicalPoint(aConversion: TAccessibilityMsaaPointConversion); static;
    // Replaces the window and monitor DPI query, so tests can emulate display scaling. Nil restores the default.
    class procedure SetWindowDpiQuery(aQuery: TAccessibilityMsaaWindowDpiQuery); static;
  end;

implementation

uses
  System.Classes, System.Math, System.SysUtils, System.Types, System.Variants, System.Win.ComObj,
  Winapi.ActiveX, Winapi.MultiMon,
  Vcl.ActnList, Vcl.ActnMan, Vcl.ActnMenus, Vcl.CheckLst, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclAdapters, MaxLogic.Accessibility.WindowMessages;

type
  TActionBarAccess = class(TCustomActionBar);
  TActionMenuBarAccess = class(TCustomActionMenuBar);

  // Windows SDK 10.0.26100.0 oleacc.h passes HWND by value. The Delphi 12 Winapi.OleAcc
  // declaration uses var _RemotableHandle. Unused slots below are never called.
  IAccPropServicesHwnd = interface(IUnknown)
    ['{6E26E776-04F0-495D-80E4-3330352E3169}']
    procedure SetPropValue; stdcall;
    procedure SetPropServer; stdcall;
    procedure ClearProps; stdcall;
    procedure SetHwndProp; stdcall;
    function SetHwndPropStr(aHwnd: HWND; aObjectId, aChildId: DWORD; aPropertyId: TGUID;
      aText: PWideChar): HResult; stdcall;
    function SetHwndPropServer(aHwnd: HWND; aObjectId, aChildId: DWORD; aProperties: PGUID;
      aPropertyCount: Integer; const aServer: IAccPropServer; aScope: AnnoScope): HResult; stdcall;
    function ClearHwndProps(aHwnd: HWND; aObjectId, aChildId: DWORD; aProperties: PGUID;
      aPropertyCount: Integer): HResult; stdcall;
    procedure ComposeHwndIdentityString; stdcall;
    function DecomposeHwndIdentityString(aIdString: PByte; aIdStringLen: DWORD;
      out aHwnd: HWND; out aObjectId, aChildId: DWORD): HResult; stdcall;
  end;

  TAccessibilityNativeNameAnnotator = class(TInterfacedObject, IAccessibilityNativeNameAnnotator)
  private
    fServices: IAccPropServicesHwnd;
  public
    function BeginBatch: HResult;
    function SetName(aHwnd: HWND; const aName: string): HResult;
    function ClearName(aHwnd: HWND): HResult;
    procedure EndBatch;
  end;

  TAccessibilityCheckListStateServer = class(TInterfacedObject, IAccPropServer)
  private
    fServices: IAccPropServicesHwnd;
  public
    function GetPropValue(var aIdString: Byte; aIdStringLen: LongWord; aPropertyId: TGUID;
      out aValue: OleVariant; out aHasProp: Integer): HResult; stdcall;
  end;

  TAccessibilityNativeCheckListStateAnnotator = class(TInterfacedObject,
    IAccessibilityNativeCheckListStateAnnotator)
  public
    function Attach(aHwnd: HWND): HResult;
    function Detach(aHwnd: HWND): HResult;
  end;

  TAccessibilityMsaaProvider = class(TInterfacedObject, IDispatch, IAccessible,
    IAccessibilityMsaaWrapperDetachInternal)
  private
    fChildAccess: IAccessibilityProviderChildAccess;
    fDetached: Boolean;
    fFlags: Byte;
    fDirectAccess: IAccessibilityProviderDirectAccess;
    fGeometryAccess: IAccessibilityProviderGeometryAccess;
    fProvider: IRawElementProviderSimple;
    fRootAccess: IAccessibilityProviderRootAccess;
    function ActionBar: TCustomActionBar;
    function ActionBarItem(const aChild: OleVariant): TCustomActionControl;
    function ActionBarDefaultItem(const aChild: OleVariant): TCustomActionControl;
    function ChildAccess: IAccessibilityProviderChildAccess;
    function DirectAccess: IAccessibilityProviderDirectAccess;
    function Fragment: IRawElementProviderFragment;
    function GeometryAccess: IAccessibilityProviderGeometryAccess;
    function HitTestNativeChildWindow(x: Integer; y: Integer): OleVariant;
    function InvokeProvider(out aProvider: IInvokeProvider): Boolean;
    function NavigateNativeChildWindow(aNavDir: Integer; const aStart: OleVariant;
      out aEndUpAt: OleVariant): HResult;
    function ProviderBoolProperty(aPropertyId: PROPERTYID; aDefault: Boolean): Boolean;
    function ProviderIntProperty(aPropertyId: PROPERTYID; aDefault: Integer): Integer;
    function ProviderStringProperty(aPropertyId: PROPERTYID): string;
    function ResolveActionBar(out aWindow: HWND): TCustomActionBar;
    function RootAccess: IAccessibilityProviderRootAccess;
    procedure ReportBoundaryException(const aBoundary: string; aError: TObject);
    function SelectionItemProvider(out aProvider: ISelectionItemProvider): Boolean;
    function SelfChild(const aChild: OleVariant): Boolean;
    function ToggleProvider(out aProvider: IToggleProvider): Boolean;
    function TryGetScreenScaleWindow(out aWindow: HWND): Boolean;
    function TryGetStandardClient(out aClient: IAccessible): Boolean;
    function TryGetLogicalFocus(out aChildId: Integer; out aAllowNativeFocus: Boolean): Boolean;
    function TryGetSelectionItemSelected(out aSelected: Boolean): Boolean;
    function TryGetToggleState(out aToggleState: ToggleState): Boolean;
  protected
    procedure AdjustDetachedShellCount(aDelta: Integer); virtual;
  public
    constructor Create(const aProvider: IRawElementProviderSimple);
    constructor CreateForNode(const aProvider: IRawElementProviderSimple; aNode: TAccessibilityProviderNode);
    destructor Destroy; override;
    procedure DetachFromDisconnectedProvider;
    function Get_accParent(out ppdispParent: IDispatch): HResult; stdcall;
    function Get_accChildCount(out pcountChildren: Integer): HResult; stdcall;
    function Get_accChild(varChild: OleVariant; out ppdispChild: IDispatch): HResult; stdcall;
    function Get_accName(varChild: OleVariant; out pszName: WideString): HResult; stdcall;
    function Get_accValue(varChild: OleVariant; out pszValue: WideString): HResult; stdcall;
    function Get_accDescription(varChild: OleVariant; out pszDescription: WideString): HResult; stdcall;
    function Get_accRole(varChild: OleVariant; out pvarRole: OleVariant): HResult; stdcall;
    function Get_accState(varChild: OleVariant; out pvarState: OleVariant): HResult; stdcall;
    function Get_accHelp(varChild: OleVariant; out pszHelp: WideString): HResult; stdcall;
    function Get_accHelpTopic(out pszHelpFile: WideString; varChild: OleVariant; out pidTopic: Integer): HResult;
      stdcall;
    function Get_accKeyboardShortcut(varChild: OleVariant; out pszKeyboardShortcut: WideString): HResult; stdcall;
    function Get_accFocus(out pvarChild: OleVariant): HResult; stdcall;
    function Get_accSelection(out pvarChildren: OleVariant): HResult; stdcall;
    function Get_accDefaultAction(varChild: OleVariant; out pszDefaultAction: WideString): HResult; stdcall;
    function accSelect(flagsSelect: Integer; varChild: OleVariant): HResult; stdcall;
    function accLocation(out pxLeft: Integer; out pyTop: Integer; out pcxWidth: Integer; out pcyHeight: Integer;
      varChild: OleVariant): HResult; stdcall;
    function accNavigate(navDir: Integer; varStart: OleVariant; out pvarEndUpAt: OleVariant): HResult; stdcall;
    function accHitTest(xLeft: Integer; yTop: Integer; out pvarChild: OleVariant): HResult; stdcall;
    function accDoDefaultAction(varChild: OleVariant): HResult; stdcall;
    function Set_accName(varChild: OleVariant; const pszName: WideString): HResult; stdcall;
    function Set_accValue(varChild: OleVariant; const pszValue: WideString): HResult; stdcall;
    function GetIDsOfNames(const IID: TGUID; Names: Pointer; NameCount: Integer; LocaleID: Integer;
      DispIDs: Pointer): HRESULT; stdcall;
    function GetTypeInfo(Index: Integer; LocaleID: Integer; out TypeInfo): HRESULT; stdcall;
    function GetTypeInfoCount(out Count: Integer): HRESULT; stdcall;
    function Invoke(DispID: Integer; const IID: TGUID; LocaleID: Integer; Flags: Word; var Params;
      VarResult: Pointer; ExcepInfo: Pointer; ArgErr: Pointer): HRESULT; stdcall;
  end;

  // The MSAA proxy uses this HWND to recognize the grid already present in the UIA tree.
  TAccessibilityHostedMsaaProvider = class(TAccessibilityMsaaProvider, IOleWindow)
  protected
    procedure AdjustDetachedShellCount(aDelta: Integer); override;
  public
    function GetWindow(out aWindow: HWND): HResult; stdcall;
    function ContextSensitiveHelp(aEnterMode: BOOL): HResult; stdcall;
  end;

procedure TAccessibilityMsaaProvider.ReportBoundaryException(const aBoundary: string; aError: TObject);
begin
  LogProviderBoundaryException(fProvider, aBoundary, aError);
end;

function TAccessibilityHostedMsaaProvider.GetWindow(out aWindow: HWND): HResult;
var
  lAccess: IAccessibilityProviderDirectAccess;
begin
  try
    aWindow := 0;
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    lAccess := DirectAccess;
    if (lAccess = nil) or not lAccess.TryGetNativeWindowHandle(aWindow) then
    begin
      Exit(E_FAIL);
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA GetWindow', ExceptObject);
    aWindow := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityHostedMsaaProvider.ContextSensitiveHelp(aEnterMode: BOOL): HResult;
begin
  Result := E_NOTIMPL;
end;

function TAccessibilityNativeNameAnnotator.BeginBatch: HResult;
begin
  fServices := nil;
  Result := CoCreateInstance(CLSID_AccPropServices, nil, CLSCTX_INPROC_SERVER, IAccPropServicesHwnd, fServices);
  if Failed(Result) then
  begin
    fServices := nil;
  end;
end;

function TAccessibilityNativeNameAnnotator.SetName(aHwnd: HWND; const aName: string): HResult;
begin
  if fServices = nil then
  begin
    Exit(E_UNEXPECTED);
  end;
  Result := fServices.SetHwndPropStr(aHwnd, DWORD(OBJID_CLIENT), CHILDID_SELF, PROPID_ACC_NAME, PWideChar(aName));
end;

function TAccessibilityNativeNameAnnotator.ClearName(aHwnd: HWND): HResult;
var
  lProperty: TGUID;
begin
  if fServices = nil then
  begin
    Exit(E_UNEXPECTED);
  end;
  lProperty := PROPID_ACC_NAME;
  Result := fServices.ClearHwndProps(aHwnd, DWORD(OBJID_CLIENT), CHILDID_SELF, @lProperty, 1);
end;

procedure TAccessibilityNativeNameAnnotator.EndBatch;
begin
  fServices := nil;
end;

function TAccessibilityCheckListStateServer.GetPropValue(var aIdString: Byte; aIdStringLen: LongWord;
  aPropertyId: TGUID; out aValue: OleVariant; out aHasProp: Integer): HResult;
var
  lChildId: DWORD;
  lControl: TWinControl;
  lHwnd: HWND;
  lIndex: Integer;
  lList: TCustomCheckListBox;
  lNativeState: OleVariant;
  lObjectId: DWORD;
  lState: TCheckBoxState;
  lStateBits: Integer;
  lStdAcc: IAccessible;
  lStdPtr: Pointer;
begin
  aValue := Unassigned;
  aHasProp := 0;
  Result := S_OK;
  try
    if not IsEqualGUID(aPropertyId, PROPID_ACC_STATE) then
    begin
      Exit;
    end;
    if fServices = nil then
    begin
      if Failed(CoCreateInstance(CLSID_AccPropServices, nil, CLSCTX_INPROC_SERVER,
        IAccPropServicesHwnd, fServices)) or (fServices = nil) then
      begin
        Exit;
      end;
    end;
    if Failed(fServices.DecomposeHwndIdentityString(@aIdString, aIdStringLen, lHwnd, lObjectId, lChildId)) then
    begin
      Exit;
    end;
    if (lObjectId <> DWORD(OBJID_CLIENT)) or (lChildId = CHILDID_SELF) then
    begin
      Exit;
    end;
    lControl := FindControl(lHwnd);
    if not (lControl is TCustomCheckListBox) then
    begin
      Exit;
    end;
    lList := TCustomCheckListBox(lControl);
    if (csDestroying in lList.ComponentState) or not lList.HandleAllocated or (lList.Handle <> lHwnd) then
    begin
      Exit;
    end;
    lIndex := Integer(lChildId) - 1;
    if (lIndex < 0) or (lIndex >= lList.Items.Count) or lList.Header[lIndex] then
    begin
      Exit;
    end;
    lState := lList.State[lIndex];
    if lState = cbUnchecked then
    begin
      Exit;
    end;
    lStdPtr := nil;
    if Failed(CreateStdAccessibleObject(lHwnd, Longint(OBJID_CLIENT), IAccessible, lStdPtr)) or
      (lStdPtr = nil) then
    begin
      Exit;
    end;
    Pointer(lStdAcc) := lStdPtr;
    lNativeState := Unassigned;
    if Failed(lStdAcc.Get_accState(OleVariant(Integer(lChildId)), lNativeState)) or VarIsEmpty(lNativeState) or
      VarIsNull(lNativeState) then
    begin
      Exit;
    end;
    lStateBits := Integer(lNativeState);
    if lState = cbChecked then
    begin
      lStateBits := lStateBits or STATE_SYSTEM_CHECKED;
    end else if lState = cbGrayed then
    begin
      lStateBits := lStateBits or STATE_SYSTEM_MIXED;
    end;
    aValue := lStateBits;
    aHasProp := 1;
  except
    // Translate Delphi exceptions before they cross the COM callback boundary.
    aValue := Unassigned;
    aHasProp := 0;
    Result := S_OK;
  end;
end;

function TAccessibilityNativeCheckListStateAnnotator.Attach(aHwnd: HWND): HResult;
var
  lProperty: TGUID;
  lServices: IAccPropServicesHwnd;
begin
  if aHwnd = 0 then
  begin
    Exit(E_INVALIDARG);
  end;
  Result := CoCreateInstance(CLSID_AccPropServices, nil, CLSCTX_INPROC_SERVER,
    IAccPropServicesHwnd, lServices);
  if Failed(Result) then
  begin
    Exit;
  end;
  lProperty := PROPID_ACC_STATE;
  Result := lServices.SetHwndPropServer(aHwnd, DWORD(OBJID_CLIENT), CHILDID_SELF, @lProperty, 1,
    TAccessibilityCheckListStateServer.Create, ANNO_CONTAINER);
end;

function TAccessibilityNativeCheckListStateAnnotator.Detach(aHwnd: HWND): HResult;
var
  lProperty: TGUID;
  lServices: IAccPropServicesHwnd;
begin
  if aHwnd = 0 then
  begin
    Exit(E_INVALIDARG);
  end;
  Result := CoCreateInstance(CLSID_AccPropServices, nil, CLSCTX_INPROC_SERVER,
    IAccPropServicesHwnd, lServices);
  if Failed(Result) then
  begin
    Exit;
  end;
  lProperty := PROPID_ACC_STATE;
  Result := lServices.ClearHwndProps(aHwnd, DWORD(OBJID_CLIENT), CHILDID_SELF, @lProperty, 1);
end;

type
  // Maps between this thread's logical screen coordinates and physical screen coordinates for one top-level window.
  // MSAA passes physical points to accHitTest and expects physical rectangles from accLocation. A DPI-unaware or
  // system-aware window works in logical coordinates, and DWM scales the whole window by the ratio of the monitor's
  // effective DPI to the DPI the window is drawn at. For a per-monitor-aware window, and at 100 %, both DPIs are
  // equal and the coordinates stay unchanged.
  //
  // The ratio comes from the two DPI values, never from converted points: each converted point is rounded, so a ratio
  // or an edge measured from them misplaces boundary pixels at fractional scales and in small windows. The only
  // converted point is the window's own top-left, which always lies inside the window. Logical pixel X covers the
  // physical pixels p with floor((p - PhysicalOrigin) * LogicalDpi / PhysicalDpi) = X - LogicalOrigin.
  TMsaaScreenScale = record
    LogicalDpi: Integer;
    LogicalOrigin: TPoint;
    PhysicalDpi: Integer;
    PhysicalOrigin: TPoint;
    // The logical point whose logical pixel holds the physical pixel aPoint.
    function ToLogical(const aPoint: TPoint): TPoint;
    // Floors the near and rounds up the exclusive far edges, so the physical rectangle covers the element and grows
    // by less than one physical pixel on each side.
    function ToPhysicalRect(const aRect: TRect): TRect;
  end;

  TGetAwarenessFromDpiAwarenessContextFunction = function(aValue: DPI_AWARENESS_CONTEXT): Integer; stdcall;
  TGetDpiForWindowFunction = function(aWindow: HWND): UINT; stdcall;
  TGetDpiForMonitorFunction = function(aMonitor: HMONITOR; aDpiType: Integer; out aDpiX, aDpiY: UINT): HResult;
    stdcall;
  TGetWindowDpiAwarenessContextFunction = function(aWindow: HWND): DPI_AWARENESS_CONTEXT; stdcall;
  TSetThreadDpiAwarenessContextFunction = function(aContext: DPI_AWARENESS_CONTEXT): DPI_AWARENESS_CONTEXT; stdcall;

const
  cDpiAwarenessPerMonitorAware = 2;
  cMdtEffectiveDpi = 0;
  cMsaaFlagProviderNode = 1 shl 0;

var
  gLiveDetachedHostedMsaaShellCount: Integer;
  gLiveDetachedMsaaShellCount: Integer;
  gLiveMsaaWrapperCount: Integer;
  gLogicalToPhysicalPoint: TAccessibilityMsaaPointConversion;
  gWindowDpiQuery: TAccessibilityMsaaWindowDpiQuery;
  // Resolved once by LoadDpiFunctions. Concurrent first calls store the same addresses, and gDpiFunctionsLoaded is set
  // after them.
  gDpiFunctionsLoaded: Boolean;
  gGetAwarenessFromDpiAwarenessContext: TGetAwarenessFromDpiAwarenessContextFunction;
  gGetDpiForMonitor: TGetDpiForMonitorFunction;
  gGetDpiForWindow: TGetDpiForWindowFunction;
  gGetWindowDpiAwarenessContext: TGetWindowDpiAwarenessContextFunction;
  gSetThreadDpiAwarenessContext: TSetThreadDpiAwarenessContextFunction;

class function TAccessibilityMsaaInternals.DetachedHostedShellInstanceSize: Integer;
begin
  Result := TAccessibilityHostedMsaaProvider.InstanceSize;
end;

class function TAccessibilityMsaaInternals.DetachedShellInstanceSize: Integer;
begin
  Result := TAccessibilityMsaaProvider.InstanceSize;
end;

class function TAccessibilityMsaaInternals.LiveDetachedHostedShellCount: Integer;
begin
  Result := AtomicCmpExchange(gLiveDetachedHostedMsaaShellCount, 0, 0);
end;

class function TAccessibilityMsaaInternals.LiveDetachedShellCount: Integer;
begin
  Result := AtomicCmpExchange(gLiveDetachedMsaaShellCount, 0, 0);
end;

class function TAccessibilityMsaaInternals.LiveWrapperCount: Integer;
begin
  Result := AtomicCmpExchange(gLiveMsaaWrapperCount, 0, 0);
end;

class procedure TAccessibilityMsaaInternals.SetLogicalToPhysicalPoint(aConversion: TAccessibilityMsaaPointConversion);
begin
  gLogicalToPhysicalPoint := aConversion;
end;

class procedure TAccessibilityMsaaInternals.SetWindowDpiQuery(aQuery: TAccessibilityMsaaWindowDpiQuery);
begin
  gWindowDpiQuery := aQuery;
end;

function LogicalToPhysicalWindowPoint(aWindow: HWND; var aPoint: TPoint): Boolean;
begin
  if Assigned(gLogicalToPhysicalPoint) then
  begin
    Exit(gLogicalToPhysicalPoint(aWindow, aPoint));
  end;
  Result := LogicalToPhysicalPointForPerMonitorDPI(aWindow, aPoint);
end;

// GetDpiForWindow and SetThreadDpiAwarenessContext need Windows 10 1607, GetDpiForMonitor Windows 8.1; without them
// the scale is unknown and coordinates stay unchanged.
procedure LoadDpiFunctions;
var
  lShcore: HMODULE;
  lUser32: HMODULE;
begin
  if gDpiFunctionsLoaded then
  begin
    Exit;
  end;
  lUser32 := GetModuleHandle(user32);
  if lUser32 <> 0 then
  begin
    @gGetAwarenessFromDpiAwarenessContext := GetProcAddress(lUser32, 'GetAwarenessFromDpiAwarenessContext');
    @gGetDpiForWindow := GetProcAddress(lUser32, 'GetDpiForWindow');
    @gGetWindowDpiAwarenessContext := GetProcAddress(lUser32, 'GetWindowDpiAwarenessContext');
    @gSetThreadDpiAwarenessContext := GetProcAddress(lUser32, 'SetThreadDpiAwarenessContext');
  end;
  // shcore.dll stays loaded for the process lifetime once loaded.
  lShcore := LoadLibrary('shcore.dll');
  if lShcore <> 0 then
  begin
    @gGetDpiForMonitor := GetProcAddress(lShcore, 'GetDpiForMonitor');
  end;
  gDpiFunctionsLoaded := True;
end;

// The DPI aWindow is drawn at (96 when DPI-unaware, the system DPI when system-aware, the monitor DPI when
// per-monitor-aware) and the effective DPI of the monitor it is on.
function DefaultWindowDpi(aWindow: HWND; out aLogicalDpi, aPhysicalDpi: UINT): BOOL; stdcall;
var
  lDpiY: UINT;
  lMonitor: HMONITOR;
  lPrevious: DPI_AWARENESS_CONTEXT;
begin
  Result := False;
  aLogicalDpi := 0;
  aPhysicalDpi := 0;
  LoadDpiFunctions;
  if not Assigned(gGetDpiForWindow) or not Assigned(gGetDpiForMonitor) or
    not Assigned(gSetThreadDpiAwarenessContext) then
  begin
    Exit;
  end;
  aLogicalDpi := gGetDpiForWindow(aWindow);
  lMonitor := MonitorFromWindow(aWindow, MONITOR_DEFAULTTONEAREST);
  if (aLogicalDpi = 0) or (lMonitor = 0) then
  begin
    Exit;
  end;
  // GetDpiForMonitor virtualizes the result for a DPI-unaware or system-aware calling thread (96 or the system DPI),
  // so the query runs as a per-monitor-aware thread.
  lPrevious := gSetThreadDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  if lPrevious = nil then
  begin
    lPrevious := gSetThreadDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE);
    if lPrevious = nil then
    begin
      Exit;
    end;
  end;
  try
    Result := Succeeded(gGetDpiForMonitor(lMonitor, cMdtEffectiveDpi, aPhysicalDpi, lDpiY)) and (aPhysicalDpi <> 0);
  finally
    gSetThreadDpiAwarenessContext(lPrevious);
  end;
end;

// The scale of aWindow's top-level window. False when both DPIs are equal (per-monitor-aware, or 100 %) or when the
// DPIs or the window origin cannot be determined; the caller then keeps coordinates unchanged.
function TryGetScreenScale(aWindow: HWND; out aScale: TMsaaScreenScale): Boolean;
var
  lLogicalDpi: UINT;
  lPhysicalDpi: UINT;
  lRoot: HWND;
  lWindowRect: TRect;
begin
  aScale := Default(TMsaaScreenScale);
  if aWindow = 0 then
  begin
    Exit(False);
  end;
  lRoot := GetAncestor(aWindow, GA_ROOT);
  if lRoot = 0 then
  begin
    lRoot := aWindow;
  end;

  if Assigned(gWindowDpiQuery) then
  begin
    Result := gWindowDpiQuery(lRoot, lLogicalDpi, lPhysicalDpi);
  end else begin
    LoadDpiFunctions;
    if Assigned(gGetWindowDpiAwarenessContext) and Assigned(gGetAwarenessFromDpiAwarenessContext) and
      (gGetAwarenessFromDpiAwarenessContext(gGetWindowDpiAwarenessContext(lRoot)) = cDpiAwarenessPerMonitorAware) then
    begin
      // Per-monitor-aware windows always have LogicalDpi = PhysicalDpi, so coordinates stay unchanged.
      Exit(False);
    end;
    Result := DefaultWindowDpi(lRoot, lLogicalDpi, lPhysicalDpi);
  end;
  if not Result or (lLogicalDpi = 0) or (lPhysicalDpi = 0) or (lLogicalDpi = lPhysicalDpi) or
    (lLogicalDpi > UINT(MaxInt)) or (lPhysicalDpi > UINT(MaxInt)) or not GetWindowRect(lRoot, lWindowRect) then
  begin
    Exit(False);
  end;
  aScale.LogicalDpi := Integer(lLogicalDpi);
  aScale.PhysicalDpi := Integer(lPhysicalDpi);
  aScale.LogicalOrigin := lWindowRect.TopLeft;
  aScale.PhysicalOrigin := lWindowRect.TopLeft;
  Result := LogicalToPhysicalWindowPoint(lRoot, aScale.PhysicalOrigin);
end;

// Floor and ceiling of aNumerator / aDenominator for aDenominator > 0, also for negative numerators: points left of
// or above the window origin, such as hit points outside a partly off-screen window.
function FloorDiv(aNumerator: Int64; aDenominator: Integer): Integer;
begin
  if aNumerator >= 0 then
  begin
    Exit(Integer(aNumerator div aDenominator));
  end;
  Result := -Integer((-aNumerator + aDenominator - 1) div aDenominator);
end;

function CeilDiv(aNumerator: Int64; aDenominator: Integer): Integer;
begin
  Result := -FloorDiv(-aNumerator, aDenominator);
end;

function TMsaaScreenScale.ToLogical(const aPoint: TPoint): TPoint;
begin
  Result.X := LogicalOrigin.X + FloorDiv(Int64(aPoint.X - PhysicalOrigin.X) * LogicalDpi, PhysicalDpi);
  Result.Y := LogicalOrigin.Y + FloorDiv(Int64(aPoint.Y - PhysicalOrigin.Y) * LogicalDpi, PhysicalDpi);
end;

function TMsaaScreenScale.ToPhysicalRect(const aRect: TRect): TRect;
begin
  Result.Left := PhysicalOrigin.X + FloorDiv(Int64(aRect.Left - LogicalOrigin.X) * PhysicalDpi, LogicalDpi);
  Result.Top := PhysicalOrigin.Y + FloorDiv(Int64(aRect.Top - LogicalOrigin.Y) * PhysicalDpi, LogicalDpi);
  Result.Right := PhysicalOrigin.X + CeilDiv(Int64(aRect.Right - LogicalOrigin.X) * PhysicalDpi, LogicalDpi);
  Result.Bottom := PhysicalOrigin.Y + CeilDiv(Int64(aRect.Bottom - LogicalOrigin.Y) * PhysicalDpi, LogicalDpi);
end;

function DispatchVariant(const aAccessible: IAccessible): OleVariant;
var
  lDispatch: IDispatch;
begin
  lDispatch := aAccessible as IDispatch;
  Result := lDispatch;
end;

function RoleForControlType(aControlTypeId: Integer): Integer;
begin
  case aControlTypeId of
    UIA_ButtonControlTypeId:
      Result := ROLE_SYSTEM_PUSHBUTTON;
    UIA_CheckBoxControlTypeId:
      Result := ROLE_SYSTEM_CHECKBUTTON;
    UIA_ComboBoxControlTypeId:
      Result := ROLE_SYSTEM_COMBOBOX;
    UIA_CustomControlTypeId:
      Result := ROLE_SYSTEM_CLIENT;
    UIA_DataGridControlTypeId:
      Result := ROLE_SYSTEM_TABLE;
    UIA_DataItemControlTypeId, UIA_HeaderItemControlTypeId:
      Result := ROLE_SYSTEM_CELL;
    UIA_EditControlTypeId:
      Result := ROLE_SYSTEM_TEXT;
    UIA_ListControlTypeId:
      Result := ROLE_SYSTEM_LIST;
    UIA_ListItemControlTypeId:
      Result := ROLE_SYSTEM_LISTITEM;
    UIA_MenuControlTypeId:
      Result := ROLE_SYSTEM_MENUPOPUP;
    UIA_MenuItemControlTypeId:
      Result := ROLE_SYSTEM_MENUITEM;
    UIA_PaneControlTypeId:
      Result := ROLE_SYSTEM_PANE;
    UIA_RadioButtonControlTypeId:
      Result := ROLE_SYSTEM_RADIOBUTTON;
    UIA_StatusBarControlTypeId:
      Result := ROLE_SYSTEM_STATUSBAR;
    UIA_TabControlTypeId:
      Result := ROLE_SYSTEM_PAGETABLIST;
    UIA_TabItemControlTypeId:
      Result := ROLE_SYSTEM_PAGETAB;
    UIA_TextControlTypeId:
      Result := ROLE_SYSTEM_STATICTEXT;
    UIA_ToolBarControlTypeId:
      Result := ROLE_SYSTEM_TOOLBAR;
    UIA_ToolTipControlTypeId:
      Result := ROLE_SYSTEM_TOOLTIP;
    UIA_GroupControlTypeId:
      Result := ROLE_SYSTEM_GROUPING;
  else
    Result := ROLE_SYSTEM_CLIENT;
  end;
end;

const
  cTabDefaultAction = 'Switch';

resourcestring
  rsExecuteMenuItem = 'Execute';
  rsOpenSubmenu = 'Open';
  rsPressButton = 'Press';

function TryGetChildId(const aChild: OleVariant; out aId: Integer): Boolean;
var
  lData: PVarData;
  lValue: Double;
begin
  case TVarData(aChild).VType of
    varInteger:
      begin
        aId := TVarData(aChild).VInteger;
        Exit(True);
      end;
    varSmallint:
      begin
        aId := TVarData(aChild).VSmallint;
        Exit(True);
      end;
    varShortInt:
      begin
        aId := TVarData(aChild).VShortInt;
        Exit(True);
      end;
    varByte:
      begin
        aId := TVarData(aChild).VByte;
        Exit(True);
      end;
    varWord:
      begin
        aId := TVarData(aChild).VWord;
        Exit(True);
      end;
  end;

  Result := False;
  aId := CHILDID_SELF;
  if not VarIsNumeric(aChild) then
  begin
    Exit;
  end;

  lData := FindVarData(aChild);
  if lData.VType in [varSingle, varDouble] then
  begin
    // Classify the stored value before loading a NaN into floating-point arithmetic.
    if lData.VType = varSingle then
    begin
      if IsNan(lData.VSingle) or IsInfinite(lData.VSingle) then
      begin
        Exit;
      end;
      lValue := lData.VSingle;
    end else begin
      if IsNan(lData.VDouble) or IsInfinite(lData.VDouble) then
      begin
        Exit;
      end;
      lValue := lData.VDouble;
    end;
    if (lValue < Low(Integer)) or (lValue > High(Integer)) or (Frac(lValue) <> 0) then
    begin
      Exit;
    end;
    aId := Trunc(lValue);
    Exit(True);
  end;

  case lData.VType of
    varCurrency:
      if (lData.VCurrency < Low(Integer)) or (lData.VCurrency > High(Integer)) then
      begin
        Exit;
      end;
    varUInt32:
      if lData.VUInt32 > Cardinal(High(Integer)) then
      begin
        Exit;
      end;
    varInt64:
      if (lData.VInt64 < Low(Integer)) or (lData.VInt64 > High(Integer)) then
      begin
        Exit;
      end;
    varUInt64:
      if lData.VUInt64 > UInt64(High(Integer)) then
      begin
        Exit;
      end;
  end;
  try
    aId := Integer(aChild);
    Result := aChild = aId;
  except
    on EVariantError do
    begin
      // Automation clients can supply numeric values outside the child-ID range.
      aId := CHILDID_SELF;
    end;
  end;
end;

constructor TAccessibilityMsaaProvider.CreateForNode(const aProvider: IRawElementProviderSimple;
  aNode: TAccessibilityProviderNode);
var
  lDisconnect: IAccessibilityProviderMsaaDisconnectInternal;
begin
  inherited Create;
  AtomicIncrement(gLiveMsaaWrapperCount);
  fFlags := cMsaaFlagProviderNode;
  if (aNode = nil) or aNode.IsDisconnected then
  begin
    DetachFromDisconnectedProvider;
    Exit;
  end;
  fProvider := aProvider;
  fChildAccess := aNode;
  fDirectAccess := aNode;
  fGeometryAccess := aNode;
  if aNode is TAccessibilityProviderRoot then
  begin
    fRootAccess := TAccessibilityProviderRoot(aNode);
  end;
  lDisconnect := aNode;
  lDisconnect.RegisterMsaaWrapper(Self);
end;

constructor TAccessibilityMsaaProvider.Create(const aProvider: IRawElementProviderSimple);
var
  lDisconnect: IAccessibilityProviderMsaaDisconnectInternal;
  lNode: IAccessibilityProviderNode;
begin
  inherited Create;
  AtomicIncrement(gLiveMsaaWrapperCount);
  if Supports(aProvider, IAccessibilityProviderNode, lNode) and lNode.IsDisconnected then
  begin
    DetachFromDisconnectedProvider;
    Exit;
  end;
  fProvider := aProvider;
  Supports(fProvider, IAccessibilityProviderChildAccess, fChildAccess);
  Supports(fProvider, IAccessibilityProviderDirectAccess, fDirectAccess);
  Supports(fProvider, IAccessibilityProviderGeometryAccess, fGeometryAccess);
  Supports(fProvider, IAccessibilityProviderRootAccess, fRootAccess);
  if Supports(fProvider, IAccessibilityProviderMsaaDisconnectInternal, lDisconnect) then
  begin
    lDisconnect.RegisterMsaaWrapper(Self);
  end;
end;

procedure TAccessibilityMsaaProvider.AdjustDetachedShellCount(aDelta: Integer);
begin
  AtomicIncrement(gLiveDetachedMsaaShellCount, aDelta);
end;

procedure TAccessibilityHostedMsaaProvider.AdjustDetachedShellCount(aDelta: Integer);
begin
  AtomicIncrement(gLiveDetachedHostedMsaaShellCount, aDelta);
end;

destructor TAccessibilityMsaaProvider.Destroy;
var
  lDisconnect: IAccessibilityProviderMsaaDisconnectInternal;
begin
  if Supports(fProvider, IAccessibilityProviderMsaaDisconnectInternal, lDisconnect) then
  begin
    lDisconnect.UnregisterMsaaWrapper(Self);
  end;
  if fDetached then
  begin
    AdjustDetachedShellCount(-1);
  end;
  inherited Destroy;
  AtomicDecrement(gLiveMsaaWrapperCount);
end;

procedure TAccessibilityMsaaProvider.DetachFromDisconnectedProvider;
begin
  // Release provider references immediately so oleacc.dll!AccWrap's direct in-apartment hold
  // cannot pin the disconnected provider tree; only the small empty wrapper shell (~44 B Win32 /
  // ~88 B Win64) can remain until CoUninitialize while a UIA client is active (Windows limit).
  fChildAccess := nil;
  fDirectAccess := nil;
  fGeometryAccess := nil;
  fRootAccess := nil;
  fProvider := nil;
  if not fDetached then
  begin
    fDetached := True;
    AdjustDetachedShellCount(1);
  end;
end;

function TAccessibilityMsaaProvider.ActionBar: TCustomActionBar;
var
  lWindow: HWND;
begin
  Result := ResolveActionBar(lWindow);
end;

function TAccessibilityMsaaProvider.ResolveActionBar(out aWindow: HWND): TCustomActionBar;
var
  lControl: TWinControl;
  lWindow: HWND;
begin
  Result := nil;
  aWindow := 0;
  // The manager exposes the selected action-bar item as a window-root provider.
  if (fRootAccess = nil) or (fDirectAccess = nil) or
    (ProviderIntProperty(UIA_ControlTypePropertyId, 0) <> UIA_MenuItemControlTypeId) or
    not fDirectAccess.TryGetNativeWindowHandle(lWindow) then
  begin
    Exit;
  end;

  aWindow := lWindow;
  if GetWindowThreadProcessId(lWindow, nil) <> GetCurrentThreadId then
  begin
    Exit;
  end;
  lControl := FindControl(lWindow);
  if (lControl is TCustomActionBar) and not (csDestroying in lControl.ComponentState) then
  begin
    Result := TCustomActionBar(lControl);
  end;
end;

function TAccessibilityMsaaProvider.ActionBarItem(const aChild: OleVariant): TCustomActionControl;
var
  lBar: TCustomActionBar;
  lChildId: Integer;
begin
  Result := nil;
  if not TryGetChildId(aChild, lChildId) or (lChildId <= CHILDID_SELF) then
  begin
    Exit;
  end;

  // VCL reports ActionClient.Index + 1 in its OBJID_CLIENT focus event.
  lBar := ActionBar;
  if lBar <> nil then
  begin
    Result := lBar.ActionControls[Pred(lChildId)];
  end;
end;

function TAccessibilityMsaaProvider.ActionBarDefaultItem(const aChild: OleVariant): TCustomActionControl;
var
  lBar: TCustomActionBar;
  lClient: TActionClientItem;
begin
  if not SelfChild(aChild) then
  begin
    Exit(ActionBarItem(aChild));
  end;

  Result := nil;
  lBar := ActionBar;
  if lBar = nil then
  begin
    Exit;
  end;
  if lBar is TCustomActionMenuBar then
  begin
    lClient := TActionMenuBarAccess(lBar).Selected;
    if lClient <> nil then
    begin
      Result := lClient.Control;
    end;
  end;
end;

function MenuItemDefaultAction(aItem: TCustomActionControl): string;
var
  lClient: TActionClientItem;
begin
  Result := '';
  if (aItem = nil) or aItem.Separator then
  begin
    Exit;
  end;

  lClient := aItem.ActionClient;
  if not (aItem.ActionBar is TCustomActionMenuBar) or (lClient = nil) or not lClient.Visible or
    not TAccessibilityVclAdapters.ControlActionIsReachable(aItem) then
  begin
    Exit;
  end;

  if lClient.HasItems then
  begin
    Result := rsOpenSubmenu;
  end else if lClient.ActionLink <> nil then
  begin
    Result := rsExecuteMenuItem;
  end;
end;

function TAccessibilityMsaaProvider.ChildAccess: IAccessibilityProviderChildAccess;
begin
  Result := fChildAccess;
end;

function TAccessibilityMsaaProvider.Fragment: IRawElementProviderFragment;
begin
  Result := nil;
  Supports(fProvider, IRawElementProviderFragment, Result);
end;

function TAccessibilityMsaaProvider.DirectAccess: IAccessibilityProviderDirectAccess;
begin
  Result := fDirectAccess;
end;

function TAccessibilityMsaaProvider.GeometryAccess: IAccessibilityProviderGeometryAccess;
begin
  Result := fGeometryAccess;
end;

function TAccessibilityMsaaProvider.RootAccess: IAccessibilityProviderRootAccess;
begin
  Result := fRootAccess;
end;

function TAccessibilityMsaaProvider.ProviderBoolProperty(aPropertyId: PROPERTYID; aDefault: Boolean): Boolean;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lDirectValue: Integer;
  lValue: OleVariant;
  lPreviousFailures: NativeUInt;
begin
  Result := aDefault;
  lDirectAccess := DirectAccess;
  if (lDirectAccess <> nil) and lDirectAccess.TryGetIntegerProperty(aPropertyId, lDirectValue) then
  begin
    Exit(lDirectValue <> 0);
  end;

  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  if (fProvider <> nil) and
    TAccessibilityDiagnostics.ProviderCallSucceeded(fProvider.GetPropertyValue(aPropertyId, lValue),
      lPreviousFailures, 'MSAA GetPropertyValue', True) and
    not (VarIsEmpty(lValue) or VarIsNull(lValue)) then
  begin
    Result := Boolean(lValue);
  end;
end;

function TAccessibilityMsaaProvider.ProviderIntProperty(aPropertyId: PROPERTYID; aDefault: Integer): Integer;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lDirectValue: Integer;
  lValue: OleVariant;
  lPreviousFailures: NativeUInt;
begin
  Result := aDefault;
  lDirectAccess := DirectAccess;
  if (lDirectAccess <> nil) and lDirectAccess.TryGetIntegerProperty(aPropertyId, lDirectValue) then
  begin
    Exit(lDirectValue);
  end;

  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  if (fProvider <> nil) and
    TAccessibilityDiagnostics.ProviderCallSucceeded(fProvider.GetPropertyValue(aPropertyId, lValue),
      lPreviousFailures, 'MSAA GetPropertyValue', True) and
    not (VarIsEmpty(lValue) or VarIsNull(lValue)) then
  begin
    Result := Integer(lValue);
  end;
end;

function TAccessibilityMsaaProvider.ProviderStringProperty(aPropertyId: PROPERTYID): string;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lDirectValue: string;
  lValue: OleVariant;
  lPreviousFailures: NativeUInt;
begin
  Result := '';
  lDirectAccess := DirectAccess;
  if (lDirectAccess <> nil) and lDirectAccess.TryGetStringProperty(aPropertyId, lDirectValue) then
  begin
    Exit(lDirectValue);
  end;

  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  if (fProvider <> nil) and
    TAccessibilityDiagnostics.ProviderCallSucceeded(fProvider.GetPropertyValue(aPropertyId, lValue),
      lPreviousFailures, 'MSAA GetPropertyValue', True) and
    not (VarIsEmpty(lValue) or VarIsNull(lValue)) then
  begin
    Result := VarToStr(lValue);
  end;
end;

function TAccessibilityMsaaProvider.InvokeProvider(out aProvider: IInvokeProvider): Boolean;
var
  lControlInfo: IAccessibilityVclControlProviderInfo;
  lPattern: IUnknown;
  lPreviousFailures: NativeUInt;
begin
  aProvider := nil;
  Result := False;
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  if (fProvider = nil) or not
    TAccessibilityDiagnostics.ProviderCallSucceeded(fProvider.GetPatternProvider(UIA_InvokePatternId, lPattern),
      lPreviousFailures, 'MSAA GetPatternProvider', True) or
    (lPattern = nil) then
  begin
    Exit;
  end;

  if Supports(fProvider, IAccessibilityVclControlProviderInfo, lControlInfo) then
  begin
    if not TAccessibilityVclAdapters.ControlActionIsReachable(lControlInfo.Control) then
    begin
      Exit;
    end;
  end else if not ProviderBoolProperty(UIA_IsEnabledPropertyId, True) then
  begin
    Exit;
  end;

  Result := Supports(lPattern, IInvokeProvider, aProvider);
end;

function TAccessibilityMsaaProvider.SelectionItemProvider(out aProvider: ISelectionItemProvider): Boolean;
var
  lPattern: IUnknown;
  lPreviousFailures: NativeUInt;
begin
  aProvider := nil;
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  Result := (fProvider <> nil) and
    TAccessibilityDiagnostics.ProviderCallSucceeded(fProvider.GetPatternProvider(UIA_SelectionItemPatternId, lPattern),
      lPreviousFailures, 'MSAA GetPatternProvider', True) and
    Supports(lPattern, ISelectionItemProvider, aProvider);
end;

function TAccessibilityMsaaProvider.SelfChild(const aChild: OleVariant): Boolean;
var
  lChildId: Integer;
begin
  Result := TryGetChildId(aChild, lChildId) and (lChildId = CHILDID_SELF);
end;

function TAccessibilityMsaaProvider.ToggleProvider(out aProvider: IToggleProvider): Boolean;
var
  lPattern: IUnknown;
  lPreviousFailures: NativeUInt;
begin
  aProvider := nil;
  lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
  Result := (fProvider <> nil) and
    TAccessibilityDiagnostics.ProviderCallSucceeded(fProvider.GetPatternProvider(UIA_TogglePatternId, lPattern),
      lPreviousFailures, 'MSAA GetPatternProvider', True) and
    Supports(lPattern, IToggleProvider, aProvider);
end;

function TAccessibilityMsaaProvider.TryGetSelectionItemSelected(out aSelected: Boolean): Boolean;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lPropertyValue: Integer;
begin
  aSelected := False;
  lDirectAccess := DirectAccess;
  Result := (lDirectAccess <> nil) and lDirectAccess.TryGetIntegerProperty(UIA_SelectionItemIsSelectedPropertyId,
    lPropertyValue);
  if Result then
  begin
    aSelected := lPropertyValue <> 0;
  end;
end;

function TAccessibilityMsaaProvider.TryGetToggleState(out aToggleState: ToggleState): Boolean;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lPropertyValue: Integer;
begin
  aToggleState := ToggleState_Off;
  lDirectAccess := DirectAccess;
  Result := (lDirectAccess <> nil) and lDirectAccess.TryGetIntegerProperty(UIA_ToggleToggleStatePropertyId,
    lPropertyValue) and
    (lPropertyValue >= ToggleState_Off) and (lPropertyValue <= ToggleState_Indeterminate);
  if Result then
  begin
    aToggleState := lPropertyValue; //PALOFF WARN52 Variant-to-enum MSAA value
  end;
end;

function TAccessibilityMsaaProvider.Get_accParent(out ppdispParent: IDispatch): HResult;
var
  lFragment: IRawElementProviderFragment;
  lNode: IAccessibilityProviderNodeInternal;
  lParent: IRawElementProviderFragment;
  lParentProvider: IRawElementProviderSimple;
  lPreviousFailures: NativeUInt;
begin
  try
    ppdispParent := nil;
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if Supports(fProvider, IAccessibilityProviderNodeInternal, lNode) and
      (lNode.ProviderObject is TAccessibilityHostedFragmentRoot) then
    begin
      lParentProvider := TAccessibilityHostedFragmentRoot(lNode.ProviderObject).SemanticParent;
    end else begin
      lFragment := Fragment;
      lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
      if (lFragment = nil) or not
        TAccessibilityDiagnostics.ProviderCallSucceeded(lFragment.Navigate(NavigateDirection_Parent, lParent),
          lPreviousFailures, 'MSAA Navigate', True) or
        not Supports(lParent, IRawElementProviderSimple, lParentProvider) then
      begin
        Exit(S_FALSE);
      end;
    end;

    if lParentProvider = nil then
    begin
      Exit(S_FALSE);
    end;

    ppdispParent := TAccessibilityMsaaBridge.CreateAccessible(lParentProvider) as IDispatch;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA Get_accParent', ExceptObject);
    ppdispParent := nil;
    Result := E_UNEXPECTED;
  end;
end;

function MsaaProviderIsAvailable(const aProvider: IRawElementProviderSimple;
  aVerifiedAncestor: TControl = nil): Boolean;
var
  lControl: TControl;
  lInfo: IAccessibilityVclControlProviderInfo;
begin
  if not Supports(aProvider, IAccessibilityVclControlProviderInfo, lInfo) then
  begin
    Exit(aProvider <> nil);
  end;

  // Follow VCL's actual parent chain. HandleAllocated is a read and never creates a window.
  lControl := lInfo.Control;
  while lControl <> nil do
  begin
    if (aVerifiedAncestor <> nil) and (lControl = aVerifiedAncestor) then
    begin
      Exit(True);
    end;
    if (lControl is TWinControl) and not TWinControl(lControl).HandleAllocated and
      not (csRecreating in lControl.ControlState) then
    begin
      Exit(False);
    end;
    if lControl is TCustomForm then
    begin
      Exit(True);
    end;
    lControl := lControl.Parent;
  end;
  Result := False;
end;

function MsaaVerifiedControl(const aProvider: IRawElementProviderSimple): TControl;
var
  lInfo: IAccessibilityVclControlProviderInfo;
begin
  if Supports(aProvider, IAccessibilityVclControlProviderInfo, lInfo) then
  begin
    Result := lInfo.Control;
  end else begin
    Result := nil;
  end;
end;

function VirtualChildContainer(const aProvider: IRawElementProviderSimple): TAccessibilityProviderNode;
var
  lNode: IAccessibilityProviderNodeInternal;
  lObject: TObject;
begin
  Result := nil;
  if Supports(aProvider, IAccessibilityProviderNodeInternal, lNode) then
  begin
    lObject := lNode.ProviderObject;
    if (lObject is TAccessibilityProviderNode) and TAccessibilityProviderNode(lObject).MsaaChildrenAreVirtual then
    begin
      Result := lObject as TAccessibilityProviderNode;
    end;
  end;
end;

function MsaaChildCount(const aProvider: IRawElementProviderSimple;
  const aChildAccess: IAccessibilityProviderChildAccess; out aCount: Integer): HResult;
begin
  aCount := 0;
  if not MsaaProviderIsAvailable(aProvider) then
  begin
    Exit(S_FALSE);
  end;
  Result := aChildAccess.DirectChildCount(aCount);
  if Result = UIA_E_ELEMENTNOTAVAILABLE then
  begin
    Result := S_FALSE;
  end;
end;

function CountMsaaChildren(const aProvider: IRawElementProviderSimple;
  const aChildAccess: IAccessibilityProviderChildAccess; out aCount: Integer): HResult;
var
  i, lRawCount, lKept: Integer;
  lChild: IRawElementProviderSimple;
  lParentControl: TControl;
begin
  aCount := 0;
  Result := MsaaChildCount(aProvider, aChildAccess, lRawCount);
  if Result <> S_OK then
  begin
    Exit;
  end;

  lParentControl := MsaaVerifiedControl(aProvider);
  lKept := 0;
  for i := 0 to Pred(lRawCount) do
  begin
    Result := aChildAccess.DirectChildAt(i, lChild);
    if Result = S_FALSE then
    begin
      Continue;
    end;
    if Result <> S_OK then
    begin
      Exit;
    end;
    if MsaaProviderIsAvailable(lChild, lParentControl) then
    begin
      Inc(lKept);
    end;
  end;
  aCount := lKept;
  Result := S_OK;
end;

function FindMsaaChildAtOneBased(const aProvider: IRawElementProviderSimple;
  const aChildAccess: IAccessibilityProviderChildAccess; aOneBasedIndex: Integer;
  out aChild: IRawElementProviderSimple; out aTotalCount: Integer): HResult;
var
  i, lRawCount, lKept: Integer;
  lCandidate: IRawElementProviderSimple;
  lParentControl: TControl;
begin
  aChild := nil;
  aTotalCount := 0;
  Result := MsaaChildCount(aProvider, aChildAccess, lRawCount);
  if Result <> S_OK then
  begin
    Exit;
  end;

  lParentControl := MsaaVerifiedControl(aProvider);
  lKept := 0;
  for i := 0 to Pred(lRawCount) do
  begin
    Result := aChildAccess.DirectChildAt(i, lCandidate);
    if Result = S_FALSE then
    begin
      Continue;
    end;
    if Result <> S_OK then
    begin
      Exit;
    end;
    if MsaaProviderIsAvailable(lCandidate, lParentControl) then
    begin
      Inc(lKept);
      if lKept = aOneBasedIndex then
      begin
        aChild := lCandidate;
        aTotalCount := lKept;
        Exit(S_OK);
      end;
    end;
  end;
  aTotalCount := lKept;
  Result := S_OK;
end;

function TAccessibilityMsaaProvider.Get_accChildCount(out pcountChildren: Integer): HResult;
var
  lBar: TCustomActionBar;
  lChild: IRawElementProviderFragment;
  lChildAccess: IAccessibilityProviderChildAccess;
  lFragment: IRawElementProviderFragment;
  lNextChild: IRawElementProviderFragment;
  lPreviousFailures: NativeUInt;
begin
  try
    pcountChildren := 0;
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    lBar := ActionBar;
    if lBar <> nil then
    begin
      // Match the collection and bounds used by VCL's ActionControls getter.
      pcountChildren := TActionBarAccess(lBar).ItemCount;
      Exit(S_OK);
    end;

    lChildAccess := ChildAccess;
    if lChildAccess <> nil then
    begin
      if VirtualChildContainer(fProvider) <> nil then
      begin
        Exit(MsaaChildCount(fProvider, lChildAccess, pcountChildren));
      end;
      Exit(CountMsaaChildren(fProvider, lChildAccess, pcountChildren));
    end;

    lFragment := Fragment;
    if lFragment = nil then
    begin
      Exit(S_OK);
    end;

    lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
    if not TAccessibilityDiagnostics.ProviderCallSucceeded(lFragment.Navigate(NavigateDirection_FirstChild, lChild),
        lPreviousFailures, 'MSAA Navigate', True) then
    begin
      Exit(S_FALSE);
    end;

    while lChild <> nil do
    begin
      Inc(pcountChildren);
      lNextChild := nil;
      lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
      if not TAccessibilityDiagnostics.ProviderCallSucceeded(lChild.Navigate(NavigateDirection_NextSibling, lNextChild),
          lPreviousFailures, 'MSAA Navigate', True) then
      begin
        Break;
      end;
      lChild := lNextChild;
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA Get_accChildCount', ExceptObject);
    pcountChildren := 0;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.Get_accChild(varChild: OleVariant; out ppdispChild: IDispatch): HResult;
var
  i: Integer;
  lBar: TCustomActionBar;
  lChildId: Integer;
  lChild: IRawElementProviderFragment;
  lChildAccess: IAccessibilityProviderChildAccess;
  lDirectChild: IRawElementProviderSimple;
  lFragment: IRawElementProviderFragment;
  lNextChild: IRawElementProviderFragment;
  lPreviousFailures: NativeUInt;
  lStandardClient: IAccessible;
  lTotalCount: Integer;
begin
  ppdispChild := nil;
  try
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if not TryGetChildId(varChild, lChildId) or (lChildId = CHILDID_SELF) then
    begin
      Exit(E_INVALIDARG);
    end;
    if lChildId < CHILDID_SELF then
    begin
      // HWND-encoded child ids name native child windows, which the standard client proxy resolves.
      if not TryGetStandardClient(lStandardClient) then
      begin
        Exit(E_INVALIDARG);
      end;
      Exit(lStandardClient.Get_accChild(varChild, ppdispChild));
    end;

    lBar := ActionBar;
    if lBar <> nil then
    begin
      if lBar.ActionControls[Pred(lChildId)] = nil then
      begin
        Exit(E_INVALIDARG);
      end;
      // These simple children are addressed through this IAccessible and their IDs.
      Exit(S_FALSE);
    end;

    lChildAccess := ChildAccess;
    if lChildAccess <> nil then
    begin
      if VirtualChildContainer(fProvider) <> nil then
      begin
        if not MsaaProviderIsAvailable(fProvider) then
        begin
          Exit(S_FALSE);
        end;
        Result := lChildAccess.DirectChildAt(Pred(lChildId), lDirectChild);
        if Result = UIA_E_ELEMENTNOTAVAILABLE then
        begin
          Result := S_FALSE;
        end;
        if Result = S_OK then
        begin
          ppdispChild := TAccessibilityMsaaBridge.CreateAccessible(lDirectChild) as IDispatch;
        end;
        Exit;
      end;
      Result := FindMsaaChildAtOneBased(fProvider, lChildAccess, lChildId, lDirectChild, lTotalCount);
      if Result <> S_OK then
      begin
        Exit;
      end;
      if lDirectChild = nil then
      begin
        Exit(S_FALSE);
      end;

      ppdispChild := TAccessibilityMsaaBridge.CreateAccessible(lDirectChild);
      Exit(S_OK);
    end;

    lFragment := Fragment;
    lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
    if (lFragment = nil) or not
      TAccessibilityDiagnostics.ProviderCallSucceeded(lFragment.Navigate(NavigateDirection_FirstChild, lChild),
        lPreviousFailures, 'MSAA Navigate', True) then
    begin
      Exit(S_FALSE);
    end;

    for i := 2 to lChildId do
    begin
      if lChild = nil then
      begin
        Exit(S_FALSE);
      end;

      lNextChild := nil;
      lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
      if not TAccessibilityDiagnostics.ProviderCallSucceeded(lChild.Navigate(NavigateDirection_NextSibling, lNextChild),
          lPreviousFailures, 'MSAA Navigate', True) then
      begin
        Exit(S_FALSE);
      end;
      lChild := lNextChild;
    end;

    if lChild = nil then
    begin
      Exit(S_FALSE);
    end;

    ppdispChild := TAccessibilityMsaaBridge.CreateAccessible(lChild as IRawElementProviderSimple) as IDispatch;
    Result := S_OK;
  except
    // A failed child query must return an HRESULT and no dispatch pointer to MSAA.
    ReportBoundaryException('MSAA Get_accChild', ExceptObject);
    ppdispChild := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.Get_accName(varChild: OleVariant; out pszName: WideString): HResult;
var
  lItem: TCustomActionControl;
  lName: string;
  lOnDemand: IAccessibilityOnDemandName;
begin
  try
    pszName := '';
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if SelfChild(varChild) then
    begin
      if Supports(fProvider, IAccessibilityOnDemandName, lOnDemand) and lOnDemand.TryGetOnDemandName(lName) then
      begin
        pszName := lName;
      end else begin
        pszName := ProviderStringProperty(UIA_NamePropertyId);
      end;
    end else begin
      lItem := ActionBarItem(varChild);
      if lItem = nil then
      begin
        Exit(E_INVALIDARG);
      end;
      pszName := TAccessibilityText.Clean(lItem.Caption);
    end;
    if pszName = '' then
    begin
      Result := S_FALSE;
    end else begin
      Result := S_OK;
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA Get_accName', ExceptObject);
    pszName := '';
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.Get_accValue(varChild: OleVariant; out pszValue: WideString): HResult;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lPattern: IUnknown;
  lValue: string;
  lValueProvider: IValueProvider;
  lPreviousFailures: NativeUInt;
begin
  try
    pszValue := '';
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if not SelfChild(varChild) then
    begin
      if ActionBarItem(varChild) <> nil then
      begin
        Exit(S_FALSE);
      end;
      Exit(E_INVALIDARG);
    end;

    lDirectAccess := DirectAccess;
    if lDirectAccess <> nil then
    begin
      if lDirectAccess.TryGetValueText(lValue) then
      begin
        pszValue := lValue;
        Exit(S_OK);
      end;
      Exit(S_FALSE);
    end;

    lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
    if (fProvider = nil) or not
      TAccessibilityDiagnostics.ProviderCallSucceeded(fProvider.GetPatternProvider(UIA_ValuePatternId, lPattern),
        lPreviousFailures, 'MSAA GetPatternProvider', True) or
      not Supports(lPattern, IValueProvider, lValueProvider) then
    begin
      Exit(S_FALSE);
    end;

    lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
    Result := lValueProvider.Get_Value(pszValue);
    if Result = E_UNEXPECTED then
    begin
      pszValue := '';
      TAccessibilityDiagnostics.CheckProviderFailure(Result, lPreviousFailures, 'MSAA Get_Value');
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA Get_accValue', ExceptObject);
    pszValue := '';
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.Get_accDescription(varChild: OleVariant; out pszDescription: WideString): HResult;
begin
  Result := Get_accHelp(varChild, pszDescription);
end;

function TAccessibilityMsaaProvider.Get_accRole(varChild: OleVariant; out pvarRole: OleVariant): HResult;
var
  lItem: TCustomActionControl;
begin
  try
    pvarRole := Unassigned;
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if SelfChild(varChild) then
    begin
      pvarRole := RoleForControlType(ProviderIntProperty(UIA_ControlTypePropertyId, UIA_CustomControlTypeId));
    end else begin
      lItem := ActionBarItem(varChild);
      if lItem = nil then
      begin
        Exit(E_INVALIDARG);
      end;
      if lItem.Separator then
      begin
        pvarRole := ROLE_SYSTEM_SEPARATOR;
      end else begin
        pvarRole := ROLE_SYSTEM_MENUITEM;
      end;
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA Get_accRole', ExceptObject);
    pvarRole := Unassigned;
    Result := E_UNEXPECTED;
  end;
end;

function ActionBarItemState(aItem: TCustomActionControl; aFocused: Boolean): Integer;
begin
  Result := STATE_SYSTEM_NORMAL;
  if not aItem.Separator then
  begin
    Result := STATE_SYSTEM_FOCUSABLE;
  end;
  if aFocused then
  begin
    Result := Result or STATE_SYSTEM_FOCUSED;
  end;
  if not aItem.Enabled then
  begin
    Result := Result or STATE_SYSTEM_UNAVAILABLE;
  end;
  if not aItem.Visible then
  begin
    Result := Result or STATE_SYSTEM_INVISIBLE;
  end;
  if (aItem.ActionClient.Action is TCustomAction) and TCustomAction(aItem.ActionClient.Action).Checked then
  begin
    Result := Result or STATE_SYSTEM_CHECKED;
  end;
end;

function FocusedActionBarItem(aBar: TCustomActionBar; out aAllowNativeFocus: Boolean): TActionClientItem;
var
  lActiveWindow: HWND;
  lForegroundWindow: HWND;
  lMenu: TCustomActionMenuBar;
  lRootMenu: TCustomActionMenuBar;
begin
  Result := nil;
  aAllowNativeFocus := False;
  if aBar = nil then
  begin
    Exit;
  end;

  lActiveWindow := GetActiveWindow;
  lForegroundWindow := GetForegroundWindow;
  if (lActiveWindow = 0) or ((lForegroundWindow <> 0) and (lActiveWindow <> lForegroundWindow)) then
  begin
    Exit;
  end;
  aAllowNativeFocus := True;

  if not (aBar is TCustomActionMenuBar) then
  begin
    Exit;
  end;

  lMenu := aBar as TCustomActionMenuBar;
  if lMenu.InMenuLoop then
  begin
    lRootMenu := lMenu.RootMenu;
    aAllowNativeFocus := (lRootMenu <> nil) and not (csDestroying in lRootMenu.ComponentState) and
      lRootMenu.InMenuLoop and (lRootMenu.PopupStack <> nil) and (lRootMenu.PopupStack.Peek = lMenu);
    if aAllowNativeFocus then
    begin
      Result := TActionMenuBarAccess(lMenu).Selected; //PALOFF STWA6 access class preserves the runtime type
    end;
  end else if (aBar is TCustomActionMainMenuBar) and
    (GetAncestor(lMenu.Handle, GA_ROOT) = lActiveWindow) then
  begin
    // VCL selects the main-menu item and fires its focus event before the menu loop begins.
    // CloseMenu clears this selection when the loop exits.
    Result := TActionMenuBarAccess(lMenu).Selected; //PALOFF STWA6 access class preserves the runtime type
  end;
end;

function TAccessibilityMsaaProvider.TryGetLogicalFocus(out aChildId: Integer;
  out aAllowNativeFocus: Boolean): Boolean;
var
  lBar: TCustomActionBar;
  lFocusedItem: TActionClientItem;
  lWindow: HWND;
begin
  aChildId := CHILDID_SELF;
  lBar := ResolveActionBar(lWindow);
  if lWindow = 0 then
  begin
    aAllowNativeFocus := True;
    Exit(ProviderBoolProperty(UIA_HasKeyboardFocusPropertyId, False));
  end;

  // An action root can outlive its bar. Never reuse the last published focus flag.
  lFocusedItem := FocusedActionBarItem(lBar, aAllowNativeFocus);
  Result := lFocusedItem <> nil;
  if Result then
  begin
    aChildId := Succ(lFocusedItem.Index);
  end;
end;

function TAccessibilityMsaaProvider.Get_accState(varChild: OleVariant; out pvarState: OleVariant): HResult;
var
  lAllowNativeFocus: Boolean;
  lControlType: Integer;
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lDirectPassword: Integer;
  lFocusChildId: Integer;
  lFocusedItem: TActionClientItem;
  lHasToggleState: Boolean;
  lIsDirectSelected: Boolean;
  lIsPassword: Boolean;
  lIsSelected: BOOL;
  lItem: TCustomActionControl;
  lSelectionItemProvider: ISelectionItemProvider;
  lState: Integer;
  lToggleProvider: IToggleProvider;
  lToggleState: ToggleState;
  lPreviousFailures: NativeUInt;
  lWindow: HWND;
begin
  try
    pvarState := Unassigned;
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if not SelfChild(varChild) then
    begin
      lItem := ActionBarItem(varChild);
      if lItem = nil then
      begin
        Exit(E_INVALIDARG);
      end;
      lFocusedItem := FocusedActionBarItem(lItem.ActionBar, lAllowNativeFocus);
      pvarState := ActionBarItemState(lItem, (lFocusedItem <> nil) and (lFocusedItem = lItem.ActionClient));
      Exit(S_OK);
    end;

    lState := STATE_SYSTEM_NORMAL;
    lDirectAccess := DirectAccess;
    lControlType := ProviderIntProperty(UIA_ControlTypePropertyId, UIA_CustomControlTypeId);
    if lDirectAccess <> nil then
    begin
      lIsPassword := lDirectAccess.TryGetIntegerProperty(UIA_IsPasswordPropertyId, lDirectPassword) and
        (lDirectPassword <> 0);
    end else begin
      lIsPassword := (lControlType = UIA_EditControlTypeId) and ProviderBoolProperty(UIA_IsPasswordPropertyId, False);
    end;
    if lIsPassword then
    begin
      lState := lState or STATE_SYSTEM_PROTECTED;
    end;

    if not ProviderBoolProperty(UIA_IsEnabledPropertyId, True) then
    begin
      lState := lState or STATE_SYSTEM_UNAVAILABLE;
    end;

    if ProviderBoolProperty(UIA_IsKeyboardFocusablePropertyId, False) then
    begin
      lState := lState or STATE_SYSTEM_FOCUSABLE;
    end;

    if TryGetLogicalFocus(lFocusChildId, lAllowNativeFocus) or
      (lAllowNativeFocus and (lDirectAccess <> nil) and lDirectAccess.TryGetNativeWindowHandle(lWindow) and
      (lWindow <> 0) and (GetFocus = lWindow)) then
    begin
      lState := lState or STATE_SYSTEM_FOCUSED;
    end;

    if ProviderBoolProperty(UIA_IsOffscreenPropertyId, False) then
    begin
      lState := lState or STATE_SYSTEM_OFFSCREEN;
    end;

    if (lDirectAccess <> nil) and TryGetSelectionItemSelected(lIsDirectSelected) then
    begin
      lState := lState or STATE_SYSTEM_SELECTABLE;
      if lIsDirectSelected then
      begin
        lState := lState or STATE_SYSTEM_SELECTED;
        if lControlType = UIA_RadioButtonControlTypeId then
        begin
          lState := lState or STATE_SYSTEM_CHECKED;
        end;
      end;
    end else if (lDirectAccess = nil) and SelectionItemProvider(lSelectionItemProvider) then
    begin
      lState := lState or STATE_SYSTEM_SELECTABLE;
      lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
      if TAccessibilityDiagnostics.ProviderCallSucceeded(lSelectionItemProvider.Get_IsSelected(lIsSelected),
          lPreviousFailures, 'MSAA Get_IsSelected', True) and lIsSelected then
      begin
        lState := lState or STATE_SYSTEM_SELECTED;
        if lControlType = UIA_RadioButtonControlTypeId then
        begin
          lState := lState or STATE_SYSTEM_CHECKED;
        end;
      end;
    end;

    lHasToggleState := False;
    if lDirectAccess <> nil then
    begin
      lHasToggleState := TryGetToggleState(lToggleState);
    end else if ToggleProvider(lToggleProvider) then
    begin
      lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
      lHasToggleState := TAccessibilityDiagnostics.ProviderCallSucceeded(lToggleProvider.Get_ToggleState(lToggleState),
          lPreviousFailures, 'MSAA Get_ToggleState', True);
    end;

    if lHasToggleState then
    begin
      case lToggleState of
        ToggleState_On:
          lState := lState or STATE_SYSTEM_CHECKED;
        ToggleState_Indeterminate:
          lState := lState or STATE_SYSTEM_MIXED;
      end;
    end;

    pvarState := lState;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA Get_accState', ExceptObject);
    pvarState := Unassigned;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.Get_accHelp(varChild: OleVariant; out pszHelp: WideString): HResult;
begin
  try
    pszHelp := '';
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if not SelfChild(varChild) then
    begin
      if ActionBarItem(varChild) <> nil then
      begin
        Exit(S_FALSE);
      end;
      Exit(E_INVALIDARG);
    end;

    pszHelp := ProviderStringProperty(UIA_HelpTextPropertyId);
    if pszHelp = '' then
    begin
      Result := S_FALSE;
    end else begin
      Result := S_OK;
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA Get_accHelp', ExceptObject);
    pszHelp := '';
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.Get_accHelpTopic(out pszHelpFile: WideString; varChild: OleVariant;
  out pidTopic: Integer): HResult;
begin
  pszHelpFile := '';
  pidTopic := 0;
  if fProvider = nil then
  begin
    Exit(CO_E_OBJNOTCONNECTED);
  end;
  Result := DISP_E_MEMBERNOTFOUND;
end;

function TAccessibilityMsaaProvider.Get_accKeyboardShortcut(varChild: OleVariant;
  out pszKeyboardShortcut: WideString): HResult;
var
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lText: string;
  lValue: OleVariant;
begin
  pszKeyboardShortcut := '';
  try
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if not SelfChild(varChild) then
    begin
      Exit(DISP_E_MEMBERNOTFOUND);
    end;

    lDirectAccess := DirectAccess;
    if lDirectAccess <> nil then
    begin
      if lDirectAccess.TryGetStringProperty(UIA_AcceleratorKeyPropertyId, lText) and (lText <> '') then
      begin
        pszKeyboardShortcut := lText;
        Exit(S_OK);
      end;
      if lDirectAccess.TryGetStringProperty(UIA_AccessKeyPropertyId, lText) and (lText <> '') then
      begin
        pszKeyboardShortcut := lText;
        Exit(S_OK);
      end;
      Exit(S_FALSE);
    end;

    Result := fProvider.GetPropertyValue(UIA_AcceleratorKeyPropertyId, lValue);
    if Result <> S_OK then
    begin
      Exit;
    end;
    pszKeyboardShortcut := VarToStr(lValue);
    if pszKeyboardShortcut <> '' then
    begin
      Exit(S_OK);
    end;

    Result := fProvider.GetPropertyValue(UIA_AccessKeyPropertyId, lValue);
    if Result = S_OK then
    begin
      pszKeyboardShortcut := VarToStr(lValue);
      if pszKeyboardShortcut = '' then
      begin
        Result := S_FALSE;
      end;
    end;
  except
    ReportBoundaryException('MSAA Get_accKeyboardShortcut', ExceptObject);
    pszKeyboardShortcut := '';
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.Get_accFocus(out pvarChild: OleVariant): HResult;
var
  lAllowNativeFocus: Boolean;
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lFocus: IRawElementProviderFragment;
  lFocusChildId: Integer;
  lFocusedItems: IAccessibilityFocusedItemProvider;
  lFocusName: string;
  lFocusProvider: IRawElementProviderSimple;
  lFocusWindow: HWND;
  lNativeFocus: IAccessible;
  lPreviousFailures: NativeUInt;
  lRoot: IRawElementProviderFragmentRoot;
  lWindow: HWND;
begin
  try
    pvarChild := Unassigned;
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if (fProvider <> nil) and Supports(fProvider, IAccessibilityFocusedItemProvider, lFocusedItems) and
      lFocusedItems.TryGetFocusedItem(lFocusProvider, lFocusName) and (lFocusProvider <> nil) then
    begin
      pvarChild := DispatchVariant(TAccessibilityMsaaBridge.CreateAccessible(lFocusProvider));
      Exit(S_OK);
    end;

    lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
    if (fProvider <> nil) and Supports(fProvider, IRawElementProviderFragmentRoot, lRoot) and
      TAccessibilityDiagnostics.ProviderCallSucceeded(lRoot.GetFocus(lFocus),
        lPreviousFailures, 'MSAA GetFocus', True) and (lFocus <> nil) then
    begin
      pvarChild := DispatchVariant(TAccessibilityMsaaBridge.CreateAccessible(lFocus as IRawElementProviderSimple));
      Exit(S_OK);
    end;

    if TryGetLogicalFocus(lFocusChildId, lAllowNativeFocus) then
    begin
      pvarChild := lFocusChildId;
      Exit(S_OK);
    end;

    lDirectAccess := DirectAccess;
    if lAllowNativeFocus and (lDirectAccess <> nil) and lDirectAccess.TryGetNativeWindowHandle(lWindow) and
      (lWindow <> 0) then
    begin
      lFocusWindow := GetFocus;
      if lFocusWindow = lWindow then
      begin
        pvarChild := CHILDID_SELF;
        Exit(S_OK);
      end;

      if (lFocusWindow <> 0) and IsChild(lWindow, lFocusWindow) then
      begin
        // Match the standard MSAA client object's fallback for a focused descendant HWND.
        Result := AccessibleObjectFromWindow(lFocusWindow, OBJID_WINDOW, IID_IAccessible, lNativeFocus);
        if Result = S_OK then
        begin
          if lNativeFocus = nil then
          begin
            Exit(E_FAIL);
          end;
          pvarChild := DispatchVariant(lNativeFocus);
        end;
        Exit;
      end;
    end;
    Result := S_FALSE;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA Get_accFocus', ExceptObject);
    pvarChild := Unassigned;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.Get_accSelection(out pvarChildren: OleVariant): HResult;
begin
  pvarChildren := Unassigned;
  if fProvider = nil then
  begin
    Exit(CO_E_OBJNOTCONNECTED);
  end;
  Result := DISP_E_MEMBERNOTFOUND;
end;

function TAccessibilityMsaaProvider.Get_accDefaultAction(varChild: OleVariant;
  out pszDefaultAction: WideString): HResult;
var
  lControlType: Integer;
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lInvokeProvider: IInvokeProvider;
  lItem: TCustomActionControl;
  lSelectionItemProvider: ISelectionItemProvider;
begin
  try
    pszDefaultAction := '';
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    lItem := ActionBarDefaultItem(varChild);
    if lItem <> nil then
    begin
      pszDefaultAction := MenuItemDefaultAction(lItem);
      if pszDefaultAction <> '' then
      begin
        Exit(S_OK);
      end;
      Exit(DISP_E_MEMBERNOTFOUND);
    end;
    if not SelfChild(varChild) then
    begin
      Exit(E_INVALIDARG);
    end;

    lControlType := ProviderIntProperty(UIA_ControlTypePropertyId, UIA_CustomControlTypeId);
    if lControlType <> UIA_TabItemControlTypeId then
    begin
      if InvokeProvider(lInvokeProvider) then
      begin
        pszDefaultAction := rsPressButton;
        Exit(S_OK);
      end;

      Exit(DISP_E_MEMBERNOTFOUND);
    end;

    lDirectAccess := DirectAccess;
    if lDirectAccess <> nil then
    begin
      if lDirectAccess.SupportsPatternDirect(UIA_SelectionItemPatternId) then
      begin
        pszDefaultAction := cTabDefaultAction;
        Exit(S_OK);
      end;

      Exit(DISP_E_MEMBERNOTFOUND);
    end;

    if SelectionItemProvider(lSelectionItemProvider) then
    begin
      pszDefaultAction := cTabDefaultAction;
      Exit(S_OK);
    end;

    Result := DISP_E_MEMBERNOTFOUND;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA Get_accDefaultAction', ExceptObject);
    pszDefaultAction := '';
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.accSelect(flagsSelect: Integer; varChild: OleVariant): HResult;
var
  lSelectionItemProvider: ISelectionItemProvider;
begin
  try
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if not SelfChild(varChild) then
    begin
      if ActionBarItem(varChild) <> nil then
      begin
        Exit(DISP_E_MEMBERNOTFOUND);
      end;
      Exit(E_INVALIDARG);
    end;

    if not SelectionItemProvider(lSelectionItemProvider) then
    begin
      Exit(DISP_E_MEMBERNOTFOUND);
    end;

    if (flagsSelect and SELFLAG_REMOVESELECTION) <> 0 then
    begin
      Exit(lSelectionItemProvider.RemoveFromSelection);
    end;

    if (flagsSelect and (SELFLAG_TAKESELECTION or SELFLAG_ADDSELECTION or SELFLAG_TAKEFOCUS)) <> 0 then
    begin
      Exit(lSelectionItemProvider.Select);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA accSelect', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.accLocation(out pxLeft: Integer; out pyTop: Integer; out pcxWidth: Integer;
  out pcyHeight: Integer; varChild: OleVariant): HResult;
var
  lBounds: UiaRect;
  lFragment: IRawElementProviderFragment;
  lGeometryAccess: IAccessibilityProviderGeometryAccess;
  lItem: TCustomActionControl;
  lPreviousFailures: NativeUInt;
  lRect: TRect;
  lScale: TMsaaScreenScale;
  lWindow: HWND;
begin
  try
    pxLeft := 0;
    pyTop := 0;
    pcxWidth := 0;
    pcyHeight := 0;
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if not SelfChild(varChild) then
    begin
      lItem := ActionBarItem(varChild);
      if lItem = nil then
      begin
        Exit(E_INVALIDARG);
      end;
      if (lItem.Width <= 0) or (lItem.Height <= 0) then
      begin
        Exit(S_FALSE);
      end;

      lRect := TRect.Create(lItem.ClientToScreen(Point(0, 0)), lItem.Width, lItem.Height);
    end else begin
      lGeometryAccess := GeometryAccess;
      if (lGeometryAccess = nil) or not lGeometryAccess.TryGetBoundingRectangle(lBounds) then
      begin
        lFragment := Fragment;
        lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
        if (lFragment = nil) or not
          TAccessibilityDiagnostics.ProviderCallSucceeded(lFragment.Get_BoundingRectangle(lBounds),
            lPreviousFailures, 'MSAA Get_BoundingRectangle', True) then
        begin
          Exit(S_FALSE);
        end;
      end;

      if (lBounds.Width <= 0) or (lBounds.Height <= 0) then
      begin
        Exit(S_FALSE);
      end;
      lRect := TRect.Create(Point(Round(lBounds.Left), Round(lBounds.Top)), Round(lBounds.Width),
        Round(lBounds.Height));
    end;

    if TryGetScreenScaleWindow(lWindow) and TryGetScreenScale(lWindow, lScale) then
    begin
      lRect := lScale.ToPhysicalRect(lRect);
    end;
    pxLeft := lRect.Left;
    pyTop := lRect.Top;
    pcxWidth := lRect.Width;
    pcyHeight := lRect.Height;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA accLocation', ExceptObject);
    pxLeft := 0;
    pyTop := 0;
    pcxWidth := 0;
    pcyHeight := 0;
    Result := E_UNEXPECTED;
  end;
end;

// The window whose scale applies to this element: its own window, otherwise the window of its fragment root.
function TAccessibilityMsaaProvider.TryGetScreenScaleWindow(out aWindow: HWND): Boolean;
var
  lFragment: IRawElementProviderFragment;
  lInternal: IAccessibilityProviderNodeInternal;
  lRoot: IRawElementProviderFragmentRoot;
  lRootAccess: IAccessibilityProviderDirectAccess;
begin
  aWindow := 0;
  if (fDirectAccess <> nil) and fDirectAccess.TryGetNativeWindowHandle(aWindow) and (aWindow <> 0) then
  begin
    Exit(True);
  end;

  if ((fFlags and cMsaaFlagProviderNode) <> 0) and
    Supports(fProvider, IAccessibilityProviderNodeInternal, lInternal) and
    (lInternal.ProviderObject is TAccessibilityProviderNode) then
  begin
    Exit(TAccessibilityProviderNode(lInternal.ProviderObject).TryGetScreenScaleWindow(aWindow));
  end;

  lFragment := Fragment;
  lRoot := nil;
  if (lFragment = nil) or Failed(lFragment.Get_FragmentRoot(lRoot)) or (lRoot = nil) or
    not Supports(lRoot, IAccessibilityProviderDirectAccess, lRootAccess) or
    not lRootAccess.TryGetNativeWindowHandle(aWindow) then
  begin
    aWindow := 0;
    Exit(False);
  end;
  Result := aWindow <> 0;
end;

function TAccessibilityMsaaProvider.TryGetStandardClient(out aClient: IAccessible): Boolean;
var
  lClient: Pointer;
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lWindow: HWND;
begin
  aClient := nil;
  lDirectAccess := DirectAccess;
  if (lDirectAccess = nil) or not lDirectAccess.TryGetNativeWindowHandle(lWindow) or (lWindow = 0) or
    not IsWindow(lWindow) then
  begin
    Exit(False);
  end;

  // The proxy oleacc would have returned for OBJID_CLIENT; it does not send WM_GETOBJECT back to this window.
  lClient := nil;
  if Failed(CreateStdAccessibleObject(lWindow, Longint(OBJID_CLIENT), IAccessible, lClient)) or (lClient = nil) then
  begin
    Exit(False);
  end;
  Pointer(aClient) := lClient;
  Result := True;
end;

function TAccessibilityMsaaProvider.NavigateNativeChildWindow(aNavDir: Integer; const aStart: OleVariant;
  out aEndUpAt: OleVariant): HResult;
var
  lClient: IAccessible;
  lDispatch: IDispatch;
  lEnd: OleVariant;
begin
  aEndUpAt := Unassigned;
  if not TryGetStandardClient(lClient) then
  begin
    Exit(E_INVALIDARG);
  end;

  lEnd := Unassigned;
  Result := lClient.accNavigate(aNavDir, aStart, lEnd);
  if Result <> S_OK then
  begin
    Exit;
  end;
  if VarType(lEnd) <> varInteger then
  begin
    aEndUpAt := lEnd;
    Exit;
  end;

  // Hand out the sibling window object, so callers never resolve an HWND child id through this object.
  lDispatch := nil;
  Result := lClient.Get_accChild(lEnd, lDispatch);
  if (Result <> S_OK) or (lDispatch = nil) then
  begin
    Exit(S_FALSE);
  end;
  aEndUpAt := lDispatch;
end;

// x and y are logical screen coordinates of this thread.
function TAccessibilityMsaaProvider.HitTestNativeChildWindow(x: Integer; y: Integer): OleVariant;
var
  lChild: HWND;
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lDispatch: IDispatch;
  lPoint: TPoint;
  lWindow: HWND;
begin
  // Points without a framework element stay on this object unless a native child window lies there.
  Result := CHILDID_SELF;
  lDirectAccess := DirectAccess;
  if (lDirectAccess = nil) or not lDirectAccess.TryGetNativeWindowHandle(lWindow) or (lWindow = 0) or
    not IsWindow(lWindow) then
  begin
    Exit;
  end;

  // The same window oleacc's standard client proxy picks: the visible direct child under the point, disabled and
  // transparent children included. It is found in this thread's coordinate space, so no point reaches oleacc, whose
  // coordinate space for a DPI-unaware host is not established. The caller continues the descent on the returned
  // window object with its own physical point, which is oleacc's documented contract.
  lPoint := Point(x, y);
  if not ScreenToClient(lWindow, lPoint) then
  begin
    Exit;
  end;
  lChild := ChildWindowFromPointEx(lWindow, lPoint, CWP_SKIPINVISIBLE);
  if (lChild = 0) or (lChild = lWindow) then
  begin
    Exit;
  end;

  // The window object the proxy returns for a child window.
  lDispatch := nil;
  if Succeeded(AccessibleObjectFromWindow(lChild, OBJID_WINDOW, IDispatch, lDispatch)) and (lDispatch <> nil) then
  begin
    Result := lDispatch;
  end;
end;

function TAccessibilityMsaaProvider.accNavigate(navDir: Integer; varStart: OleVariant;
  out pvarEndUpAt: OleVariant): HResult;
var
  i: Integer;
  lCandidate: IRawElementProviderSimple;
  lChild: IRawElementProviderSimple;
  lChildAccess: IAccessibilityProviderChildAccess;
  lChildId: Integer;
  lContainerNode: TAccessibilityProviderNode;
  lCount: Integer;
  lContainer: IRawElementProviderSimple;
  lDestination: Integer;
  lInternal: IAccessibilityProviderNodeInternal;
  lObject: TObject;
  lParentControl: TControl;
  lSelfIndex: Integer;
  lTotalCount: Integer;
  lVirtualContainer: TAccessibilityProviderNode;
begin
  pvarEndUpAt := Unassigned;
  try
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    if TryGetChildId(varStart, lChildId) and (lChildId < CHILDID_SELF) then
    begin
      // oleacc's window object navigates its siblings, spatial directions included, through the parent client with
      // an HWND-encoded child id. Framework child ids are positive, so the standard client proxy owns these ids.
      Exit(NavigateNativeChildWindow(navDir, varStart, pvarEndUpAt));
    end;
    if not (navDir in [NAVDIR_FIRSTCHILD, NAVDIR_LASTCHILD, NAVDIR_NEXT, NAVDIR_PREVIOUS]) or (ActionBar <> nil) then
    begin
      Exit(DISP_E_MEMBERNOTFOUND);
    end;
    if not TryGetChildId(varStart, lChildId) then
    begin
      Exit(E_INVALIDARG);
    end;
    if not MsaaProviderIsAvailable(fProvider) then
    begin
      Exit(S_FALSE);
    end;

    lContainer := fProvider;
    if navDir in [NAVDIR_FIRSTCHILD, NAVDIR_LASTCHILD] then
    begin
      if lChildId <> CHILDID_SELF then
      begin
        Exit(E_INVALIDARG);
      end;
    end else if lChildId = CHILDID_SELF then
    begin
      if not Supports(fProvider, IAccessibilityProviderNodeInternal, lInternal) then
      begin
        Exit(DISP_E_MEMBERNOTFOUND);
      end;
      lObject := lInternal.ProviderObject;
      if not (lObject is TAccessibilityProviderNode) then
      begin
        Exit(DISP_E_MEMBERNOTFOUND);
      end;
      lContainer := TAccessibilityProviderNode(lObject).SemanticParentProvider;
      if lContainer = nil then
      begin
        Exit(S_FALSE);
      end;
    end;

    if not Supports(lContainer, IAccessibilityProviderChildAccess, lChildAccess) then
    begin
      Exit(DISP_E_MEMBERNOTFOUND);
    end;
    lVirtualContainer := VirtualChildContainer(lContainer);
    if lVirtualContainer <> nil then
    begin
      Result := MsaaChildCount(lContainer, lChildAccess, lCount);
      if Result <> S_OK then
      begin
        Exit;
      end;
      if navDir in [NAVDIR_NEXT, NAVDIR_PREVIOUS] then
      begin
        if lChildId = CHILDID_SELF then
        begin
          lChildId := Succ(lVirtualContainer.SemanticChildIndex(fProvider));
          if lChildId = 0 then
          begin
            Exit(S_FALSE);
          end;
        end else if lChildId > lCount then
        begin
          Exit(E_INVALIDARG);
        end;
      end;
      case navDir of
        NAVDIR_FIRSTCHILD: lDestination := 0;
        NAVDIR_LASTCHILD: lDestination := Pred(lCount);
        NAVDIR_NEXT: lDestination := lChildId;
      else
        lDestination := lChildId - 2;
      end;
      if (lDestination < 0) or (lDestination >= lCount) then
      begin
        Exit(S_FALSE);
      end;
      Result := lChildAccess.DirectChildAt(lDestination, lChild);
      if Result <> S_OK then
      begin
        Exit;
      end;
      pvarEndUpAt := DispatchVariant(TAccessibilityMsaaBridge.CreateAccessible(lChild));
      Exit(S_OK);
    end;

    // Non-virtual container: avoid O(N) array allocation; use O(1) SemanticChildIndex for sibling navigation.
    Result := MsaaChildCount(lContainer, lChildAccess, lCount);
    if Result <> S_OK then
    begin
      Exit;
    end;
    lParentControl := MsaaVerifiedControl(lContainer);
    lChild := nil;

    if navDir = NAVDIR_FIRSTCHILD then
    begin
      for i := 0 to Pred(lCount) do
      begin
        Result := lChildAccess.DirectChildAt(i, lCandidate);
        if Result = S_FALSE then
        begin
          Continue;
        end;
        if Result <> S_OK then
        begin
          Exit;
        end;
        if MsaaProviderIsAvailable(lCandidate, lParentControl) then
        begin
          lChild := lCandidate;
          Break;
        end;
      end;
    end else if navDir = NAVDIR_LASTCHILD then
    begin
      for i := Pred(lCount) downto 0 do
      begin
        Result := lChildAccess.DirectChildAt(i, lCandidate);
        if Result = S_FALSE then
        begin
          Continue;
        end;
        if Result <> S_OK then
        begin
          Exit;
        end;
        if MsaaProviderIsAvailable(lCandidate, lParentControl) then
        begin
          lChild := lCandidate;
          Break;
        end;
      end;
    end else if lChildId = CHILDID_SELF then
    begin
      lContainerNode := nil;
      if Supports(lContainer, IAccessibilityProviderNodeInternal, lInternal) and
        (lInternal.ProviderObject is TAccessibilityProviderNode) then
      begin
        lContainerNode := TAccessibilityProviderNode(lInternal.ProviderObject);
      end;
      if lContainerNode <> nil then
      begin
        lSelfIndex := lContainerNode.SemanticChildIndex(fProvider);
      end else begin
        lSelfIndex := -1;
        for i := 0 to Pred(lCount) do
        begin
          Result := lChildAccess.DirectChildAt(i, lCandidate);
          if Result = S_FALSE then
          begin
            Continue;
          end;
          if Result <> S_OK then
          begin
            Exit;
          end;
          if lCandidate = fProvider then
          begin
            lSelfIndex := i;
            Break;
          end;
        end;
      end;
      if lSelfIndex < 0 then
      begin
        Exit(S_FALSE);
      end;
      if navDir = NAVDIR_NEXT then
      begin
        for i := lSelfIndex + 1 to Pred(lCount) do
        begin
          Result := lChildAccess.DirectChildAt(i, lCandidate);
          if Result = S_FALSE then
          begin
            Continue;
          end;
          if Result <> S_OK then
          begin
            Exit;
          end;
          if MsaaProviderIsAvailable(lCandidate, lParentControl) then
          begin
            lChild := lCandidate;
            Break;
          end;
        end;
      end else begin
        for i := lSelfIndex - 1 downto 0 do
        begin
          Result := lChildAccess.DirectChildAt(i, lCandidate);
          if Result = S_FALSE then
          begin
            Continue;
          end;
          if Result <> S_OK then
          begin
            Exit;
          end;
          if MsaaProviderIsAvailable(lCandidate, lParentControl) then
          begin
            lChild := lCandidate;
            Break;
          end;
        end;
      end;
    end else begin
      // Explicit positive lChildId: validate lChildId <= available count and resolve lChildId +/- 1.
      if navDir = NAVDIR_NEXT then
      begin
        Result := FindMsaaChildAtOneBased(lContainer, lChildAccess, lChildId + 1, lChild, lTotalCount);
        if Result <> S_OK then
        begin
          Exit;
        end;
        if (lChild = nil) and (lChildId > lTotalCount) then
        begin
          Exit(E_INVALIDARG);
        end;
      end else begin
        if lChildId = 1 then
        begin
          Result := CountMsaaChildren(lContainer, lChildAccess, lTotalCount);
          if Result <> S_OK then
          begin
            Exit;
          end;
          if lTotalCount < 1 then
          begin
            Exit(E_INVALIDARG);
          end;
          Exit(S_FALSE);
        end;
        // Need to verify lChildId exists AND fetch (lChildId - 1) in a single pass.
        lTotalCount := 0;
        for i := 0 to Pred(lCount) do
        begin
          Result := lChildAccess.DirectChildAt(i, lCandidate);
          if Result = S_FALSE then
          begin
            Continue;
          end;
          if Result <> S_OK then
          begin
            Exit;
          end;
          if MsaaProviderIsAvailable(lCandidate, lParentControl) then
          begin
            Inc(lTotalCount);
            if lTotalCount = lChildId - 1 then
            begin
              lChild := lCandidate;
            end else if lTotalCount = lChildId then
            begin
              Break;
            end;
          end;
        end;
        if lTotalCount < lChildId then
        begin
          Exit(E_INVALIDARG);
        end;
      end;
    end;

    if lChild = nil then
    begin
      Exit(S_FALSE);
    end;
    pvarEndUpAt := DispatchVariant(TAccessibilityMsaaBridge.CreateAccessible(lChild));
    Result := S_OK;
  except
    TAccessibilityDiagnostics.LogBoundaryException('MSAA accNavigate', ExceptObject);
    pvarEndUpAt := Unassigned;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.accHitTest(xLeft: Integer; yTop: Integer; out pvarChild: OleVariant): HResult;
var
  lHit: IRawElementProviderFragment;
  lHitProvider: IRawElementProviderSimple;
  lHitResult: HResult;
  lRoot: IRawElementProviderFragmentRoot;
  lRootAccess: IAccessibilityProviderRootAccess;
  lPoint: TPoint;
  lPreviousFailures: NativeUInt;
  lScale: TMsaaScreenScale;
  lWindow: HWND;
begin
  try
    pvarChild := Unassigned;
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    // MSAA passes physical screen coordinates; the hit tests below work in this thread's logical coordinates.
    lPoint := Point(xLeft, yTop);
    if TryGetScreenScaleWindow(lWindow) and TryGetScreenScale(lWindow, lScale) then
    begin
      lPoint := lScale.ToLogical(lPoint);
    end;
    lRootAccess := RootAccess;
    if lRootAccess <> nil then
    begin
      lHitProvider := nil;
      lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
      lHitResult := lRootAccess.DirectElementProviderFromPoint(lPoint.X, lPoint.Y, lHitProvider);
      if lHitResult = E_UNEXPECTED then
      begin
        TAccessibilityDiagnostics.CheckProviderFailure(lHitResult, lPreviousFailures, 'MSAA DirectElementProviderFromPoint');
        Exit(lHitResult);
      end;
      if lHitResult = S_OK then
      begin
        if lHitProvider <> nil then
        begin
          pvarChild := DispatchVariant(TAccessibilityMsaaBridge.CreateAccessible(lHitProvider));
          Exit(S_OK);
        end;

        // Native controls without a framework provider, such as tree and list views, keep their own objects.
        pvarChild := HitTestNativeChildWindow(lPoint.X, lPoint.Y);
        Exit(S_OK);
      end;
    end;

    lPreviousFailures := TAccessibilityDiagnostics.BoundaryFailureCount;
    if (fProvider <> nil) and Supports(fProvider, IRawElementProviderFragmentRoot, lRoot) and
      TAccessibilityDiagnostics.ProviderCallSucceeded(lRoot.ElementProviderFromPoint(lPoint.X, lPoint.Y, lHit),
        lPreviousFailures, 'MSAA ElementProviderFromPoint', True) and (lHit <> nil) then
    begin
      pvarChild := DispatchVariant(TAccessibilityMsaaBridge.CreateAccessible(lHit as IRawElementProviderSimple));
      Exit(S_OK);
    end;

    pvarChild := HitTestNativeChildWindow(lPoint.X, lPoint.Y);
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA accHitTest', ExceptObject);
    pvarChild := Unassigned;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.accDoDefaultAction(varChild: OleVariant): HResult;
var
  lInvokeProvider: IInvokeProvider;
  lItem: TCustomActionControl;
  lSelectionItemProvider: ISelectionItemProvider;
  lToggleProvider: IToggleProvider;
begin
  try
    if fProvider = nil then
    begin
      Exit(CO_E_OBJNOTCONNECTED);
    end;
    lItem := ActionBarDefaultItem(varChild);
    if lItem <> nil then
    begin
      if MenuItemDefaultAction(lItem) <> '' then
      begin
        // Keyed is the same VCL dispatch used for Enter and for opening submenus.
        lItem.Keyed;
        Exit(S_OK);
      end;
      Exit(DISP_E_MEMBERNOTFOUND);
    end;
    if not SelfChild(varChild) then
    begin
      Exit(E_INVALIDARG);
    end;

    if ProviderIntProperty(UIA_ControlTypePropertyId, UIA_CustomControlTypeId) = UIA_TabItemControlTypeId then
    begin
      if SelectionItemProvider(lSelectionItemProvider) then
      begin
        Exit(lSelectionItemProvider.Select);
      end;
    end else if InvokeProvider(lInvokeProvider) then
    begin
      // UI Automation's MSAA proxy dispatches Invoke through this default action.
      if ToggleProvider(lToggleProvider) then
      begin
        Exit(lToggleProvider.Toggle);
      end;

      Exit(lInvokeProvider.Invoke);
    end;

    Result := DISP_E_MEMBERNOTFOUND;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('MSAA accDoDefaultAction', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMsaaProvider.Set_accName(varChild: OleVariant; const pszName: WideString): HResult;
begin
  if fProvider = nil then
  begin
    Exit(CO_E_OBJNOTCONNECTED);
  end;
  Result := DISP_E_MEMBERNOTFOUND;
end;

function TAccessibilityMsaaProvider.Set_accValue(varChild: OleVariant; const pszValue: WideString): HResult;
begin
  if fProvider = nil then
  begin
    Exit(CO_E_OBJNOTCONNECTED);
  end;
  Result := DISP_E_MEMBERNOTFOUND;
end;

function TAccessibilityMsaaProvider.GetIDsOfNames(const IID: TGUID; Names: Pointer; NameCount: Integer;
  LocaleID: Integer; DispIDs: Pointer): HRESULT;
begin
  if (DispIDs <> nil) and (NameCount > 0) then
  begin
    FillChar(DispIDs^, NameCount * SizeOf(TDispID), 0);
  end;
  if fProvider = nil then
  begin
    Exit(CO_E_OBJNOTCONNECTED);
  end;
  Result := E_NOTIMPL;
end;

function TAccessibilityMsaaProvider.GetTypeInfo(Index: Integer; LocaleID: Integer; out TypeInfo): HRESULT;
begin
  Pointer(TypeInfo) := nil;
  if fProvider = nil then
  begin
    Exit(CO_E_OBJNOTCONNECTED);
  end;
  Result := E_NOTIMPL;
end;

function TAccessibilityMsaaProvider.GetTypeInfoCount(out Count: Integer): HRESULT;
begin
  Count := 0;
  if fProvider = nil then
  begin
    Exit(CO_E_OBJNOTCONNECTED);
  end;
  Result := S_OK;
end;

function TAccessibilityMsaaProvider.Invoke(DispID: Integer; const IID: TGUID; LocaleID: Integer; Flags: Word;
  var Params; VarResult: Pointer; ExcepInfo: Pointer; ArgErr: Pointer): HRESULT;
begin
  if VarResult <> nil then
  begin
    VariantInit(POleVariant(VarResult)^);
  end;
  if ArgErr <> nil then
  begin
    PUInt(ArgErr)^ := 0;
  end;
  if fProvider = nil then
  begin
    Exit(CO_E_OBJNOTCONNECTED);
  end;
  Result := DISP_E_MEMBERNOTFOUND;
end;

class function TAccessibilityMsaaBridge.CreateAccessible(
  const aProvider: IRawElementProviderSimple): IAccessible;
var
  lNode: IAccessibilityProviderNodeInternal;
  lObj: TObject;
begin
  if Supports(aProvider, IAccessibilityProviderNodeInternal, lNode) then
  begin
    lObj := lNode.ProviderObject;
    if lObj is TAccessibilityHostedFragmentRoot then
    begin
      Exit(TAccessibilityHostedMsaaProvider.CreateForNode(aProvider,
        TAccessibilityProviderNode(lObj))); //PALOFF STWA6 guarded by is TAccessibilityHostedFragmentRoot
    end;
    if lObj is TAccessibilityProviderNode then
    begin
      Exit(TAccessibilityMsaaProvider.CreateForNode(aProvider,
        TAccessibilityProviderNode(lObj))); //PALOFF STWA6 guarded by is TAccessibilityProviderNode
    end;
  end;
  Result := TAccessibilityMsaaProvider.Create(aProvider);
end;

class function TAccessibilityMsaaBridge.CreateNativeNameAnnotator: IAccessibilityNativeNameAnnotator;
begin
  Result := TAccessibilityNativeNameAnnotator.Create; //PALOFF WARN53 intentional object-to-interface bridge
end;

class function TAccessibilityMsaaBridge.CreateNativeCheckListStateAnnotator: IAccessibilityNativeCheckListStateAnnotator;
begin
  Result := TAccessibilityNativeCheckListStateAnnotator.Create; //PALOFF WARN53 intentional object-to-interface bridge
end;

class function TAccessibilityMsaaBridge.TryHandleGetObject(aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple; var aAccessible: IAccessible; out aResult: LRESULT): Boolean;
begin
  aResult := 0;
  Result := False;
  if not GetObjectIdMatches(aLParam, OBJID_CLIENT) or (aProvider = nil) then
  begin
    Exit;
  end;

  try
    if aAccessible = nil then
    begin
      aAccessible := CreateAccessible(aProvider);
    end;
    aResult := LresultFromObject(IID_IAccessible, aWParam, aAccessible);
    Result := aResult <> 0;
  except
    // Let the previous WindowProc answer if the framework cannot marshal its MSAA provider.
    LogProviderBoundaryException(aProvider, 'MSAA WM_GETOBJECT', ExceptObject);
    aResult := 0;
  end;
end;

class function TAccessibilityMsaaBridge.TryHandleGetObject(aWParam: WPARAM; aLParam: LPARAM;
  const aProvider: IRawElementProviderSimple; out aResult: LRESULT): Boolean;
var
  lAccessible: IAccessible;
begin
  lAccessible := nil;
  Result := TryHandleGetObject(aWParam, aLParam, aProvider, lAccessible, aResult);
end;

end.
