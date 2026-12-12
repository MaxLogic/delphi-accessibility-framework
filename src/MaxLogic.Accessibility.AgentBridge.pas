unit MaxLogic.Accessibility.AgentBridge;

interface

uses
  System.JSON,
{$IFDEF DEBUG}
  System.SyncObjs,
{$ENDIF}
  MaxLogic.Accessibility.UIAutomationCore;

type
  TAgentBridgeCommandHandler = reference to function(const aArgs: TJSONObject): TJSONValue;

  TAgentBridgeGridSnapshot = record
    Columns: TArray<string>;
    CurrentRow: Integer;
    HasMaskedCells: Boolean;
    Rows: TArray<TArray<string>>;
    TabText: string;
  end;

  TAgentBridgeGridReader = function(aControl: TObject; aIncludeMaskedText: Boolean;
    out aSnapshot: TAgentBridgeGridSnapshot): Boolean;

  TAccessibilityAgentBridge = record
  public
    class function Execute(const aRequestJson: string): string; static;
    class function MutationEnabled: Boolean; static;
    class procedure RegisterCommand(const aName: string; const aDescription: string;
      const aHandler: TAgentBridgeCommandHandler); static;
    class procedure RegisterGridReader(aReader: TAgentBridgeGridReader); static;
    class procedure SetMutationEnabled(aValue: Boolean); static;
    class function UnregisterCommand(const aName: string): Boolean; static;
    class function UnregisterGridReader(aReader: TAgentBridgeGridReader): Boolean; static;
  end;

{$IFDEF DEBUG}
  TAgentBridgeCompletionEventClass = class of TEvent;
  TAgentBridgeAdmissionWaitHook = reference to procedure;
  TAgentBridgeAdmissionElapsed = reference to function: Int64;
{$ENDIF}

  TAccessibilityAgentBridgeInternals = record
  public
    class function ExecuteTransportRequest(const aRequestJson: string): string; overload; static;
    class function TransportErrorResponse(const aErrorCode, aMessage: string): string; static;
    class function ExecuteTransportRequest(const aRequestJson: string; aStopHandle: THandle): string; overload; static;
    class function ExecuteTransportRequest(const aRequestJson: string; aStopHandle, aPipe: THandle): string;
      overload; static;
    class function SerializeProviderNode(const aProvider: IRawElementProviderSimple; aFullDetail: Boolean;
      aMaxDepth: Integer; aMaxChildren: Integer): string; static;
    class procedure ResetProcessState; static;
{$IFDEF DEBUG}
    class procedure SetCaptureCompletionEventClass(aEventClass: TAgentBridgeCompletionEventClass); static;
    class procedure SetCaptureAdmissionWaitHook(const aHook: TAgentBridgeAdmissionWaitHook); static;
    class procedure SetCaptureAdmissionElapsed(const aElapsed: TAgentBridgeAdmissionElapsed); static;
{$ENDIF}
  end;

implementation

uses
  System.Classes, System.Diagnostics, System.Generics.Collections, System.Generics.Defaults,
  {$IFNDEF DEBUG}System.SyncObjs,{$ENDIF} System.SysUtils, System.Types, System.TypInfo, System.Variants,
  Winapi.Messages, Winapi.Windows,
  Vcl.ActnList, Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.Controls, Vcl.ExtCtrls, Vcl.Forms, Vcl.Graphics,
  Vcl.Grids, Vcl.Menus, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Framework, MaxLogic.Accessibility.Manager,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclAdapters;

type
  TAccessibilityAgentBridgeMapDetail = (abmdFull, abmdGeometry);

const
  cAgentBridgeProtocolVersion = 2;
  cAgentBridgeMaxOperations = 32;
  cAgentBridgeMaximumAdmissionWaitMs = 5000;
  cAgentBridgePipeLivenessCheckMs = 25;
  cAgentBridgeOperationErrorMessageLength = 512;
  cFormMapDefaultMaxChildren = 500;
  cFormMapDefaultMaxControls = 2000;
  cFormMapDefaultMaxDepth = 16;
  cFormMapMaximumMaxChildren = 2000;
  cFormMapMaximumMaxControls = 10000;
  cFormMapMaximumMaxDepth = 64;
  cLayoutCheckMinPpi = 96;
  cLayoutCheckMaxPpi = 480;

type
  TAgentBridgeCheckBoxAccess = class(TCustomCheckBox);
  TAgentBridgeCheckListBoxAccess = class(TCustomCheckListBox);
  TAgentBridgeControlAccess = class(TControl);
  TAgentBridgeFormAccess = class(TCustomForm);
  TAgentBridgeLabelAccess = class(TCustomLabel);
  TAgentBridgeStaticTextAccess = class(TCustomStaticText);
  TAgentBridgeWinControlAccess = class(TWinControl);

  TAgentBridgeRegisteredCommand = record
    Description: string;
    Handler: TAgentBridgeCommandHandler;
  end;

  TLayoutCheckControlSnapshot = record
    Bounds: TRect;
    ButtonHeight: Integer;
    ButtonWidth: Integer;
    Control: TControl;
    FontHeight: Integer;
    HasOwnFont: Boolean;
    HasPadding: Boolean;
    IsToolBar: Boolean;
    Margins: TRect;
    Padding: TRect;
    Path: string;
  end;

  TLayoutCheckFormSnapshot = record
    Bounds: TRect;
    ConstraintsMaxHeight: Integer;
    ConstraintsMaxWidth: Integer;
    ConstraintsMinHeight: Integer;
    ConstraintsMinWidth: Integer;
    FontHeight: Integer;
    Margins: TRect;
    Padding: TRect;
    ScaleFactor: Single;
  end;

  TAgentBridgeOperationStatus = (abosQueued, abosRunning, abosSucceeded, abosFailed);

  TAgentBridgeOperation = class(TComponent)
  private
    fErrorCode: string;
    fErrorMessage: string;
    fId: string;
    fRefCount: Integer;
    fSequence: UInt64;
    fStatus: TAgentBridgeOperationStatus;
    fTarget: TComponent;
    procedure DetachTarget;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    constructor Create(const aId: string; aSequence: UInt64; aTarget: TComponent); reintroduce;
    destructor Destroy; override;
    procedure MarkFailed(const aErrorCode: string; const aErrorMessage: string);
    procedure MarkRunning;
    procedure MarkSucceeded;
    procedure Release;
    procedure Retain;
    property ErrorCode: string read fErrorCode;
    property ErrorMessage: string read fErrorMessage;
    property Id: string read fId;
    property Sequence: UInt64 read fSequence;
    property Status: TAgentBridgeOperationStatus read fStatus;
    property Target: TComponent read fTarget;
  end;

  TBridgeClassFlag = (bcfWinControl, bcfCustomForm, bcfCustomPanel, bcfCustomEdit, bcfStringGrid, bcfTabSheet);
  TBridgeClassFlags = set of TBridgeClassFlag;
  TBridgeCaptionKind = (bckDirect, bckEmpty, bckRtti);
  TBridgeTextKind = (btkEdit, btkEmpty, btkRtti);
  TBridgeStateKind = (bskNone, bskCheckBox, bskRadioButton, bskListBox, bskComboBox, bskPageControl);

  PBridgeClassMeta = ^TBridgeClassMeta;
  TBridgeClassMeta = record
    ControlClass: TClass;
    ClassNameText: string;
    ControlTypeId: Integer;
    ControlTypeName: string;
    Flags: TBridgeClassFlags;
    CaptionKind: TBridgeCaptionKind;
    CaptionProp: PPropInfo;
    TextKind: TBridgeTextKind;
    TextProp: PPropInfo;
    StateKind: TBridgeStateKind;
    AgentGuideProp: PPropInfo;
    HasAgentGuideProp: Boolean;
    HasCaptionProp: Boolean;
    HasTextProp: Boolean;
  end;

  TAgentBridgeControlCapture = record
    Ref: string;
    ParentRef: string;
    Depth: Integer;
    Name: string;
    ClassName: string;
    ControlTypeId: Integer;
    ControlTypeName: string;
    Visible: Boolean;
    Enabled: Boolean;
    Focused: Boolean;
    TabStop: Boolean;
    TabOrder: Integer;
    Handle: UInt64;
    ScreenRect: TRect;
    HasFullState: Boolean;
    StateOmitted: Boolean;
    HasIsPassword: Boolean;
    IsPassword: Boolean;
    Caption: string;
    Value: string;
    Hint: string;
    AccessibleName: string;
    HelpText: string;
    StateKind: TBridgeStateKind;
    StateChecked: Boolean;
    StateToggleName: string;
    StateSelected: Boolean;
    StateItemCount: Integer;
    StateItemIndex: Integer;
    StateSelectedText: string;
    StateActivePageIndex: Integer;
    StateActivePageName: string;
    StateActivePageCaption: string;
    HasGridSnapshot: Boolean;
    GridSnapshot: TAgentBridgeGridSnapshot;
    HasGuide: Boolean;
    Guide: string;
  end;

  PAgentBridgeControlCapture = ^TAgentBridgeControlCapture;

  TAgentBridgeProviderNodeCapture = record
    Depth: Integer;
    ScreenRect: TRect;
    ControlTypeId: Integer;
    ControlTypeName: string;
    Handle: UInt64;
    HasFullDetail: Boolean;
    Name: string;
    AutomationId: string;
    ClassName: string;
    FrameworkId: string;
    HelpText: string;
    HasIsPassword: Boolean;
    IsPassword: Boolean;
    Value: string;
    HasVclInfo: Boolean;
    VclName: string;
    VclClassName: string;
    ChildCount: Integer;
    ChildrenTruncated: Boolean;
    DepthTruncated: Boolean;
    ChildIndices: TArray<Integer>;
  end;

  TAgentBridgePreparedResponse = class
  public
    function EstimatedCapacity: Integer; virtual;
    procedure WriteBody(aBuilder: TStringBuilder); virtual; abstract;
  end;

  TAgentBridgeFormMapPayload = class(TAgentBridgePreparedResponse)
  public
    ChildrenTruncated: Boolean;
    ControlCount: Integer;
    Controls: TArray<TAgentBridgeControlCapture>;
    ControlsTruncated: Boolean;
    DepthTruncated: Boolean;
    Detail: TAccessibilityAgentBridgeMapDetail;
    IncludeAccessibility: Boolean;
    MaxChildren: Integer;
    MaxControls: Integer;
    MaxDepth: Integer;
    Root: TAgentBridgeControlCapture;
    SnapshotId: UInt64;
    VisibleOnly: Boolean;
    function EstimatedCapacity: Integer; override;
    procedure WriteBody(aBuilder: TStringBuilder); override;
  end;

  TAgentBridgeControlInfoPayload = class(TAgentBridgePreparedResponse)
  public
    Control: TAgentBridgeControlCapture;
    Detail: TAccessibilityAgentBridgeMapDetail;
    IncludeAccessibility: Boolean;
    SnapshotId: UInt64;
    function EstimatedCapacity: Integer; override;
    procedure WriteBody(aBuilder: TStringBuilder); override;
  end;

  TAgentBridgeProviderMapPayload = class(TAgentBridgePreparedResponse)
  public
    Detail: TAccessibilityAgentBridgeMapDetail;
    MaxChildren: Integer;
    MaxDepth: Integer;
    NodeCount: Integer;
    Nodes: TArray<TAgentBridgeProviderNodeCapture>;
    ProviderTreeSource: string;
    function EstimatedCapacity: Integer; override;
    procedure WriteBody(aBuilder: TStringBuilder); override;
  end;

  TAgentBridgeRttiPropertyCache = class
  private
    fPropsByClass: TObjectDictionary<NativeUInt, TDictionary<string, PPropInfo>>;
  public
    constructor Create;
    destructor Destroy; override;
    function Lookup(aObject: TObject; const aPropertyName: string): PPropInfo;
  end;

  TAgentBridgeFormMapContext = record
    ChildrenTruncated: Boolean;
    ControlCount: Integer;
    Controls: TArray<TAgentBridgeControlCapture>;
    ControlsCapacity: Integer;
    ControlsTruncated: Boolean;
    DepthTruncated: Boolean;
    Detail: TAccessibilityAgentBridgeMapDetail;
    FocusedHandle: HWND;
    GridReaders: TArray<TAgentBridgeGridReader>;
    IncludeAccessibility: Boolean;
    IncludeMaskedText: Boolean;
    MaxChildren: Integer;
    MaxControls: Integer;
    MaxDepth: Integer;
    SnapshotId: UInt64;
    Tree: IAccessibilityScanTree;
    VisibleOnly: Boolean;
  end;

  TAgentBridgeTimingPhase = (btpCapture, btpParse, btpSerialization, btpSynchronized);
  TAgentBridgeTimingThreadIds = array[TAgentBridgeTimingPhase] of Cardinal;
  TAgentBridgeTimingTicks = array[TAgentBridgeTimingPhase] of Int64;

  TAccessibilityAgentBridgeState = class(TComponent)
  private
    fControlsByRef: TDictionary<string, TControl>;
    fForm: TCustomForm;
    fNextRefIndex: Integer;
    fNextOperationSequence: UInt64;
    fObservedControls: TList<TComponent>;
    fOperations: TDictionary<string, TAgentBridgeOperation>;
    fRefsByControl: TDictionary<TControl, string>;
    fScreenRectsByControl: TDictionary<TControl, TRect>;
    fSnapshotId: UInt64;
    fSnapshotRefPrefix: string;
    function BuildControlInfoPrepared(aControl: TControl; aIncludeAccessibility: Boolean;
      aDetail: TAccessibilityAgentBridgeMapDetail; aIncludeMaskedText: Boolean): TAgentBridgeControlInfoPayload;
    function BuildControlTarget(aControl: TControl): TJSONObject;
    function BuildControlAncestors(aControl: TControl): TJSONArray;
    function BuildControlsInfo(aRefs: TJSONArray; aIncludeAccessibility: Boolean;
      aDetail: TAccessibilityAgentBridgeMapDetail; aIncludeMaskedText: Boolean): TJSONObject;
    function BuildFormMapPrepared(aForm: TCustomForm; aIncludeAccessibility: Boolean; aVisibleOnly: Boolean;
      aDetail: TAccessibilityAgentBridgeMapDetail; aMaxDepth: Integer; aMaxChildren: Integer;
      aMaxControls: Integer; aIncludeMaskedText: Boolean): TAgentBridgeFormMapPayload;
    function BuildProviderMapPrepared(aForm: TCustomForm; aDetail: TAccessibilityAgentBridgeMapDetail; aMaxDepth: Integer;
      aMaxChildren: Integer; aIncludeMaskedText: Boolean): TAgentBridgeProviderMapPayload;
    procedure CaptureControlRecord(aControl: TControl; const aParentRef: string; aDepth: Integer;
      const aScreenRect: TRect; const aTree: IAccessibilityScanTree; const aSingleNode: IAccessibilityScanNode;
      aDetail: TAccessibilityAgentBridgeMapDetail; aFocusedHandle: HWND;
      const aGridReaders: TArray<TAgentBridgeGridReader>; aIncludeMaskedText: Boolean;
      out aCapture: TAgentBridgeControlCapture);
    procedure CancelPendingOperations(const aErrorCode: string; const aErrorMessage: string);
    function ControlAtScreenPoint(aParent: TWinControl; const aPoint: TPoint): TControl;
    function ControlJson(aControl: TControl; const aParentRef: string; aDepth: Integer;
      const aScreenRect: TRect; const aTree: IAccessibilityScanTree; aDetail: TAccessibilityAgentBridgeMapDetail;
      aFocusedHandle: HWND; aRttiCache: TAgentBridgeRttiPropertyCache; out aRef: string;
      aIncludeMaskedText: Boolean = False): TJSONObject;
    function ControlClientOriginForChildren(aControl: TControl; const aScreenRect: TRect): TPoint;
    function ControlIsVisibleChildInActivePage(aControl: TControl): Boolean;
    function ControlScreenRect(aControl: TControl): TRect;
    function ControlScreenRectFromParentOrigin(aControl: TControl; const aParentClientOrigin: TPoint): TRect;
    function ControlScreenRectFromSnapshot(aControl: TControl): TRect;
    function ExecuteClick(aRequest: TJSONObject): TJSONObject;
    function ExecuteActionInvoke(aRequest: TJSONObject): TJSONObject;
    function ExecuteAppCall(aRequest: TJSONObject): TJSONObject;
    function ExecuteAppCommands: TJSONObject;
    function ExecuteControlInfoPrepared(aRequest: TJSONObject; out aPrepared: TAgentBridgePreparedResponse): TJSONObject;
    function ExecuteControlResolve(aRequest: TJSONObject): TJSONObject;
    function ExecuteControlsInfo(aRequest: TJSONObject): TJSONObject;
    function ExecuteFocus(aRequest: TJSONObject): TJSONObject;
    function ExecuteFormLayoutCheck(aRequest: TJSONObject): TJSONObject;
    function ExecuteFormMapPrepared(aRequest: TJSONObject; out aPrepared: TAgentBridgePreparedResponse): TJSONObject;
    function ExecuteFormsList: TJSONObject;
    function ExecuteGetProperty(aRequest: TJSONObject): TJSONObject;
    function ExecuteHello: TJSONObject;
    function ExecuteHitTest(aRequest: TJSONObject): TJSONObject;
    function ExecuteInvoke(aRequest: TJSONObject): TJSONObject;
    function ExecuteKeyboardTab(aRequest: TJSONObject): TJSONObject;
    function ExecuteOperationStatus(aRequest: TJSONObject): TJSONObject;
    function ExecuteProviderHotspots: TJSONObject;
    function ExecuteProviderMapPrepared(aRequest: TJSONObject; out aPrepared: TAgentBridgePreparedResponse): TJSONObject;
    function ExecuteSelect(aRequest: TJSONObject): TJSONObject;
    function ExecuteSetChecked(aRequest: TJSONObject): TJSONObject;
    function ExecuteSetProperty(aRequest: TJSONObject): TJSONObject;
    function ExecuteSetText(aRequest: TJSONObject; aAppend: Boolean): TJSONObject;
    function ExecuteWindowInfo(aRequest: TJSONObject): TJSONObject;
    function Failure(const aErrorCode: string; const aMessage: string): TJSONObject;
    function FocusFailure(aControl: TControl; const aMessage: string): TJSONObject;
    function FindControlByName(aOwner: TComponent; const aName: string; out aMatchCount: Integer): TControl;
    function FindComponentByName(aOwner: TComponent; const aName: string; out aMatchCount: Integer): TComponent;
    function FindDataModuleByName(const aName: string; out aMatchCount: Integer): TDataModule;
    function FindFormByName(const aName: string; out aMatchCount: Integer): TCustomForm;
    function FormSummaryJson(aForm: TCustomForm): TJSONObject;
    function HitControlAt(const aPoint: TPoint): TControl;
    function IsIdle: Boolean;
    function MakeOperationRoom: Boolean;
    procedure AddChildControls(aParent: TWinControl; const aParentRef: string; aDepth: Integer;
      const aParentClientOrigin: TPoint; var aContext: TAgentBridgeFormMapContext);
    procedure AddControlState(aJson: TJSONObject; aControl: TControl; const aTree: IAccessibilityScanTree;
      aRttiCache: TAgentBridgeRttiPropertyCache; aIncludeMaskedText: Boolean);
    procedure AddControlResolutionContext(aJson: TJSONObject; aControl: TControl);
    procedure AddControlTargeting(aJson: TJSONObject; aControl: TControl; const aScreenRect: TRect;
      aFocusedHandle: HWND);
    procedure CheckLayoutContainer(aForm: TCustomForm; aParent: TWinControl; const aParentPath: string;
      aPpi: Integer; aIsBaseline: Boolean; aBitmap: TBitmap; aBaselineOverlaps: THashSet<string>;
      aFindings: TJSONArray);
    procedure ClearSnapshot;
    procedure InvalidateSnapshot;
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
    function RefForControl(aControl: TControl; out aRef: string): Boolean;
    function RegisterControl(aControl: TControl): string;
    function ResolveControl(aRequest: TJSONObject; out aControl: TControl): Boolean;
    function ResolveRequestControl(aRequest: TJSONObject; aRequireActionable: Boolean; out aControl: TControl;
      out aFailure: TJSONObject; aAllowFormTarget: Boolean = False): Boolean;
    function ResolveForm(aRequest: TJSONObject): TCustomForm;
    function SuccessCommand(const aCommand: string): TJSONObject;
    function SuccessMutation(const aCommand: string; const aSemantics: string;
      aMayBlockSynchronously: Boolean = False): TJSONObject;
    function WindowInfoJson(aForm: TCustomForm): TJSONObject;
    procedure FocusWinControl(aControl: TWinControl);
    procedure OperationValueNotify(aSender: TObject; const aOperation: TAgentBridgeOperation;
      aAction: TCollectionNotification);
    procedure RunQueuedOperation;
  public
    constructor Create; reintroduce;
    destructor Destroy; override;
    function Execute(aRequest: TJSONObject; out aPrepared: TAgentBridgePreparedResponse): TJSONObject;
  end;

var
  gBridgeClassMetaBuckets: TArray<PBridgeClassMeta>;
  gBridgeClassMetaCount: Integer;
  gBridgeClassMetaMask: NativeUInt;
  gBridgeState: TAccessibilityAgentBridgeState;
  gCommandsLock: TObject;
  gGridReaderCount: Integer;
  gGridReaders: TList<TAgentBridgeGridReader>;
  gMutationEnabled: Boolean;
  gRegisteredCommands: TDictionary<string, TAgentBridgeRegisteredCommand>;

constructor TAgentBridgeOperation.Create(const aId: string; aSequence: UInt64; aTarget: TComponent);
begin
  inherited Create(nil);
  fId := aId;
  fRefCount := 1;
  fSequence := aSequence;
  fStatus := abosQueued;
  fTarget := aTarget;
  fTarget.FreeNotification(Self);
end;

destructor TAgentBridgeOperation.Destroy;
begin
  DetachTarget;
  inherited Destroy;
end;

procedure TAgentBridgeOperation.DetachTarget;
begin
  if fTarget <> nil then
  begin
    fTarget.RemoveFreeNotification(Self);
    fTarget := nil;
  end;
end;

procedure TAgentBridgeOperation.MarkFailed(const aErrorCode: string; const aErrorMessage: string);
begin
  if not (fStatus in [abosQueued, abosRunning]) then
  begin
    Exit;
  end;
  fStatus := abosFailed;
  fErrorCode := aErrorCode;
  fErrorMessage := Copy(aErrorMessage, 1, cAgentBridgeOperationErrorMessageLength);
  DetachTarget;
end;

procedure TAgentBridgeOperation.MarkRunning;
begin
  if fStatus = abosQueued then
  begin
    fStatus := abosRunning;
  end;
end;

procedure TAgentBridgeOperation.MarkSucceeded;
begin
  if fStatus = abosRunning then
  begin
    fStatus := abosSucceeded;
    DetachTarget;
  end;
end;

procedure TAgentBridgeOperation.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fTarget) then
  begin
    fTarget := nil;
    MarkFailed('target_destroyed', 'The queued invoke target was destroyed before completion.');
  end;
end;

procedure TAgentBridgeOperation.Release;
begin
  Dec(fRefCount);
  if fRefCount = 0 then
  begin
    Free; //FI:W515 - Safe when both the registry and the executing callback have released their references.
  end;
end;

procedure TAgentBridgeOperation.Retain;
begin
  Inc(fRefCount);
end;

function OperationStatusName(aStatus: TAgentBridgeOperationStatus): string;
begin
  case aStatus of
    abosQueued:
      Result := 'queued';
    abosRunning:
      Result := 'running';
    abosSucceeded:
      Result := 'succeeded';
  else
    Result := 'failed';
  end;
end;

constructor TAgentBridgeRttiPropertyCache.Create;
begin
  inherited Create;
  fPropsByClass := TObjectDictionary<NativeUInt, TDictionary<string, PPropInfo>>.Create([doOwnsValues]);
end;

destructor TAgentBridgeRttiPropertyCache.Destroy;
begin
  fPropsByClass.Free;
  inherited Destroy;
end;

function TAgentBridgeRttiPropertyCache.Lookup(aObject: TObject; const aPropertyName: string): PPropInfo;
var
  lClassInfo: PTypeInfo;
  lClassKey: NativeUInt;
  lProperties: TDictionary<string, PPropInfo>;
begin
  Result := nil;
  if aObject = nil then
  begin
    Exit;
  end;

  lClassInfo := aObject.ClassInfo;
  if lClassInfo = nil then
  begin
    Exit;
  end;

  lClassKey := NativeUInt(lClassInfo);
  if not fPropsByClass.TryGetValue(lClassKey, lProperties) then
  begin
    lProperties := TDictionary<string, PPropInfo>.Create;
    fPropsByClass.Add(lClassKey, lProperties);
  end;

  if not lProperties.TryGetValue(aPropertyName, Result) then
  begin
    TAccessibilityDiagnostics.RecordAgentBridgeRttiPropertyLookup;
    Result := GetPropInfo(lClassInfo, aPropertyName);
    lProperties.Add(aPropertyName, Result);
  end;
end;

function AddBool(aObject: TJSONObject; const aName: string; aValue: Boolean): TJSONObject;
begin
  Result := aObject.AddPair(aName, TJSONBool.Create(aValue));
end;

function AddInt(aObject: TJSONObject; const aName: string; aValue: Integer): TJSONObject;
begin
  Result := aObject.AddPair(aName, TJSONNumber.Create(aValue));
end;

function AddUInt(aObject: TJSONObject; const aName: string; aValue: UInt64): TJSONObject;
begin
  Result := aObject.AddPair(aName, TJSONNumber.Create(aValue));
end;

function JsonObjectToString(aObject: TJSONObject): string;
begin
  try
    Result := aObject.ToJSON;
  finally
    aObject.Free;
  end;
end;

function FailureJson(const aErrorCode: string; const aMessage: string): TJSONObject;
begin
  Result := TJSONObject.Create;
  AddBool(Result, 'ok', False);
  AddInt(Result, 'protocolVersion', cAgentBridgeProtocolVersion);
  Result.AddPair('errorCode', aErrorCode);
  Result.AddPair('message', aMessage);
end;

function FailureResponse(const aErrorCode: string; const aMessage: string): string;
var
  lResponse: TJSONObject;
begin
  lResponse := FailureJson(aErrorCode, aMessage);
  Result := JsonObjectToString(lResponse);
end;

function PointJson(const aPoint: TPoint): TJSONObject;
begin
  Result := TJSONObject.Create;
  AddInt(Result, 'x', aPoint.X);
  AddInt(Result, 'y', aPoint.Y);
end;

function RectJson(const aRect: TRect): TJSONObject;
begin
  Result := TJSONObject.Create;
  AddInt(Result, 'left', aRect.Left);
  AddInt(Result, 'top', aRect.Top);
  AddInt(Result, 'right', aRect.Right);
  AddInt(Result, 'bottom', aRect.Bottom);
  AddInt(Result, 'width', aRect.Width);
  AddInt(Result, 'height', aRect.Height);
end;

function RequestString(aRequest: TJSONObject; const aName: string): string;
var
  lValue: TJSONValue;
begin
  Result := '';
  lValue := aRequest.GetValue(aName);
  if lValue <> nil then
  begin
    Result := lValue.Value;
  end;
end;

function RequestArray(aRequest: TJSONObject; const aName: string): TJSONArray;
var
  lValue: TJSONValue;
begin
  lValue := aRequest.GetValue(aName);
  if lValue is TJSONArray then
  begin
    Exit(TJSONArray(lValue));
  end;

  Result := nil;
end;

function RequestBool(aRequest: TJSONObject; const aName: string; aDefault: Boolean): Boolean;
var
  lText: string;
  lValue: TJSONValue;
begin
  Result := aDefault;
  lValue := aRequest.GetValue(aName);
  if lValue = nil then
  begin
    Exit;
  end;

  if lValue is TJSONBool then
  begin
    Exit(TJSONBool(lValue).AsBoolean); //PALOFF STWA6 guarded by is TJSONBool
  end;

  lText := lValue.Value;
  if SameText(lText, 'true') then
  begin
    Exit(True);
  end;

  if SameText(lText, 'false') then
  begin
    Exit(False);
  end;
end;

function RequestIncludesMaskedText(aRequest: TJSONObject): Boolean;
var
  lValue: TJSONValue;
begin
  lValue := aRequest.GetValue('includeMaskedText');
  Result := (lValue is TJSONBool) and TJSONBool(lValue).AsBoolean; //PALOFF STWA6 guarded by is TJSONBool
end;

function RequestInt(aRequest: TJSONObject; const aName: string; out aValue: Integer): Boolean;
var
  lValue: TJSONValue;
begin
  aValue := 0;
  lValue := aRequest.GetValue(aName);
  Result := (lValue <> nil) and TryStrToInt(lValue.Value, aValue);
end;

function RequestUInt64(aRequest: TJSONObject; const aName: string; out aValue: UInt64): Boolean;
var
  lValue: TJSONValue;
begin
  aValue := 0;
  lValue := aRequest.GetValue(aName);
  Result := (lValue <> nil) and TryStrToUInt64(lValue.Value, aValue);
end;

function RequestMapDetail(aRequest: TJSONObject): TAccessibilityAgentBridgeMapDetail;
var
  lDetail: string;
begin
  lDetail := RequestString(aRequest, 'detail');
  if SameText(lDetail, 'geometry') then
  begin
    Exit(abmdGeometry);
  end;

  Result := abmdFull;
end;

function RequestBoundedInt(aRequest: TJSONObject; const aName: string; aDefault: Integer; aMin: Integer;
  aMax: Integer): Integer;
var
  lValue: Integer;
begin
  Result := aDefault;
  if RequestInt(aRequest, aName, lValue) then
  begin
    Result := lValue;
  end;

  if Result < aMin then
  begin
    Result := aMin;
  end else if Result > aMax then
  begin
    Result := aMax;
  end;
end;

function MapDetailName(aDetail: TAccessibilityAgentBridgeMapDetail): string;
begin
  case aDetail of
    abmdGeometry:
      Result := 'geometry';
  else
    Result := 'full';
  end;
end;

function ControlHasDirectCaption(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomForm) or (aControl is TCustomLabel) or (aControl is TStaticText) or
    (aControl is TCustomButton) or (aControl is TCustomCheckBox) or (aControl is TRadioButton) or
    (aControl is TCustomGroupBox) or (aControl is TCustomPanel) or (aControl is TTabSheet) or
    (aControl is TSpeedButton) or (aControl is TToolButton);
end;

function ControlHasKnownEmptyCaption(aControl: TControl): Boolean;
begin
  Result := (aControl is TCustomEdit) or (aControl is TCustomComboBox) or (aControl is TCustomListBox) or
    (aControl is TPageControl) or (aControl is TToolBar) or (aControl is TCustomStatusBar) or
    (aControl is TStringGrid) or (aControl is TSplitter);
end;

function ControlHasKnownEmptyText(aControl: TControl): Boolean;
begin
  Result := ControlHasDirectCaption(aControl) or (aControl is TCustomListBox) or (aControl is TPageControl) or
    (aControl is TToolBar) or (aControl is TCustomStatusBar) or (aControl is TStringGrid) or (aControl is TSplitter);
end;

function TryReadDirectStringProperty(aObject: TObject; const aPropertyName: string; out aValue: string): Boolean;
var
  lControl: TControl;
begin
  Result := False;
  aValue := '';
  if not (aObject is TControl) then
  begin
    Exit;
  end;

  lControl := TControl(aObject);
  if (aPropertyName = 'Caption') and ControlHasDirectCaption(lControl) then
  begin
    aValue := TAccessibilityText.Clean(TAgentBridgeControlAccess(lControl).Caption);
    Exit(True);
  end;

  if (aPropertyName = 'Caption') and ControlHasKnownEmptyCaption(lControl) then
  begin
    Exit(True);
  end;

  if (aPropertyName = 'Text') and
    ((lControl is TCustomEdit) or (lControl is TCustomMemo) or (lControl is TCustomComboBox)) then
  begin
    aValue := TAccessibilityEditProtection.ReadEditText(lControl);
    Exit(True);
  end;

  if (aPropertyName = 'Text') and ControlHasKnownEmptyText(lControl) then
  begin
    Exit(True);
  end;

  if aPropertyName = 'Hint' then
  begin
    aValue := TAccessibilityText.Clean(lControl.Hint);
    Exit(True);
  end;

  if aPropertyName = 'TextHint' then
  begin
    if lControl is TCustomEdit then
    begin
      aValue := TAccessibilityText.Clean(TCustomEdit(lControl).TextHint);
      Exit(True);
    end;

    if lControl is TCustomComboBox then
    begin
      aValue := TAccessibilityText.Clean(TCustomComboBox(lControl).TextHint);
      Exit(True);
    end;
  end;
end;

function ReadStringProperty(aObject: TObject; const aPropertyName: string;
  aRttiCache: TAgentBridgeRttiPropertyCache): string;
var
  lPropInfo: PPropInfo;
begin
  Result := '';
  if TryReadDirectStringProperty(aObject, aPropertyName, Result) then
  begin
    Exit;
  end;

  if aRttiCache <> nil then
  begin
    lPropInfo := aRttiCache.Lookup(aObject, aPropertyName);
  end else begin
    TAccessibilityDiagnostics.RecordAgentBridgeRttiPropertyLookup;
    lPropInfo := GetPropInfo(aObject.ClassInfo, aPropertyName);
  end;
  if lPropInfo = nil then
  begin
    Exit;
  end;

  Result := GetStrProp(aObject, lPropInfo);
  if aPropertyName <> 'Text' then
  begin
    Result := TAccessibilityText.Clean(Result);
  end;
end;

function PropertyHasKind(aPropInfo: PPropInfo; const aKinds: TTypeKinds): Boolean;
var
  lTypeInfo: PTypeInfo;
  lTypeLink: PPTypeInfo;
begin
  if aPropInfo = nil then
  begin
    Exit(False);
  end;
  lTypeLink := aPropInfo.PropType;
  if lTypeLink = nil then
  begin
    Exit(False);
  end;

  lTypeInfo := lTypeLink^;
  Result := (lTypeInfo <> nil) and (lTypeInfo.Kind in aKinds);
end;

function TryReadBooleanProperty(aObject: TObject; const aPropertyName: string; out aValue: Boolean;
  aRttiCache: TAgentBridgeRttiPropertyCache): Boolean;
var
  lPropInfo: PPropInfo;
begin
  aValue := False;
  if aPropertyName = 'Checked' then
  begin
    if aObject is TCustomCheckBox then
    begin
      aValue := TAgentBridgeCheckBoxAccess(aObject).Checked;
      Exit(True);
    end;

    if aObject is TRadioButton then
    begin
      aValue := TRadioButton(aObject).Checked;
      Exit(True);
    end;
  end;

  if aRttiCache <> nil then
  begin
    lPropInfo := aRttiCache.Lookup(aObject, aPropertyName);
  end else begin
    TAccessibilityDiagnostics.RecordAgentBridgeRttiPropertyLookup;
    lPropInfo := GetPropInfo(aObject.ClassInfo, aPropertyName);
  end;
  Result := PropertyHasKind(lPropInfo, [tkEnumeration]);
  if Result then
  begin
    aValue := GetOrdProp(aObject, lPropInfo) <> 0;
  end;
end;

function TryReadOrdinalProperty(aObject: TObject; const aPropertyName: string; out aValue: Integer;
  aRttiCache: TAgentBridgeRttiPropertyCache): Boolean;
var
  lPropInfo: PPropInfo;
begin
  aValue := 0;
  if (aPropertyName = 'State') and (aObject is TCustomCheckBox) then
  begin
    aValue := Ord(TAgentBridgeCheckBoxAccess(aObject).State);
    Exit(True);
  end;

  if aRttiCache <> nil then
  begin
    lPropInfo := aRttiCache.Lookup(aObject, aPropertyName);
  end else begin
    TAccessibilityDiagnostics.RecordAgentBridgeRttiPropertyLookup;
    lPropInfo := GetPropInfo(aObject.ClassInfo, aPropertyName);
  end;
  Result := PropertyHasKind(lPropInfo, [tkInteger, tkEnumeration]);
  if Result then
  begin
    aValue := GetOrdProp(aObject, lPropInfo);
  end;
end;

function WriteStringProperty(aObject: TObject; const aPropertyName: string; const aValue: string): Boolean;
var
  lPropInfo: PPropInfo;
begin
  Result := False;
  if (aPropertyName = 'Text') and (aObject is TControl) and
    ((aObject is TCustomEdit) or (aObject is TCustomMemo) or (aObject is TCustomComboBox)) then
  begin
    TAgentBridgeControlAccess(aObject).Text := aValue;
    Exit(True);
  end;

  TAccessibilityDiagnostics.RecordAgentBridgeRttiPropertyLookup;
  lPropInfo := GetPropInfo(aObject.ClassInfo, aPropertyName);
  if (lPropInfo <> nil) and (lPropInfo.PropType^.Kind in [tkString, tkLString, tkWString, tkUString]) then
  begin
    SetStrProp(aObject, lPropInfo, aValue);
    Result := True;
  end;
end;

function TryReadFormAgentGuide(aForm: TCustomForm; out aGuide: string): Boolean;
var
  lPropInfo: PPropInfo;
begin
  aGuide := '';
  if aForm = nil then
  begin
    Exit(False);
  end;

  lPropInfo := GetPropInfo(aForm.ClassInfo, 'AgentGuide');
  if not PropertyHasKind(lPropInfo, [tkString, tkLString, tkWString, tkUString]) then
  begin
    Exit(False);
  end;

  aGuide := GetStrProp(aForm, lPropInfo);
  Result := True;
end;

function CollectPublishedPropertyNames(aObject: TObject): TJSONArray;
var
  i: Integer;
  lCount: Integer;
  lNames: TArray<string>;
  lPropList: PPropList;
begin
  Result := TJSONArray.Create;
  if (aObject = nil) or (aObject.ClassInfo = nil) then
  begin
    Exit;
  end;

  lCount := GetPropList(aObject.ClassInfo, tkAny, nil);
  if lCount <= 0 then
  begin
    Exit;
  end;

  GetMem(lPropList, lCount * SizeOf(PPropInfo));
  try
    GetPropList(aObject.ClassInfo, tkAny, lPropList);
    SetLength(lNames, lCount);
    for i := 0 to Pred(lCount) do
    begin
      lNames[i] := string(lPropList^[i].Name);
    end;
  finally
    FreeMem(lPropList);
  end;

  TArray.Sort<string>(lNames, TIStringComparer.Ordinal);
  for i := 0 to High(lNames) do
  begin
    Result.AddElement(TJSONString.Create(lNames[i]));
  end;
end;

function IsBooleanTypeInfo(aTypeInfo: PTypeInfo): Boolean;
begin
  Result := (aTypeInfo = TypeInfo(Boolean)) or (aTypeInfo = TypeInfo(ByteBool)) or
    (aTypeInfo = TypeInfo(WordBool)) or (aTypeInfo = TypeInfo(LongBool));
end;

function PropertyKindName(aPropInfo: PPropInfo): string;
var
  lTypeInfo: PTypeInfo;
begin
  if (aPropInfo = nil) or (aPropInfo.PropType = nil) or (aPropInfo.PropType^ = nil) then
  begin
    Exit('unknown');
  end;

  lTypeInfo := aPropInfo.PropType^;
  case lTypeInfo.Kind of
    tkString, tkLString, tkWString, tkUString:
      Result := 'string';
    tkChar, tkWChar:
      Result := 'char';
    tkInteger:
      Result := 'integer';
    tkInt64:
      Result := 'int64';
    tkFloat:
      Result := 'float';
    tkEnumeration:
      if IsBooleanTypeInfo(lTypeInfo) then
      begin
        Result := 'boolean';
      end else begin
        Result := 'enumeration';
      end;
    tkSet:
      Result := 'set';
    tkMethod:
      Result := 'method';
    tkClass:
      Result := 'object';
    tkVariant:
      Result := 'variant';
  else
    Result := 'unknown';
  end;
end;

function ResolvePublishedProperty(aRootObject: TObject; const aPath: string; out aTargetObject: TObject;
  out aPropInfo: PPropInfo; out aErrorCode: string; out aErrorMessage: string; out aAvailable: TJSONArray): Boolean;
var
  lDotPos: Integer;
  lFirstName: string;
  lFirstProp: PPropInfo;
  lSecondName: string;
  lSubObject: TObject;
begin
  Result := False;
  aTargetObject := nil;
  aPropInfo := nil;
  aErrorCode := '';
  aErrorMessage := '';
  aAvailable := nil;

  if (aRootObject = nil) or (aRootObject.ClassInfo = nil) then
  begin
    aErrorCode := 'property_not_found';
    aErrorMessage := 'Target object does not expose RTTI properties.';
    aAvailable := TJSONArray.Create;
    Exit;
  end;

  lDotPos := Pos('.', aPath);
  if lDotPos = 0 then
  begin
    lFirstProp := GetPropInfo(aRootObject.ClassInfo, aPath);
    if lFirstProp = nil then
    begin
      aErrorCode := 'property_not_found';
      aErrorMessage := 'Published property not found: ' + aPath;
      aAvailable := CollectPublishedPropertyNames(aRootObject);
      Exit;
    end;
    aTargetObject := aRootObject;
    aPropInfo := lFirstProp;
    Exit(True);
  end;

  lFirstName := Copy(aPath, 1, Pred(lDotPos));
  lSecondName := Copy(aPath, Succ(lDotPos), MaxInt);
  if (lFirstName = '') or (lSecondName = '') or (Pos('.', lSecondName) > 0) then
  begin
    aErrorCode := 'invalid_request';
    aErrorMessage := 'Property path supports at most one dotted level with non-empty segments: ' + aPath;
    Exit;
  end;

  lFirstProp := GetPropInfo(aRootObject.ClassInfo, lFirstName);
  if lFirstProp = nil then
  begin
    aErrorCode := 'property_not_found';
    aErrorMessage := 'Published property not found: ' + lFirstName;
    aAvailable := CollectPublishedPropertyNames(aRootObject);
    Exit;
  end;

  if not PropertyHasKind(lFirstProp, [tkClass]) then
  begin
    aErrorCode := 'property_not_found';
    aErrorMessage := 'Property is not an object: ' + lFirstName;
    aAvailable := TJSONArray.Create;
    Exit;
  end;

  lSubObject := GetObjectProp(aRootObject, lFirstProp);
  if lSubObject = nil then
  begin
    aErrorCode := 'property_not_found';
    aErrorMessage := 'Property object is nil: ' + lFirstName;
    aAvailable := TJSONArray.Create;
    Exit;
  end;

  aPropInfo := GetPropInfo(lSubObject.ClassInfo, lSecondName);
  if aPropInfo = nil then
  begin
    aErrorCode := 'property_not_found';
    aErrorMessage := 'Published property not found: ' + aPath;
    aAvailable := CollectPublishedPropertyNames(lSubObject);
    Exit;
  end;

  aTargetObject := lSubObject;
  Result := True;
end;

function ReadPublishedPropertyJson(aRootControl: TControl; aTargetObject: TObject; aPropInfo: PPropInfo;
  aIncludeMaskedText: Boolean): TJSONValue;
var
  lCharVal: Char;
  lIsMasked: Boolean;
  lMethod: TMethod;
  lMethodName: string;
  lObj: TObject;
  lStrVal: string;
  lTypeInfo: PTypeInfo;
  lVarVal: Variant;
begin
  if (aPropInfo = nil) or (aPropInfo.PropType = nil) or (aPropInfo.PropType^ = nil) then
  begin
    Exit(TJSONNull.Create);
  end;

  lTypeInfo := aPropInfo.PropType^;
  case lTypeInfo.Kind of
    tkString, tkLString, tkWString, tkUString:
      begin
        lIsMasked := (aTargetObject = aRootControl) and TAccessibilityEditProtection.IsMasked(aRootControl);
        if lIsMasked and not TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText) then
        begin
          lStrVal := TAccessibilityEditProtection.ProtectText(aRootControl, '', True, False);
        end else begin
          lStrVal := GetStrProp(aTargetObject, aPropInfo);
          if lIsMasked then
          begin
            lStrVal := TAccessibilityEditProtection.ProtectText(aRootControl, lStrVal, False, False);
          end;
        end;
        Result := TJSONString.Create(lStrVal);
      end;
    tkChar, tkWChar:
      begin
        lCharVal := Char(GetOrdProp(aTargetObject, aPropInfo));
        if lCharVal = #0 then
        begin
          Result := TJSONString.Create('');
        end else begin
          Result := TJSONString.Create(lCharVal);
        end;
      end;
    tkInteger:
      Result := TJSONNumber.Create(Integer(GetOrdProp(aTargetObject, aPropInfo)));
    tkInt64:
      Result := TJSONNumber.Create(GetInt64Prop(aTargetObject, aPropInfo));
    tkFloat:
      Result := TJSONNumber.Create(GetFloatProp(aTargetObject, aPropInfo));
    tkEnumeration:
      if IsBooleanTypeInfo(lTypeInfo) then
      begin
        Result := TJSONBool.Create(GetOrdProp(aTargetObject, aPropInfo) <> 0);
      end else begin
        Result := TJSONString.Create(GetEnumName(lTypeInfo, GetOrdProp(aTargetObject, aPropInfo)));
      end;
    tkSet:
      Result := TJSONString.Create(GetSetProp(aTargetObject, aPropInfo, True));
    tkMethod:
      begin
        lMethod := GetMethodProp(aTargetObject, aPropInfo);
        if (lMethod.Code = nil) or (lMethod.Data = nil) then
        begin
          Exit(TJSONNull.Create);
        end;
        lObj := TObject(lMethod.Data);
        lMethodName := lObj.MethodName(lMethod.Code);
        if lMethodName <> '' then
        begin
          Result := TJSONString.Create(lObj.ClassName + '.' + lMethodName);
        end else begin
          Result := TJSONString.Create(lObj.ClassName + '.<method>');
        end;
      end;
    tkClass:
      begin
        lObj := GetObjectProp(aTargetObject, aPropInfo);
        if lObj = nil then
        begin
          Result := TJSONNull.Create;
        end else begin
          Result := TJSONString.Create(lObj.ClassName);
        end;
      end;
    tkVariant:
      begin
        lIsMasked := (aTargetObject = aRootControl) and TAccessibilityEditProtection.IsMasked(aRootControl);
        if lIsMasked and not TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText) then
        begin
          Result := TJSONString.Create(TAccessibilityEditProtection.ProtectText(aRootControl, '', True, False));
        end else begin
          lVarVal := GetVariantProp(aTargetObject, aPropInfo);
          if VarIsNull(lVarVal) or VarIsEmpty(lVarVal) then
          begin
            Result := TJSONNull.Create;
          end else begin
            lStrVal := VarToStr(lVarVal);
            if lIsMasked then
            begin
              lStrVal := TAccessibilityEditProtection.ProtectText(aRootControl, lStrVal, False, False);
            end;
            Result := TJSONString.Create(lStrVal);
          end;
        end;
      end;
  else
    Result := TJSONNull.Create;
  end;
end;

function TryParseSetPropertyValue(aTypeInfo: PTypeInfo; const aText: string; out aSetValue: Integer;
  out aErrorMessage: string): Boolean;
var
  i: Integer;
  lCompData: PTypeData;
  lCompType: PTypeInfo;
  lEnumVal: Integer;
  lItems: TStringList;
  lNormalized: string;
  lToken: string;
  lTrimmed: string;
  lTypeData: PTypeData;
begin
  Result := False;
  aSetValue := 0;
  aErrorMessage := '';
  lTypeData := GetTypeData(aTypeInfo);
  if (lTypeData = nil) or (lTypeData.CompType = nil) or (lTypeData.CompType^ = nil) then
  begin
    aErrorMessage := 'Set property does not expose element type information.';
    Exit;
  end;

  lCompType := lTypeData.CompType^;
  lCompData := GetTypeData(lCompType);
  lTrimmed := Trim(aText);
  if (Length(lTrimmed) >= 2) and (lTrimmed[1] = '[') and (lTrimmed[Length(lTrimmed)] = ']') then
  begin
    lTrimmed := Trim(Copy(lTrimmed, 2, Length(lTrimmed) - 2));
  end;

  if lTrimmed = '' then
  begin
    Exit(True);
  end;

  lItems := TStringList.Create;
  try
    lItems.StrictDelimiter := True;
    lItems.Delimiter := ',';
    lItems.DelimitedText := lTrimmed;
    lNormalized := '';
    for i := 0 to Pred(lItems.Count) do
    begin
      lToken := Trim(lItems[i]);
      if lToken = '' then
      begin
        aErrorMessage := 'Set value contains an empty element: ' + aText;
        Exit;
      end;
      lEnumVal := GetEnumValue(lCompType, lToken);
      if (lEnumVal < 0) or (lEnumVal < lCompData.MinValue) or (lEnumVal > lCompData.MaxValue) then
      begin
        aErrorMessage := 'Unknown set element: ' + lToken;
        Exit;
      end;
      if lNormalized <> '' then
      begin
        lNormalized := lNormalized + ',';
      end;
      lNormalized := lNormalized + lToken;
    end;
  finally
    lItems.Free;
  end;

  aSetValue := StringToSet(aTypeInfo, lNormalized);
  Result := True;
end;

function IsProtectedMaskingPropertyName(const aName: string): Boolean;
begin
  Result := SameText(aName, 'PasswordChar') or SameText(aName, 'Password') or SameText(aName, 'IsPassword') or
    SameText(aName, 'PasswordMode');
end;

function TryValidateAndParsePropertyValue(aPropInfo: PPropInfo; aValue: TJSONValue; out aOrdValue: Int64;
  out aFloatValue: Extended; out aStringValue: string; out aErrorCode: string; out aErrorMessage: string): Boolean;
var
  lColorInt: Integer;
  lEnumVal: Integer;
  lIntVal: Integer;
  lSetVal: Integer;
  lTypeData: PTypeData;
  lTypeInfo: PTypeInfo;
begin
  Result := False;
  aOrdValue := 0;
  aFloatValue := 0;
  aStringValue := '';
  aErrorCode := '';
  aErrorMessage := '';

  if (aPropInfo = nil) or (aPropInfo.PropType = nil) or (aPropInfo.PropType^ = nil) then
  begin
    aErrorCode := 'unsupported_property_kind';
    aErrorMessage := 'Property has no RTTI type information.';
    Exit;
  end;

  if aPropInfo.SetProc = nil then
  begin
    aErrorCode := 'property_readonly';
    aErrorMessage := 'Property is read-only: ' + string(aPropInfo.Name);
    Exit;
  end;

  lTypeInfo := aPropInfo.PropType^;
  case lTypeInfo.Kind of
    tkClass:
      begin
        aErrorCode := 'unsupported_property_kind';
        aErrorMessage := 'Object properties cannot be assigned directly; set a sub-property instead.';
      end;
    tkMethod:
      begin
        aErrorCode := 'unsupported_property_kind';
        aErrorMessage := 'Event/method properties cannot be assigned.';
      end;
    tkString, tkLString, tkWString, tkUString:
      begin
        if aValue.ClassType <> TJSONString then
        begin
          aErrorCode := 'invalid_property_value';
          aErrorMessage := 'String property requires a JSON string value.';
          Exit;
        end;
        aStringValue := aValue.Value;
        Result := True;
      end;
    tkChar, tkWChar:
      begin
        if (aValue.ClassType <> TJSONString) or (Length(aValue.Value) > 1) then
        begin
          aErrorCode := 'invalid_property_value';
          aErrorMessage := 'Character property requires a JSON string of length 0 or 1.';
          Exit;
        end;
        if Length(aValue.Value) = 1 then
        begin
          aOrdValue := Ord(aValue.Value[1]);
        end;
        Result := True;
      end;
    tkInteger:
      begin
        if lTypeInfo = TypeInfo(TColor) then
        begin
          if aValue is TJSONNumber then
          begin
            if not TryStrToInt(aValue.Value, lColorInt) then
            begin
              aErrorCode := 'invalid_property_value';
              aErrorMessage := 'Color property requires a 32-bit integer or color name.';
              Exit;
            end;
            aOrdValue := lColorInt;
            Exit(True);
          end;
          if aValue.ClassType = TJSONString then
          begin
            if IdentToColor(aValue.Value, lColorInt) or TryStrToInt(aValue.Value, lColorInt) then
            begin
              aOrdValue := lColorInt;
              Exit(True);
            end;
            aErrorCode := 'invalid_property_value';
            aErrorMessage := 'Unknown color value: ' + aValue.Value;
            Exit;
          end;
          aErrorCode := 'invalid_property_value';
          aErrorMessage := 'Color property requires a color name string or integer.';
          Exit;
        end;

        if not (aValue is TJSONNumber) then
        begin
          aErrorCode := 'invalid_property_value';
          aErrorMessage := 'Integer property requires a JSON number.';
          Exit;
        end;
        lTypeData := GetTypeData(lTypeInfo);
        if lTypeData.OrdType in [otUByte, otUWord, otULong] then
        begin
          if (not TryStrToInt64(aValue.Value, aOrdValue)) or (aOrdValue < Int64(Cardinal(lTypeData.MinValue))) or
            (aOrdValue > Int64(Cardinal(lTypeData.MaxValue))) then
          begin
            aErrorCode := 'invalid_property_value';
            aErrorMessage := 'Integer value is invalid or out of range: ' + aValue.Value;
            Exit;
          end;
        end else begin
          if (not TryStrToInt(aValue.Value, lIntVal)) or (lIntVal < lTypeData.MinValue) or
            (lIntVal > lTypeData.MaxValue) then
          begin
            aErrorCode := 'invalid_property_value';
            aErrorMessage := 'Integer value is invalid or out of range: ' + aValue.Value;
            Exit;
          end;
          aOrdValue := lIntVal;
        end;
        Result := True;
      end;
    tkInt64:
      begin
        if (not (aValue is TJSONNumber)) or (not TryStrToInt64(aValue.Value, aOrdValue)) then
        begin
          aErrorCode := 'invalid_property_value';
          aErrorMessage := 'Int64 property requires a JSON integer.';
          Exit;
        end;
        Result := True;
      end;
    tkFloat:
      begin
        if (not (aValue is TJSONNumber)) or
          (not TryStrToFloat(aValue.Value, aFloatValue, TFormatSettings.Invariant)) then
        begin
          aErrorCode := 'invalid_property_value';
          aErrorMessage := 'Float property requires a JSON number.';
          Exit;
        end;
        Result := True;
      end;
    tkEnumeration:
      begin
        if IsBooleanTypeInfo(lTypeInfo) then
        begin
          if not (aValue is TJSONBool) then
          begin
            aErrorCode := 'invalid_property_value';
            aErrorMessage := 'Boolean property requires a JSON boolean.';
            Exit;
          end;
          aOrdValue := Ord(TJSONBool(aValue).AsBoolean); //PALOFF STWA6 guarded by is TJSONBool
          Exit(True);
        end;

        if aValue.ClassType <> TJSONString then
        begin
          aErrorCode := 'invalid_property_value';
          aErrorMessage := 'Enumeration property requires a JSON string name.';
          Exit;
        end;
        lTypeData := GetTypeData(lTypeInfo);
        lEnumVal := GetEnumValue(lTypeInfo, aValue.Value);
        if (lEnumVal < 0) or (lEnumVal < lTypeData.MinValue) or (lEnumVal > lTypeData.MaxValue) then
        begin
          aErrorCode := 'invalid_property_value';
          aErrorMessage := 'Unknown enumeration value: ' + aValue.Value;
          Exit;
        end;
        aOrdValue := lEnumVal;
        Result := True;
      end;
    tkSet:
      begin
        if aValue.ClassType <> TJSONString then
        begin
          aErrorCode := 'invalid_property_value';
          aErrorMessage := 'Set property requires a JSON string such as "[akLeft,akTop]".';
          Exit;
        end;
        if not TryParseSetPropertyValue(lTypeInfo, aValue.Value, lSetVal, aErrorMessage) then
        begin
          aErrorCode := 'invalid_property_value';
          Exit;
        end;
        aOrdValue := lSetVal;
        Result := True;
      end;
  else
    aErrorCode := 'unsupported_property_kind';
    aErrorMessage := 'Property kind is not writable through control.setProperty: ' + PropertyKindName(aPropInfo);
  end;
end;

procedure ApplyParsedPropertyValue(aTargetObject: TObject; aPropInfo: PPropInfo; aOrdValue: Int64;
  aFloatValue: Extended; const aStringValue: string);
begin
  case aPropInfo.PropType^.Kind of
    tkString, tkLString, tkWString, tkUString:
      SetStrProp(aTargetObject, aPropInfo, aStringValue);
    tkChar, tkWChar, tkInteger, tkEnumeration, tkSet:
      SetOrdProp(aTargetObject, aPropInfo, NativeInt(aOrdValue));
    tkInt64:
      SetInt64Prop(aTargetObject, aPropInfo, aOrdValue);
    tkFloat:
      SetFloatProp(aTargetObject, aPropInfo, aFloatValue);
  end;
end;

function NativeUiaControlTypeId(aControl: TControl): Integer;
begin
  if aControl is TCustomForm then
  begin
    Exit(UIA_WindowControlTypeId);
  end;

  if aControl is TRadioButton then
  begin
    Exit(UIA_RadioButtonControlTypeId);
  end;

  if aControl is TCustomCheckBox then
  begin
    Exit(UIA_CheckBoxControlTypeId);
  end;

  if aControl is TCustomComboBox then
  begin
    Exit(UIA_ComboBoxControlTypeId);
  end;

  if aControl is TCustomListBox then
  begin
    Exit(UIA_ListControlTypeId);
  end;

  if aControl is TCustomStatusBar then
  begin
    Exit(UIA_StatusBarControlTypeId);
  end;

  if aControl is TCustomEdit then
  begin
    Exit(UIA_EditControlTypeId);
  end;

  if (aControl is TSpeedButton) or (aControl is TCustomButton) or (aControl is TToolButton) then
  begin
    Exit(UIA_ButtonControlTypeId);
  end;

  if aControl is TToolBar then
  begin
    Exit(UIA_ToolBarControlTypeId);
  end;

  if aControl is TPageControl then
  begin
    Exit(UIA_TabControlTypeId);
  end;

  if aControl is TCustomGroupBox then
  begin
    Exit(UIA_GroupControlTypeId);
  end;

  if aControl is TCustomGrid then
  begin
    Exit(UIA_DataGridControlTypeId);
  end;

  if aControl is TCustomPanel then
  begin
    Exit(UIA_PaneControlTypeId);
  end;

  if aControl is TTabSheet then
  begin
    Exit(UIA_TabItemControlTypeId);
  end;

  Result := UIA_TextControlTypeId;
end;

function NativeUiaControlTypeName(aControlTypeId: Integer): string;
begin
  case aControlTypeId of
    UIA_ButtonControlTypeId:
      Result := 'Button';
    UIA_CheckBoxControlTypeId:
      Result := 'CheckBox';
    UIA_ComboBoxControlTypeId:
      Result := 'ComboBox';
    UIA_DataGridControlTypeId:
      Result := 'DataGrid';
    UIA_EditControlTypeId:
      Result := 'Edit';
    UIA_GroupControlTypeId:
      Result := 'Group';
    UIA_ListControlTypeId:
      Result := 'List';
    UIA_ListItemControlTypeId:
      Result := 'ListItem';
    UIA_PaneControlTypeId:
      Result := 'Pane';
    UIA_RadioButtonControlTypeId:
      Result := 'RadioButton';
    UIA_StatusBarControlTypeId:
      Result := 'StatusBar';
    UIA_TabControlTypeId:
      Result := 'Tab';
    UIA_TabItemControlTypeId:
      Result := 'TabItem';
    UIA_TextControlTypeId:
      Result := 'Text';
    UIA_ToolBarControlTypeId:
      Result := 'ToolBar';
    UIA_WindowControlTypeId:
      Result := 'Window';
  else
    Result := 'Custom';
  end;
end;

function TryVariantToInteger(const aValue: OleVariant; out aInteger: Integer): Boolean;
begin
  aInteger := 0;
  Result := (not VarIsEmpty(aValue)) and (not VarIsNull(aValue)) and TryStrToInt(VarToStr(aValue), aInteger);
end;

function TryProviderStringProperty(const aProvider: IRawElementProviderSimple;
  const aDirectAccess: IAccessibilityProviderDirectAccess; aPropertyId: PROPERTYID; out aValue: string): Boolean;
var
  lValue: OleVariant;
begin
  aValue := '';
  if aProvider = nil then
  begin
    Exit(False);
  end;

  // Use the accessibility Name read for providers with descriptions. The direct path leaves callbacks on demand.
  if (aDirectAccess <> nil) and
    ((aPropertyId <> UIA_NamePropertyId) or not Supports(aProvider, IAccessibilityOnDemandName)) then
  begin
    Exit(aDirectAccess.TryGetStringProperty(aPropertyId, aValue));
  end;

  if aProvider.GetPropertyValue(aPropertyId, lValue) <> S_OK then
  begin
    Exit(False);
  end;

  Result := (not VarIsEmpty(lValue)) and (not VarIsNull(lValue));
  if Result then
  begin
    aValue := VarToStr(lValue);
  end;
end;

function TryProviderIntegerProperty(const aProvider: IRawElementProviderSimple;
  const aDirectAccess: IAccessibilityProviderDirectAccess; aPropertyId: PROPERTYID; out aValue: Integer): Boolean;
var
  lValue: OleVariant;
begin
  aValue := 0;
  if aProvider = nil then
  begin
    Exit(False);
  end;

  if aDirectAccess <> nil then
  begin
    Exit(aDirectAccess.TryGetIntegerProperty(aPropertyId, aValue));
  end;

  if aProvider.GetPropertyValue(aPropertyId, lValue) <> S_OK then
  begin
    Exit(False);
  end;

  Result := TryVariantToInteger(lValue, aValue);
end;

function TryProviderNativeWindowHandle(const aDirectAccess: IAccessibilityProviderDirectAccess;
  out aValue: HWND): Boolean;
begin
  aValue := 0;
  Result := (aDirectAccess <> nil) and aDirectAccess.TryGetNativeWindowHandle(aValue);
end;

function TryProviderValueText(const aDirectAccess: IAccessibilityProviderDirectAccess; out aValue: string): Boolean;
begin
  aValue := '';
  Result := (aDirectAccess <> nil) and aDirectAccess.TryGetValueText(aValue);
end;

function TryProviderBoundingRectangle(const aProvider: IRawElementProviderSimple;
  const aGeometryAccess: IAccessibilityProviderGeometryAccess; out aValue: UiaRect): Boolean;
var
  lFragment: IRawElementProviderFragment;
begin
  aValue := Default(UiaRect);
  if aProvider = nil then
  begin
    Exit(False);
  end;

  if (aGeometryAccess <> nil) and aGeometryAccess.TryGetBoundingRectangle(aValue) then
  begin
    Exit(True);
  end;

  Result := Supports(aProvider, IRawElementProviderFragment, lFragment) and
    (lFragment.Get_BoundingRectangle(aValue) = S_OK);
end;

function RedactBridgeControlText(aControl: TControl; const aText: string; aMasked: Boolean): string;
begin
  Result := TAccessibilityEditProtection.ProtectText(aControl, aText,
    aMasked and not TAccessibilityEditProtection.ProcessAllowsReadback);
end;

procedure AddBridgeControlText(aJson: TJSONObject; const aField, aText: string; aControl: TControl;
  aMasked: Boolean; aAllowSafeText: Boolean = False; aRequestAllowsValue: Boolean = False);
begin
  aJson.AddPair(aField, TAccessibilityEditProtection.ProtectText(aControl, aText, aMasked and
    not TAccessibilityEditProtection.CanReadMaskedText(aRequestAllowsValue), aAllowSafeText));
end;

function BridgeClassHash(aClass: TClass; aMask: NativeUInt): NativeUInt; inline;
begin
  Result := ((NativeUInt(aClass) shr 4) xor (NativeUInt(aClass) shr 12)) and aMask;
end;

procedure ClearBridgeClassMetaTable;
var
  i: Integer;
begin
  for i := 0 to High(gBridgeClassMetaBuckets) do
  begin
    if gBridgeClassMetaBuckets[i] <> nil then
    begin
      Dispose(gBridgeClassMetaBuckets[i]);
      gBridgeClassMetaBuckets[i] := nil;
    end;
  end;
  gBridgeClassMetaBuckets := nil;
  gBridgeClassMetaCount := 0;
  gBridgeClassMetaMask := 0;
end;

procedure GrowBridgeClassMetaTable;
var
  i: Integer;
  lEntry: PBridgeClassMeta;
  lNewBuckets: TArray<PBridgeClassMeta>;
  lNewCap: Integer;
  lNewMask: NativeUInt;
  lSlot: NativeUInt;
begin
  lNewCap := Length(gBridgeClassMetaBuckets) * 2;
  if lNewCap < 64 then
  begin
    lNewCap := 64;
  end;
  SetLength(lNewBuckets, lNewCap);
  lNewMask := NativeUInt(lNewCap - 1);
  for i := 0 to High(gBridgeClassMetaBuckets) do
  begin
    lEntry := gBridgeClassMetaBuckets[i];
    if lEntry <> nil then
    begin
      lSlot := BridgeClassHash(lEntry.ControlClass, lNewMask);
      while lNewBuckets[lSlot] <> nil do
      begin
        lSlot := (lSlot + 1) and lNewMask;
      end;
      lNewBuckets[lSlot] := lEntry;
    end;
  end;
  gBridgeClassMetaBuckets := lNewBuckets;
  gBridgeClassMetaMask := lNewMask;
end;

function GetBridgeClassMeta(aControl: TControl): PBridgeClassMeta;
var
  lClass: TClass;
  lEntry: PBridgeClassMeta;
  lSlot: NativeUInt;
begin
  lClass := aControl.ClassType;
  if Length(gBridgeClassMetaBuckets) > 0 then
  begin
    lSlot := BridgeClassHash(lClass, gBridgeClassMetaMask);
    while gBridgeClassMetaBuckets[lSlot] <> nil do
    begin
      if gBridgeClassMetaBuckets[lSlot].ControlClass = lClass then
      begin
        Exit(gBridgeClassMetaBuckets[lSlot]);
      end;
      lSlot := (lSlot + 1) and gBridgeClassMetaMask;
    end;
  end;

  if (Length(gBridgeClassMetaBuckets) = 0) or ((gBridgeClassMetaCount + 1) * 4 >= Length(gBridgeClassMetaBuckets) * 3) then
  begin
    GrowBridgeClassMetaTable;
  end;

  lSlot := BridgeClassHash(lClass, gBridgeClassMetaMask);
  while gBridgeClassMetaBuckets[lSlot] <> nil do
  begin
    lSlot := (lSlot + 1) and gBridgeClassMetaMask;
  end;

  New(lEntry);
  lEntry^ := Default(TBridgeClassMeta);
  gBridgeClassMetaBuckets[lSlot] := lEntry;
  Result := lEntry;
  Result.ControlClass := lClass;
  Result.ClassNameText := aControl.ClassName;
  Result.ControlTypeId := NativeUiaControlTypeId(aControl);
  Result.ControlTypeName := NativeUiaControlTypeName(Result.ControlTypeId);
  Result.Flags := [];
  if aControl is TWinControl then
  begin
    Include(Result.Flags, bcfWinControl);
  end;
  if aControl is TCustomForm then
  begin
    Include(Result.Flags, bcfCustomForm);
  end;
  if aControl is TCustomPanel then
  begin
    Include(Result.Flags, bcfCustomPanel);
  end;
  if aControl is TCustomEdit then
  begin
    Include(Result.Flags, bcfCustomEdit);
  end;
  if aControl is TStringGrid then
  begin
    Include(Result.Flags, bcfStringGrid);
  end;
  if aControl is TTabSheet then
  begin
    Include(Result.Flags, bcfTabSheet);
  end;

  if ControlHasDirectCaption(aControl) then
  begin
    Result.CaptionKind := bckDirect;
  end else if ControlHasKnownEmptyCaption(aControl) then
  begin
    Result.CaptionKind := bckEmpty;
  end else begin
    Result.CaptionKind := bckRtti;
  end;

  if (aControl is TCustomEdit) or (aControl is TCustomMemo) or (aControl is TCustomComboBox) then
  begin
    Result.TextKind := btkEdit;
  end else if ControlHasKnownEmptyText(aControl) then
  begin
    Result.TextKind := btkEmpty;
  end else begin
    Result.TextKind := btkRtti;
  end;

  if aControl is TCustomCheckBox then
  begin
    Result.StateKind := bskCheckBox;
  end else if aControl is TRadioButton then
  begin
    Result.StateKind := bskRadioButton;
  end else if aControl is TCustomListBox then
  begin
    Result.StateKind := bskListBox;
  end else if aControl is TCustomComboBox then
  begin
    Result.StateKind := bskComboBox;
  end else if aControl is TPageControl then
  begin
    Result.StateKind := bskPageControl;
  end else begin
    Result.StateKind := bskNone;
  end;

  Inc(gBridgeClassMetaCount);
end;

function ReadMetaCaption(aControl: TControl; aMeta: PBridgeClassMeta): string;
begin
  case aMeta.CaptionKind of
    bckDirect:
      Exit(TAccessibilityText.Clean(TAgentBridgeControlAccess(aControl).Caption));
    bckEmpty:
      Exit('');
  else
    if not aMeta.HasCaptionProp then
    begin
      TAccessibilityDiagnostics.RecordAgentBridgeRttiPropertyLookup;
      aMeta.CaptionProp := GetPropInfo(aControl.ClassInfo, 'Caption');
      aMeta.HasCaptionProp := True;
    end;
    if aMeta.CaptionProp = nil then
    begin
      Exit('');
    end;
    Result := TAccessibilityText.Clean(GetStrProp(aControl, aMeta.CaptionProp));
  end;
end;

function ReadMetaText(aControl: TControl; aMeta: PBridgeClassMeta): string;
begin
  case aMeta.TextKind of
    btkEdit:
      Exit(TAccessibilityEditProtection.ReadEditText(aControl));
    btkEmpty:
      Exit('');
  else
    if not aMeta.HasTextProp then
    begin
      TAccessibilityDiagnostics.RecordAgentBridgeRttiPropertyLookup;
      aMeta.TextProp := GetPropInfo(aControl.ClassInfo, 'Text');
      aMeta.HasTextProp := True;
    end;
    if aMeta.TextProp = nil then
    begin
      Exit('');
    end;
    Result := GetStrProp(aControl, aMeta.TextProp);
  end;
end;

procedure AppendJsonString(aBuilder: TStringBuilder; const aValue: string);
const
  cHexDigits: array[0..15] of Char = '0123456789ABCDEF';
var
  lCh: Char;
  lCode: Word;
  lEnd: PChar;
  lPtr: PChar;
  lRunStart: PChar;
begin
  aBuilder.Append('"');
  if aValue <> '' then
  begin
    lPtr := PChar(aValue);
    lEnd := lPtr + Length(aValue);
    lRunStart := lPtr;
    while lPtr < lEnd do
    begin
      lCh := lPtr^;
      if (lCh = '"') or (lCh = '\') or (Ord(lCh) < 32) then
      begin
        if lPtr > lRunStart then
        begin
          aBuilder.Append(lRunStart, 0, lPtr - lRunStart);
        end;
        case lCh of
          '"':
            aBuilder.Append('\"');
          '\':
            aBuilder.Append('\\');
          #8:
            aBuilder.Append('\b');
          #9:
            aBuilder.Append('\t');
          #10:
            aBuilder.Append('\n');
          #12:
            aBuilder.Append('\f');
          #13:
            aBuilder.Append('\r');
        else
          lCode := Ord(lCh);
          aBuilder.Append('\u00');
          aBuilder.Append(cHexDigits[(lCode shr 4) and $F]);
          aBuilder.Append(cHexDigits[lCode and $F]);
        end;
        Inc(lPtr);
        lRunStart := lPtr;
      end else begin
        Inc(lPtr);
      end;
    end;
    if lPtr > lRunStart then
    begin
      aBuilder.Append(lRunStart, 0, lPtr - lRunStart);
    end;
  end;
  aBuilder.Append('"');
end;

procedure AppendJsonBool(aBuilder: TStringBuilder; aValue: Boolean); inline;
begin
  if aValue then
  begin
    aBuilder.Append('true');
  end else begin
    aBuilder.Append('false');
  end;
end;

procedure AppendJsonRect(aBuilder: TStringBuilder; const aRect: TRect);
begin
  aBuilder.Append('{"left":');
  aBuilder.Append(aRect.Left);
  aBuilder.Append(',"top":');
  aBuilder.Append(aRect.Top);
  aBuilder.Append(',"right":');
  aBuilder.Append(aRect.Right);
  aBuilder.Append(',"bottom":');
  aBuilder.Append(aRect.Bottom);
  aBuilder.Append(',"width":');
  aBuilder.Append(aRect.Right - aRect.Left);
  aBuilder.Append(',"height":');
  aBuilder.Append(aRect.Bottom - aRect.Top);
  aBuilder.Append('}');
end;

procedure AppendControlCaptureJson(aBuilder: TStringBuilder; const aControl: TAgentBridgeControlCapture);
var
  i: Integer;
  j: Integer;
  lHasStateField: Boolean;
begin
  aBuilder.Append('{"ref":');
  AppendJsonString(aBuilder, aControl.Ref);
  if aControl.ParentRef <> '' then
  begin
    aBuilder.Append(',"parentRef":');
    AppendJsonString(aBuilder, aControl.ParentRef);
  end;
  aBuilder.Append(',"depth":');
  aBuilder.Append(aControl.Depth);
  aBuilder.Append(',"name":');
  AppendJsonString(aBuilder, aControl.Name);
  aBuilder.Append(',"className":');
  AppendJsonString(aBuilder, aControl.ClassName);
  aBuilder.Append(',"uiaControlTypeId":');
  aBuilder.Append(aControl.ControlTypeId);
  aBuilder.Append(',"uiaControlType":');
  AppendJsonString(aBuilder, aControl.ControlTypeName);
  aBuilder.Append(',"visible":');
  AppendJsonBool(aBuilder, aControl.Visible);
  aBuilder.Append(',"enabled":');
  AppendJsonBool(aBuilder, aControl.Enabled);
  aBuilder.Append(',"focused":');
  AppendJsonBool(aBuilder, aControl.Focused);
  aBuilder.Append(',"tabStop":');
  AppendJsonBool(aBuilder, aControl.TabStop);
  aBuilder.Append(',"tabOrder":');
  aBuilder.Append(aControl.TabOrder);
  aBuilder.Append(',"handle":');
  aBuilder.Append(aControl.Handle);
  aBuilder.Append(',"screenRect":');
  AppendJsonRect(aBuilder, aControl.ScreenRect);
  aBuilder.Append(',"targetPoints":{"center":{"x":');
  aBuilder.Append(aControl.ScreenRect.Left + ((aControl.ScreenRect.Right - aControl.ScreenRect.Left) div 2));
  aBuilder.Append(',"y":');
  aBuilder.Append(aControl.ScreenRect.Top + ((aControl.ScreenRect.Bottom - aControl.ScreenRect.Top) div 2));
  aBuilder.Append('}}');

  if aControl.HasFullState and not aControl.StateOmitted then
  begin
    if aControl.HasIsPassword then
    begin
      aBuilder.Append(',"isPassword":');
      AppendJsonBool(aBuilder, aControl.IsPassword);
    end;
    aBuilder.Append(',"caption":');
    AppendJsonString(aBuilder, aControl.Caption);
    aBuilder.Append(',"value":');
    AppendJsonString(aBuilder, aControl.Value);
    aBuilder.Append(',"hint":');
    AppendJsonString(aBuilder, aControl.Hint);
    aBuilder.Append(',"accessibleName":');
    AppendJsonString(aBuilder, aControl.AccessibleName);
    aBuilder.Append(',"helpText":');
    AppendJsonString(aBuilder, aControl.HelpText);
    aBuilder.Append(',"state":{');
    lHasStateField := False;
    case aControl.StateKind of
      bskCheckBox:
        begin
          aBuilder.Append('"checked":');
          AppendJsonBool(aBuilder, aControl.StateChecked);
          aBuilder.Append(',"toggleState":');
          AppendJsonString(aBuilder, aControl.StateToggleName);
          lHasStateField := True;
        end;
      bskRadioButton:
        begin
          aBuilder.Append('"selected":');
          AppendJsonBool(aBuilder, aControl.StateSelected);
          lHasStateField := True;
        end;
      bskListBox, bskComboBox:
        begin
          aBuilder.Append('"itemCount":');
          aBuilder.Append(aControl.StateItemCount);
          aBuilder.Append(',"itemIndex":');
          aBuilder.Append(aControl.StateItemIndex);
          aBuilder.Append(',"selectedText":');
          AppendJsonString(aBuilder, aControl.StateSelectedText);
          lHasStateField := True;
        end;
      bskPageControl:
        begin
          aBuilder.Append('"activePageIndex":');
          aBuilder.Append(aControl.StateActivePageIndex);
          aBuilder.Append(',"activePageName":');
          AppendJsonString(aBuilder, aControl.StateActivePageName);
          aBuilder.Append(',"activePageCaption":');
          AppendJsonString(aBuilder, aControl.StateActivePageCaption);
          lHasStateField := True;
        end;
    end;
    if aControl.HasGridSnapshot then
    begin
      if lHasStateField then
      begin
        aBuilder.Append(',');
      end;
      aBuilder.Append('"columns":[');
      for i := 0 to High(aControl.GridSnapshot.Columns) do
      begin
        if i > 0 then
        begin
          aBuilder.Append(',');
        end;
        AppendJsonString(aBuilder, aControl.GridSnapshot.Columns[i]);
      end;
      aBuilder.Append('],"rows":[');
      for i := 0 to High(aControl.GridSnapshot.Rows) do
      begin
        if i > 0 then
        begin
          aBuilder.Append(',');
        end;
        aBuilder.Append('[');
        for j := 0 to High(aControl.GridSnapshot.Rows[i]) do
        begin
          if j > 0 then
          begin
            aBuilder.Append(',');
          end;
          AppendJsonString(aBuilder, aControl.GridSnapshot.Rows[i][j]);
        end;
        aBuilder.Append(']');
      end;
      aBuilder.Append('],"currentRow":');
      aBuilder.Append(aControl.GridSnapshot.CurrentRow);
    end;
    aBuilder.Append('}');
  end;

  if aControl.HasGuide then
  begin
    aBuilder.Append(',"guide":');
    AppendJsonString(aBuilder, aControl.Guide);
  end;
  aBuilder.Append('}');
end;

procedure AppendProviderNodeCaptureJson(aBuilder: TStringBuilder; const aNodes: TArray<TAgentBridgeProviderNodeCapture>;
  aIndex: Integer);
var
  i: Integer;
  lNode: ^TAgentBridgeProviderNodeCapture;
begin
  lNode := @aNodes[aIndex];
  aBuilder.Append('{"depth":');
  aBuilder.Append(lNode.Depth);
  aBuilder.Append(',"screenRect":');
  AppendJsonRect(aBuilder, lNode.ScreenRect);
  aBuilder.Append(',"uiaControlTypeId":');
  aBuilder.Append(lNode.ControlTypeId);
  aBuilder.Append(',"uiaControlType":');
  AppendJsonString(aBuilder, lNode.ControlTypeName);
  aBuilder.Append(',"handle":');
  aBuilder.Append(lNode.Handle);
  if lNode.HasFullDetail then
  begin
    aBuilder.Append(',"name":');
    AppendJsonString(aBuilder, lNode.Name);
    aBuilder.Append(',"automationId":');
    AppendJsonString(aBuilder, lNode.AutomationId);
    aBuilder.Append(',"className":');
    AppendJsonString(aBuilder, lNode.ClassName);
    aBuilder.Append(',"frameworkId":');
    AppendJsonString(aBuilder, lNode.FrameworkId);
    aBuilder.Append(',"helpText":');
    AppendJsonString(aBuilder, lNode.HelpText);
    if lNode.HasIsPassword then
    begin
      aBuilder.Append(',"isPassword":');
      AppendJsonBool(aBuilder, lNode.IsPassword);
    end;
    aBuilder.Append(',"value":');
    AppendJsonString(aBuilder, lNode.Value);
    if lNode.HasVclInfo then
    begin
      aBuilder.Append(',"vclName":');
      AppendJsonString(aBuilder, lNode.VclName);
      aBuilder.Append(',"vclClassName":');
      AppendJsonString(aBuilder, lNode.VclClassName);
    end;
  end;
  aBuilder.Append(',"children":[');
  for i := 0 to High(lNode.ChildIndices) do
  begin
    if i > 0 then
    begin
      aBuilder.Append(',');
    end;
    AppendProviderNodeCaptureJson(aBuilder, aNodes, lNode.ChildIndices[i]);
  end;
  aBuilder.Append('],"childCount":');
  aBuilder.Append(lNode.ChildCount);
  aBuilder.Append(',"childrenTruncated":');
  AppendJsonBool(aBuilder, lNode.ChildrenTruncated);
  if lNode.DepthTruncated then
  begin
    aBuilder.Append(',"depthTruncated":true');
  end;
  aBuilder.Append('}');
end;

function TAgentBridgePreparedResponse.EstimatedCapacity: Integer;
begin
  Result := 1024;
end;

function TAgentBridgeFormMapPayload.EstimatedCapacity: Integer;
begin
  if Detail = abmdFull then
  begin
    Result := 1024 + (ControlCount + 1) * 448;
  end else begin
    Result := 1024 + (ControlCount + 1) * 288;
  end;
end;

procedure TAgentBridgeFormMapPayload.WriteBody(aBuilder: TStringBuilder);
var
  i: Integer;
begin
  aBuilder.Append('"ok":true,"cmd":"form.map","protocolVersion":');
  aBuilder.Append(cAgentBridgeProtocolVersion);
  aBuilder.Append(',"includeAccessibility":');
  AppendJsonBool(aBuilder, IncludeAccessibility);
  aBuilder.Append(',"visibleOnly":');
  AppendJsonBool(aBuilder, VisibleOnly);
  aBuilder.Append(',"detail":');
  AppendJsonString(aBuilder, MapDetailName(Detail));
  aBuilder.Append(',"snapshotId":');
  aBuilder.Append(SnapshotId);
  aBuilder.Append(',"refModel":"snapshot","maxDepth":');
  aBuilder.Append(MaxDepth);
  aBuilder.Append(',"maxChildren":');
  aBuilder.Append(MaxChildren);
  aBuilder.Append(',"maxControls":');
  aBuilder.Append(MaxControls);
  aBuilder.Append(',"controlCount":');
  aBuilder.Append(ControlCount);
  aBuilder.Append(',"depthTruncated":');
  AppendJsonBool(aBuilder, DepthTruncated);
  aBuilder.Append(',"childrenTruncated":');
  AppendJsonBool(aBuilder, ChildrenTruncated);
  aBuilder.Append(',"controlsTruncated":');
  AppendJsonBool(aBuilder, ControlsTruncated);
  aBuilder.Append(',"form":');
  AppendControlCaptureJson(aBuilder, Root);
  aBuilder.Append(',"controls":[');
  for i := 0 to Pred(ControlCount) do
  begin
    if i > 0 then
    begin
      aBuilder.Append(',');
    end;
    AppendControlCaptureJson(aBuilder, Controls[i]);
  end;
  aBuilder.Append(']');
end;

function TAgentBridgeControlInfoPayload.EstimatedCapacity: Integer;
begin
  Result := 1024;
end;

procedure TAgentBridgeControlInfoPayload.WriteBody(aBuilder: TStringBuilder);
begin
  aBuilder.Append('"ok":true,"cmd":"control.info","protocolVersion":');
  aBuilder.Append(cAgentBridgeProtocolVersion);
  aBuilder.Append(',"includeAccessibility":');
  AppendJsonBool(aBuilder, IncludeAccessibility);
  aBuilder.Append(',"detail":');
  AppendJsonString(aBuilder, MapDetailName(Detail));
  aBuilder.Append(',"snapshotId":');
  aBuilder.Append(SnapshotId);
  aBuilder.Append(',"control":');
  AppendControlCaptureJson(aBuilder, Control);
end;

function TAgentBridgeProviderMapPayload.EstimatedCapacity: Integer;
begin
  if Detail = abmdFull then
  begin
    Result := 1024 + NodeCount * 384;
  end else begin
    Result := 1024 + NodeCount * 224;
  end;
end;

procedure TAgentBridgeProviderMapPayload.WriteBody(aBuilder: TStringBuilder);
begin
  aBuilder.Append('"ok":true,"cmd":"provider.map","protocolVersion":');
  aBuilder.Append(cAgentBridgeProtocolVersion);
  aBuilder.Append(',"source":"maxlogic-provider","providerTreeSource":');
  AppendJsonString(aBuilder, ProviderTreeSource);
  aBuilder.Append(',"detail":');
  AppendJsonString(aBuilder, MapDetailName(Detail));
  aBuilder.Append(',"maxDepth":');
  aBuilder.Append(MaxDepth);
  aBuilder.Append(',"maxChildren":');
  aBuilder.Append(MaxChildren);
  aBuilder.Append(',"nodeCount":');
  aBuilder.Append(NodeCount);
  aBuilder.Append(',"root":');
  if NodeCount > 0 then
  begin
    AppendProviderNodeCaptureJson(aBuilder, Nodes, 0);
  end else begin
    aBuilder.Append('null');
  end;
end;

function CaptureProviderNode(const aProvider: IRawElementProviderSimple; aDepth: Integer; aMaxDepth: Integer;
  aMaxChildren: Integer; aDetail: TAccessibilityAgentBridgeMapDetail; var aNodes: TArray<TAgentBridgeProviderNodeCapture>;
  var aNodeCount: Integer; aIncludeMaskedText: Boolean = False): Integer;
var
  i: Integer;
  lChild: IRawElementProviderSimple;
  lChildAccess: IAccessibilityProviderChildAccess;
  lChildCount: Integer;
  lChildIndex: Integer;
  lChildIndices: TArray<Integer>;
  lChildSlot: Integer;
  lControl: TControl;
  lControlTypeId: Integer;
  lDirectAccess: IAccessibilityProviderDirectAccess;
  lGeometryAccess: IAccessibilityProviderGeometryAccess;
  lGridCell: IAccessibilityGridCellText;
  lHwnd: HWND;
  lIsPassword: Boolean;
  lLeft: Integer;
  lLimit: Integer;
  lName: string;
  lNode: TAgentBridgeProviderNodeCapture;
  lRect: UiaRect;
  lText: string;
  lTop: Integer;
  lVclInfo: IAccessibilityVclControlProviderInfo;
begin
  Result := aNodeCount;
  Inc(aNodeCount);
  if aNodeCount > Length(aNodes) then
  begin
    if Length(aNodes) = 0 then
    begin
      SetLength(aNodes, 64);
    end else begin
      SetLength(aNodes, Length(aNodes) * 2);
    end;
  end;

  lNode := Default(TAgentBridgeProviderNodeCapture);
  lNode.Depth := aDepth;
  lNode.HasFullDetail := aDetail = abmdFull;

  Supports(aProvider, IAccessibilityProviderDirectAccess, lDirectAccess);
  Supports(aProvider, IAccessibilityProviderGeometryAccess, lGeometryAccess);
  if aDetail = abmdFull then
  begin
    Supports(aProvider, IAccessibilityVclControlProviderInfo, lVclInfo);
  end;

  if TryProviderBoundingRectangle(aProvider, lGeometryAccess, lRect) then
  begin
    lLeft := Round(lRect.Left);
    lTop := Round(lRect.Top);
    lNode.ScreenRect := Rect(lLeft, lTop, lLeft + Round(lRect.Width), lTop + Round(lRect.Height));
  end else begin
    lNode.ScreenRect := Rect(0, 0, 0, 0);
  end;

  if TryProviderIntegerProperty(aProvider, lDirectAccess, UIA_ControlTypePropertyId, lControlTypeId) then
  begin
    lNode.ControlTypeId := lControlTypeId;
    lNode.ControlTypeName := NativeUiaControlTypeName(lControlTypeId);
  end else begin
    lNode.ControlTypeId := UIA_CustomControlTypeId;
    lNode.ControlTypeName := NativeUiaControlTypeName(UIA_CustomControlTypeId);
  end;

  if TryProviderNativeWindowHandle(lDirectAccess, lHwnd) then
  begin
    lNode.Handle := UInt64(NativeUInt(lHwnd)); //PALOFF WARN63 explicit handle-width conversion
  end else begin
    lNode.Handle := 0;
  end;

  if aDetail = abmdFull then
  begin
    // A grid description can change the cell policy. Read the Name before sampling that policy.
    TryProviderStringProperty(aProvider, lDirectAccess, UIA_NamePropertyId, lName);
    lControl := nil;
    if lVclInfo <> nil then
    begin
      lControl := lVclInfo.Control;
    end;
    lIsPassword := Supports(aProvider, IAccessibilityGridCellText, lGridCell) and lGridCell.HasMaskedCellValue;
    if not lIsPassword then
    begin
      lGridCell := nil;
      lIsPassword := TAccessibilityEditProtection.IsMasked(lControl);
    end;
    if lGridCell <> nil then
    begin
      lNode.Name := TAccessibilityEditProtection.ProtectText(nil, lName,
        lIsPassword and not TAccessibilityEditProtection.ProcessAllowsReadback, False);
    end else begin
      lNode.Name := TAccessibilityEditProtection.ProtectText(lControl, lName,
        lIsPassword and not TAccessibilityEditProtection.ProcessAllowsReadback, True);
    end;

    TryProviderStringProperty(aProvider, lDirectAccess, UIA_AutomationIdPropertyId, lNode.AutomationId);
    TryProviderStringProperty(aProvider, lDirectAccess, UIA_ClassNamePropertyId, lNode.ClassName);
    TryProviderStringProperty(aProvider, lDirectAccess, UIA_FrameworkIdPropertyId, lNode.FrameworkId);
    if TryProviderStringProperty(aProvider, lDirectAccess, UIA_HelpTextPropertyId, lText) then
    begin
      lNode.HelpText := TAccessibilityEditProtection.ProtectText(lControl, lText,
        lIsPassword and not TAccessibilityEditProtection.ProcessAllowsReadback, True);
    end;

    if lIsPassword or (lControl is TCustomEdit) then
    begin
      lNode.HasIsPassword := True;
      lNode.IsPassword := lIsPassword;
    end;
    if lIsPassword then
    begin
      lText := '';
      if aIncludeMaskedText or TAccessibilityEditProtection.ProcessAllowsReadback then
      begin
        if lGridCell <> nil then
        begin
          lText := lGridCell.ReadCellText(aIncludeMaskedText);
        end else begin
          lText := TAccessibilityEditProtection.ReadMaskedEditText(lControl);
        end;
      end;
    end else if not TryProviderValueText(lDirectAccess, lText) then
    begin
      lText := '';
    end;
    lNode.Value := TAccessibilityEditProtection.ProtectText(lControl, lText,
      lIsPassword and not TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText), False);

    if lControl <> nil then
    begin
      lNode.HasVclInfo := True;
      lNode.VclName := lControl.Name;
      lNode.VclClassName := lControl.ClassName;
    end;
  end;

  if aDepth >= aMaxDepth then
  begin
    lNode.ChildCount := 0;
    lNode.ChildrenTruncated := False;
    lNode.DepthTruncated := True;
    aNodes[Result] := lNode;
    Exit;
  end;

  if not Supports(aProvider, IAccessibilityProviderChildAccess, lChildAccess) or
    (lChildAccess.DirectChildCount(lChildCount) <> S_OK) then
  begin
    lNode.ChildCount := 0;
    lNode.ChildrenTruncated := False;
    aNodes[Result] := lNode;
    Exit;
  end;

  lNode.ChildCount := lChildCount;
  lNode.ChildrenTruncated := lChildCount > aMaxChildren;
  aNodes[Result] := lNode;

  lLimit := lChildCount;
  if lLimit > aMaxChildren then
  begin
    lLimit := aMaxChildren;
  end;
  if lLimit > 0 then
  begin
    SetLength(lChildIndices, lLimit);
    lChildSlot := 0;
    for i := 0 to Pred(lLimit) do
    begin
      if (lChildAccess.DirectChildAt(i, lChild) = S_OK) and (lChild <> nil) then
      begin
        lChildIndex := CaptureProviderNode(lChild, Succ(aDepth), aMaxDepth, aMaxChildren, aDetail, aNodes, aNodeCount,
          aIncludeMaskedText);
        lChildIndices[lChildSlot] := lChildIndex;
        Inc(lChildSlot);
      end;
    end;
    if lChildSlot <> lLimit then
    begin
      SetLength(lChildIndices, lChildSlot);
    end;
    aNodes[Result].ChildIndices := lChildIndices;
  end;
end;

class function TAccessibilityAgentBridgeInternals.SerializeProviderNode(const aProvider: IRawElementProviderSimple;
  aFullDetail: Boolean; aMaxDepth: Integer; aMaxChildren: Integer): string;
var
  lBuilder: TStringBuilder;
  lDetail: TAccessibilityAgentBridgeMapDetail;
  lNodeCount: Integer; //PALOFF WARN5 recursion updates the shared count
  lNodes: TArray<TAgentBridgeProviderNodeCapture>;
begin
  if aFullDetail then
  begin
    lDetail := abmdFull;
  end else begin
    lDetail := abmdGeometry;
  end;

  lNodeCount := 0;
  CaptureProviderNode(aProvider, 0, aMaxDepth, aMaxChildren, lDetail, lNodes, lNodeCount);
  lBuilder := TStringBuilder.Create(512 + lNodeCount * 256);
  try
    AppendProviderNodeCaptureJson(lBuilder, lNodes, 0);
    Result := lBuilder.ToString;
  finally
    lBuilder.Free;
  end;
end;

function CheckBoxStateName(aState: Integer; aChecked: Boolean): string;
begin
  case aState of
    1:
      Result := 'on';
    2:
      Result := 'indeterminate';
  else
    if aChecked then
    begin
      Result := 'on';
    end else begin
      Result := 'off';
    end;
  end;
end;

procedure AddNativeControlState(aJson: TJSONObject; aControl: TControl; aRttiCache: TAgentBridgeRttiPropertyCache;
  aIsPassword: Boolean);
var
  lChecked: Boolean;
  lCheckBox: TCustomCheckBox;
  lComboBox: TCustomComboBox;
  lListBox: TCustomListBox;
  lPageControl: TPageControl;
  lRadioButton: TRadioButton;
  lItemCount: Integer;
  lItemIndex: Integer;
  lSelected: Boolean;
  lState: TJSONObject;
  lStateValue: Integer;
  lText: string;
begin
  lState := TJSONObject.Create;
  // Attach first: aJson then owns the state object if a property read below raises.
  aJson.AddPair('state', lState);
  if aControl is TCustomCheckBox then
  begin
    lCheckBox := TCustomCheckBox(aControl);
    TryReadBooleanProperty(lCheckBox, 'Checked', lChecked, aRttiCache);
    if not TryReadOrdinalProperty(lCheckBox, 'State', lStateValue, aRttiCache) then
    begin
      lStateValue := -1;
    end;

    AddBool(lState, 'checked', lChecked);
    lState.AddPair('toggleState', CheckBoxStateName(lStateValue, lChecked));
  end else if aControl is TRadioButton then
  begin
    lRadioButton := TRadioButton(aControl);
    TryReadBooleanProperty(lRadioButton, 'Checked', lSelected, aRttiCache);
    AddBool(lState, 'selected', lSelected);
  end else if aControl is TCustomListBox then
  begin
    lListBox := aControl as TCustomListBox;
    lItemCount := 0;
    lItemIndex := -1;
    if lListBox.HandleAllocated then
    begin
      lItemCount := lListBox.Items.Count;
      lItemIndex := lListBox.ItemIndex;
      if (not aIsPassword or TAccessibilityEditProtection.ProcessAllowsReadback) and
        (lItemIndex >= 0) and (lItemIndex < lItemCount) then
      begin
        lText := TAccessibilityText.Clean(lListBox.Items[lItemIndex]);
      end;
    end;
    AddInt(lState, 'itemCount', lItemCount);
    AddInt(lState, 'itemIndex', lItemIndex);
    AddBridgeControlText(lState, 'selectedText', lText, aControl, aIsPassword);
  end else if aControl is TCustomComboBox then
  begin
    lComboBox := TCustomComboBox(aControl);
    lItemCount := 0;
    lItemIndex := -1;
    if lComboBox.HandleAllocated then
    begin
      lItemCount := lComboBox.Items.Count;
      lItemIndex := lComboBox.ItemIndex;
    end;
    AddInt(lState, 'itemCount', lItemCount);
    AddInt(lState, 'itemIndex', lItemIndex);
    if not aIsPassword or TAccessibilityEditProtection.ProcessAllowsReadback then
    begin
      if (lItemIndex >= 0) and (lItemIndex < lItemCount) then
      begin
        lText := TAccessibilityText.Clean(lComboBox.Items[lItemIndex]);
      end else begin
        lText := TAccessibilityText.Clean(ReadStringProperty(lComboBox, 'Text', aRttiCache));
      end;
    end;
    AddBridgeControlText(lState, 'selectedText', lText, aControl, aIsPassword);
  end else if aControl is TPageControl then
  begin
    lPageControl := aControl as TPageControl;
    AddInt(lState, 'activePageIndex', lPageControl.ActivePageIndex);
    if lPageControl.ActivePage <> nil then
    begin
      lState.AddPair('activePageName', lPageControl.ActivePage.Name);
      AddBridgeControlText(lState, 'activePageCaption', TAccessibilityText.Clean(lPageControl.ActivePage.Caption),
        lPageControl.ActivePage, aIsPassword or TAccessibilityEditProtection.IsMasked(lPageControl.ActivePage));
    end else begin
      lState.AddPair('activePageName', '');
      lState.AddPair('activePageCaption', '');
    end;
  end;
end;

function BridgeState: TAccessibilityAgentBridgeState;
begin
  if gBridgeState = nil then
  begin
    gBridgeState := TAccessibilityAgentBridgeState.Create;
  end;
  Result := gBridgeState;
end;

function SnapshotRegisteredGridReaders: TArray<TAgentBridgeGridReader>;
begin
  Result := nil;
  if (gGridReaderCount = 0) or (gCommandsLock = nil) then
  begin
    Exit;
  end;
  System.TMonitor.Enter(gCommandsLock);
  try
    if (gGridReaders <> nil) and (gGridReaders.Count > 0) then
    begin
      Result := gGridReaders.ToArray;
    end;
  finally
    System.TMonitor.Exit(gCommandsLock);
  end;
end;

function TryReadGridSnapshotWithReaders(aControl: TControl; aIncludeMaskedText: Boolean;
  const aReaders: TArray<TAgentBridgeGridReader>; out aSnapshot: TAgentBridgeGridSnapshot): Boolean;
var
  i: Integer;
begin
  Result := False;
  aSnapshot := Default(TAgentBridgeGridSnapshot);
  if (aControl = nil) or (Length(aReaders) = 0) then
  begin
    Exit;
  end;

  for i := 0 to High(aReaders) do
  begin
    if Assigned(aReaders[i]) and aReaders[i](aControl, aIncludeMaskedText, aSnapshot) then
    begin
      Exit(True);
    end;
  end;
end;

function TAccessibilityAgentBridgeState.BuildControlInfoPrepared(aControl: TControl; aIncludeAccessibility: Boolean;
  aDetail: TAccessibilityAgentBridgeMapDetail; aIncludeMaskedText: Boolean): TAgentBridgeControlInfoPayload;
var
  lFocusedHandle: HWND;
  lForm: TCustomForm;
  lGridReaders: TArray<TAgentBridgeGridReader>;
  lIncludeAccessibility: Boolean;
  lRect: TRect;
  lSingleNode: IAccessibilityScanNode;
begin
  lSingleNode := nil;
  lIncludeAccessibility := aIncludeAccessibility and (aDetail = abmdFull);
  if lIncludeAccessibility then
  begin
    if aControl is TCustomForm then
    begin
      lForm := TCustomForm(aControl);
    end else begin
      lForm := GetParentForm(aControl, False);
    end;

    if lForm <> nil then
    begin
      lSingleNode := TAccessibilityScannerInternals.ScanSingleControl(lForm, aControl);
    end else begin
      lIncludeAccessibility := False;
    end;
  end;

  lRect := ControlScreenRectFromSnapshot(aControl);
  TAccessibilityDiagnostics.RecordAgentBridgeFocusProbe;
  lFocusedHandle := GetFocus;
  if aDetail = abmdFull then
  begin
    lGridReaders := SnapshotRegisteredGridReaders;
  end;

  Result := TAgentBridgeControlInfoPayload.Create;
  try
    Result.IncludeAccessibility := lIncludeAccessibility;
    Result.Detail := aDetail;
    Result.SnapshotId := fSnapshotId;
    CaptureControlRecord(aControl, '', 0, lRect, nil, lSingleNode, aDetail, lFocusedHandle, lGridReaders,
      aIncludeMaskedText, Result.Control);
  except
    Result.Free;
    raise;
  end;
end;

function TAccessibilityAgentBridgeState.BuildControlsInfo(aRefs: TJSONArray; aIncludeAccessibility: Boolean;
  aDetail: TAccessibilityAgentBridgeMapDetail; aIncludeMaskedText: Boolean): TJSONObject;
var
  i: Integer;
  lControl: TControl;
  lControls: TJSONArray;
  lForm: TCustomForm;
  lFocusedHandle: HWND;
  lIgnoredRef: string;
  lIncludeAccessibility: Boolean;
  lRect: TRect;
  lRef: string;
  lResolvedControls: TList<TControl>;
  lResponse: TJSONObject;
  lRttiCache: TAgentBridgeRttiPropertyCache;
  lTree: IAccessibilityScanTree;
begin
  if (aRefs = nil) or (aRefs.Count = 0) then
  begin
    Exit(Failure('invalid_request', 'controls.info requires at least one ref.'));
  end;

  lResolvedControls := TList<TControl>.Create;
  try
    for i := 0 to Pred(aRefs.Count) do
    begin
      lRef := aRefs.Items[i].Value;
      if (lRef = '') or (not fControlsByRef.TryGetValue(lRef, lControl)) or (lControl = nil) or
        (csDestroying in lControl.ComponentState) then
      begin
        Exit(Failure('stale_ref', 'Control ref is unknown or no longer alive: ' + lRef));
      end;
      lResolvedControls.Add(lControl);
    end;

    lRttiCache := TAgentBridgeRttiPropertyCache.Create;
    try
      lTree := nil;
      lIncludeAccessibility := aIncludeAccessibility and (aDetail = abmdFull);
      if lIncludeAccessibility then
      begin
        lForm := fForm;
        if lForm = nil then
        begin
          lControl := lResolvedControls[0];
          if lControl is TCustomForm then
          begin
            lForm := TCustomForm(lControl);
          end else begin
            lForm := GetParentForm(lControl, False);
          end;
        end;

        if lForm <> nil then
        begin
          lTree := TAccessibilityScanner.ScanForm(lForm);
        end else begin
          lIncludeAccessibility := False;
        end;
      end;

      TAccessibilityDiagnostics.RecordAgentBridgeFocusProbe;
      lFocusedHandle := GetFocus;
      lControls := TJSONArray.Create;
      try
        for i := 0 to Pred(lResolvedControls.Count) do
        begin
          lControl := lResolvedControls[i];
          lRect := ControlScreenRectFromSnapshot(lControl);
          lControls.AddElement(ControlJson(lControl, '', 0, lRect, lTree, aDetail, lFocusedHandle, lRttiCache,
            lIgnoredRef, aIncludeMaskedText));
        end;
      except
        lControls.Free;
        raise;
      end;

      lResponse := TJSONObject.Create;
      AddBool(lResponse, 'ok', True);
      lResponse.AddPair('cmd', 'controls.info');
      AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
      AddBool(lResponse, 'includeAccessibility', lIncludeAccessibility);
      lResponse.AddPair('detail', MapDetailName(aDetail));
      AddUInt(lResponse, 'snapshotId', fSnapshotId);
      lResponse.AddPair('controls', lControls);
      Result := lResponse;
    finally
      lRttiCache.Free;
    end;
  finally
    lResolvedControls.Free;
  end;
end;

constructor TAccessibilityAgentBridgeState.Create;
begin
  inherited Create(nil);
  fControlsByRef := TDictionary<string, TControl>.Create;
  fOperations := TDictionary<string, TAgentBridgeOperation>.Create;
  fOperations.OnValueNotify := OperationValueNotify;
  fObservedControls := TList<TComponent>.Create;
  fRefsByControl := TDictionary<TControl, string>.Create;
  fScreenRectsByControl := TDictionary<TControl, TRect>.Create;
  fSnapshotRefPrefix := '@s0a';
end;

destructor TAccessibilityAgentBridgeState.Destroy;
begin
  CancelPendingOperations('bridge_shutdown', 'The agent bridge stopped before the queued invoke ran.');
  fOperations.Free;
  ClearSnapshot;
  fScreenRectsByControl.Free;
  fRefsByControl.Free;
  fObservedControls.Free;
  fControlsByRef.Free;
  inherited Destroy;
end;

procedure TAccessibilityAgentBridgeState.CancelPendingOperations(const aErrorCode: string;
  const aErrorMessage: string);
var
  lOperation: TAgentBridgeOperation;
begin
  TThread.RemoveQueuedEvents(nil, RunQueuedOperation);
  for lOperation in fOperations.Values do
  begin
    if lOperation.Status = abosQueued then
    begin
      lOperation.MarkFailed(aErrorCode, aErrorMessage);
    end;
  end;
end;

procedure TAccessibilityAgentBridgeState.CaptureControlRecord(aControl: TControl; const aParentRef: string;
  aDepth: Integer; const aScreenRect: TRect; const aTree: IAccessibilityScanTree;
  const aSingleNode: IAccessibilityScanNode; aDetail: TAccessibilityAgentBridgeMapDetail; aFocusedHandle: HWND;
  const aGridReaders: TArray<TAgentBridgeGridReader>; aIncludeMaskedText: Boolean;
  out aCapture: TAgentBridgeControlCapture);
var
  lAccessibleName: string;
  lCaption: string;
  lCellIsPassword: Boolean;
  lCheckBox: TCustomCheckBox;
  lComboBox: TCustomComboBox;
  lGrid: TStringGrid;
  lGridRow: Integer;
  lIsPassword: Boolean;
  lListBox: TCustomListBox;
  lMeta: PBridgeClassMeta;
  lNode: IAccessibilityScanNode;
  lPageControl: TPageControl;
  lProcessAllowsReadback: Boolean;
  lProtectValue: Boolean;
  lRadioButton: TRadioButton;
  lStoredCol: Integer;
  lText: string;
  lValue: string;
  lWindowHandle: HWND;
begin
  aCapture := Default(TAgentBridgeControlCapture);
  aCapture.Ref := RegisterControl(aControl);
  fScreenRectsByControl.AddOrSetValue(aControl, aScreenRect);
  aCapture.ParentRef := aParentRef;
  aCapture.Depth := aDepth;

  lMeta := GetBridgeClassMeta(aControl);
  aCapture.Name := aControl.Name;
  aCapture.ClassName := lMeta.ClassNameText;
  aCapture.ControlTypeId := lMeta.ControlTypeId;
  aCapture.ControlTypeName := lMeta.ControlTypeName;
  aCapture.Visible := aControl.Visible;
  aCapture.Enabled := aControl.Enabled;

  lWindowHandle := 0;
  if bcfWinControl in lMeta.Flags then
  begin
    if TWinControl(aControl).HandleAllocated then
    begin
      lWindowHandle := TAgentBridgeWinControlAccess(aControl).WindowHandle;
    end;
    aCapture.Focused := (lWindowHandle <> 0) and (lWindowHandle = aFocusedHandle);
    aCapture.TabStop := TWinControl(aControl).TabStop;
    aCapture.TabOrder := TWinControl(aControl).TabOrder;
    aCapture.Handle := UInt64(NativeUInt(lWindowHandle)); //PALOFF WARN63 explicit handle-width conversion
  end else begin
    aCapture.TabOrder := -1;
  end;
  aCapture.ScreenRect := aScreenRect;

  if aDetail <> abmdFull then
  begin
    Exit;
  end;

  aCapture.HasFullState := True;
  if aSingleNode <> nil then
  begin
    lNode := aSingleNode;
  end else if aTree <> nil then
  begin
    lNode := aTree.FindNode(aControl);
  end else begin
    lNode := nil;
  end;

  lIsPassword := TAccessibilityEditProtection.ReadMaskAndName(aControl, lNode, lAccessibleName);
  lCellIsPassword := False;
  lGrid := nil;
  lGridRow := 0;
  lStoredCol := 0;
  if bcfStringGrid in lMeta.Flags then
  begin
    lGrid := TStringGrid(aControl);
    if TAccessibilityGridText.IsTmsGrid(lGrid) and not TAccessibilityGridText.UsesTmsMaskPolicy(lGrid) then
    begin
      lGrid := nil;
    end else begin
      lGridRow := lGrid.Row;
      lStoredCol := TAccessibilityGridText.StorageColumn(lGrid, lGrid.Col);
      lCellIsPassword := TAccessibilityGridText.CellIsMasked(lGrid, lStoredCol, lGridRow);
      if not fRefsByControl.ContainsKey(aControl) then
      begin
        aCapture.StateOmitted := True;
        Exit;
      end;
    end;
  end else if (Length(aGridReaders) > 0) and
    TryReadGridSnapshotWithReaders(aControl, aIncludeMaskedText, aGridReaders, aCapture.GridSnapshot) then
  begin
    aCapture.HasGridSnapshot := True;
    lCellIsPassword := aCapture.GridSnapshot.HasMaskedCells;
  end;

  if lIsPassword or lCellIsPassword or (bcfCustomEdit in lMeta.Flags) then
  begin
    aCapture.HasIsPassword := True;
    aCapture.IsPassword := lIsPassword or lCellIsPassword;
  end;

  lProcessAllowsReadback := TAccessibilityEditProtection.ProcessAllowsReadback;
  lCaption := '';
  if not lIsPassword or lProcessAllowsReadback then
  begin
    lCaption := ReadMetaCaption(aControl, lMeta);
  end;
  aCapture.Caption := TAccessibilityEditProtection.ProtectText(aControl, lCaption,
    lIsPassword and not lProcessAllowsReadback, False);

  if aCapture.HasGridSnapshot then
  begin
    aCapture.Value := aCapture.GridSnapshot.TabText;
  end else begin
    lValue := '';
    if lGrid <> nil then
    begin
      if (not lCellIsPassword or TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText)) and
        (lStoredCol >= 0) and (lStoredCol < lGrid.ColCount) and (lGridRow >= 0) and (lGridRow < lGrid.RowCount) then
      begin
        lValue := lGrid.Cells[lStoredCol, lGridRow];
      end;
    end else if not lIsPassword then
    begin
      lValue := ReadMetaText(aControl, lMeta);
    end else if TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText) then
    begin
      lValue := TAccessibilityEditProtection.ReadMaskedEditText(aControl);
    end;
    lProtectValue := (lIsPassword or lCellIsPassword) and
      not TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText);
    aCapture.Value := TAccessibilityEditProtection.ProtectText(aControl, lValue, lProtectValue, False);
  end;

  aCapture.Hint := TAccessibilityEditProtection.ProtectText(aControl, TAccessibilityText.Clean(aControl.Hint),
    lIsPassword and not lProcessAllowsReadback, True);
  aCapture.AccessibleName := TAccessibilityEditProtection.ProtectText(aControl, lAccessibleName,
    lIsPassword and not lProcessAllowsReadback, True);
  if lNode <> nil then
  begin
    aCapture.HelpText := TAccessibilityEditProtection.ProtectText(aControl, lNode.HelpText,
      lIsPassword and not lProcessAllowsReadback, True);
  end;

  aCapture.StateKind := lMeta.StateKind;
  case lMeta.StateKind of
    bskCheckBox:
      begin
        lCheckBox := TCustomCheckBox(aControl);
        aCapture.StateChecked := TAgentBridgeCheckBoxAccess(lCheckBox).Checked;
        aCapture.StateToggleName := CheckBoxStateName(Ord(TAgentBridgeCheckBoxAccess(lCheckBox).State),
          aCapture.StateChecked);
      end;
    bskRadioButton:
      begin
        lRadioButton := TRadioButton(aControl);
        aCapture.StateSelected := lRadioButton.Checked;
      end;
    bskListBox:
      begin
        lListBox := TCustomListBox(aControl);
        aCapture.StateItemCount := 0;
        aCapture.StateItemIndex := -1;
        lText := '';
        if lListBox.HandleAllocated then
        begin
          aCapture.StateItemCount := lListBox.Items.Count;
          aCapture.StateItemIndex := lListBox.ItemIndex;
          if (not lIsPassword or lProcessAllowsReadback) and
            (aCapture.StateItemIndex >= 0) and (aCapture.StateItemIndex < aCapture.StateItemCount) then
          begin
            lText := TAccessibilityText.Clean(lListBox.Items[aCapture.StateItemIndex]);
          end;
        end;
        aCapture.StateSelectedText := TAccessibilityEditProtection.ProtectText(aControl, lText,
          lIsPassword and not lProcessAllowsReadback, False);
      end;
    bskComboBox:
      begin
        lComboBox := TCustomComboBox(aControl);
        aCapture.StateItemCount := 0;
        aCapture.StateItemIndex := -1;
        if lComboBox.HandleAllocated then
        begin
          aCapture.StateItemCount := lComboBox.Items.Count;
          aCapture.StateItemIndex := lComboBox.ItemIndex;
        end;
        lText := '';
        if not lIsPassword or lProcessAllowsReadback then
        begin
          if (aCapture.StateItemIndex >= 0) and (aCapture.StateItemIndex < aCapture.StateItemCount) then
          begin
            lText := TAccessibilityText.Clean(lComboBox.Items[aCapture.StateItemIndex]);
          end else begin
            lText := TAccessibilityText.Clean(ReadMetaText(lComboBox, lMeta));
          end;
        end;
        aCapture.StateSelectedText := TAccessibilityEditProtection.ProtectText(aControl, lText,
          lIsPassword and not lProcessAllowsReadback, False);
      end;
    bskPageControl:
      begin
        lPageControl := TPageControl(aControl);
        aCapture.StateActivePageIndex := lPageControl.ActivePageIndex;
        if lPageControl.ActivePage <> nil then
        begin
          aCapture.StateActivePageName := lPageControl.ActivePage.Name;
          aCapture.StateActivePageCaption := TAccessibilityEditProtection.ProtectText(lPageControl.ActivePage,
            TAccessibilityText.Clean(lPageControl.ActivePage.Caption),
            (lIsPassword or TAccessibilityEditProtection.IsMasked(lPageControl.ActivePage)) and
            not lProcessAllowsReadback, False);
        end;
      end;
  end;
end;

procedure TAccessibilityAgentBridgeState.AddChildControls(aParent: TWinControl; const aParentRef: string;
  aDepth: Integer; const aParentClientOrigin: TPoint; var aContext: TAgentBridgeFormMapContext);
var
  i: Integer;
  lChild: TControl;
  lChildClientOrigin: TPoint;
  lChildCount: Integer;
  lChildIndex: Integer;
  lChildRef: string;
  lChildRect: TRect;
  lNewCapacity: Integer;
begin
  if aDepth > aContext.MaxDepth then
  begin
    aContext.DepthTruncated := aParent.ControlCount > 0;
    Exit;
  end;

  lChildCount := 0;
  for i := 0 to Pred(aParent.ControlCount) do
  begin
    lChild := aParent.Controls[i];
    if aContext.VisibleOnly and not ControlIsVisibleChildInActivePage(lChild) then
    begin
      Continue;
    end;

    if lChildCount >= aContext.MaxChildren then
    begin
      aContext.ChildrenTruncated := True;
      Break;
    end;
    if aContext.ControlCount >= aContext.MaxControls then
    begin
      aContext.ControlsTruncated := True;
      Exit;
    end;

    Inc(lChildCount);
    lChildIndex := aContext.ControlCount;
    Inc(aContext.ControlCount);
    if aContext.ControlCount > aContext.ControlsCapacity then
    begin
      lNewCapacity := aContext.ControlsCapacity * 2;
      if lNewCapacity < 64 then
      begin
        lNewCapacity := 64;
      end;
      SetLength(aContext.Controls, lNewCapacity);
      aContext.ControlsCapacity := lNewCapacity;
    end;
    lChildRect := ControlScreenRectFromParentOrigin(lChild, aParentClientOrigin);
    CaptureControlRecord(lChild, aParentRef, aDepth, lChildRect, aContext.Tree, nil, aContext.Detail,
      aContext.FocusedHandle, aContext.GridReaders, aContext.IncludeMaskedText, aContext.Controls[lChildIndex]);
    lChildRef := aContext.Controls[lChildIndex].Ref;
    if not fControlsByRef.ContainsKey(lChildRef) then
    begin
      aContext.ChildrenTruncated := True;
      Exit;
    end;
    if (lChild is TWinControl) and (TWinControl(lChild).ControlCount > 0) then
    begin
      if aDepth >= aContext.MaxDepth then
      begin
        aContext.DepthTruncated := True;
      end else begin
        lChildClientOrigin := ControlClientOriginForChildren(TWinControl(lChild), lChildRect);
        AddChildControls(TWinControl(lChild), lChildRef, Succ(aDepth), lChildClientOrigin, aContext);
        if aContext.ControlsTruncated then
        begin
          Exit;
        end;
      end;
    end;
  end;
end;

function TryReadRegisteredGridSnapshot(aControl: TControl; aIncludeMaskedText: Boolean;
  out aSnapshot: TAgentBridgeGridSnapshot): Boolean;
begin
  Result := TryReadGridSnapshotWithReaders(aControl, aIncludeMaskedText, SnapshotRegisteredGridReaders, aSnapshot);
end;

procedure AddGridSnapshotToState(aState: TJSONObject; const aSnapshot: TAgentBridgeGridSnapshot);
var
  i: Integer;
  j: Integer;
  lColumns: TJSONArray;
  lRowJson: TJSONArray;
  lRows: TJSONArray;
begin
  lColumns := TJSONArray.Create;
  for i := 0 to High(aSnapshot.Columns) do
  begin
    lColumns.Add(aSnapshot.Columns[i]);
  end;
  aState.AddPair('columns', lColumns);

  lRows := TJSONArray.Create;
  for i := 0 to High(aSnapshot.Rows) do
  begin
    lRowJson := TJSONArray.Create;
    for j := 0 to High(aSnapshot.Rows[i]) do
    begin
      lRowJson.Add(aSnapshot.Rows[i][j]);
    end;
    lRows.AddElement(lRowJson);
  end;
  aState.AddPair('rows', lRows);
  AddInt(aState, 'currentRow', aSnapshot.CurrentRow);
end;

procedure TAccessibilityAgentBridgeState.AddControlState(aJson: TJSONObject; aControl: TControl;
  const aTree: IAccessibilityScanTree; aRttiCache: TAgentBridgeRttiPropertyCache; aIncludeMaskedText: Boolean);
var
  lAccessibleName: string;
  lCaption: string;
  lCellIsPassword: Boolean;
  lGrid: TStringGrid;
  lGridRow: Integer;
  lGridSnapshot: TAgentBridgeGridSnapshot;
  lHasGridSnapshot: Boolean;
  lIsPassword: Boolean;
  lNode: IAccessibilityScanNode;
  lStateValue: TJSONValue;
  lStoredCol: Integer;
  lValue: string;
begin
  lNode := nil;
  if aTree <> nil then
  begin
    lNode := aTree.FindNode(aControl);
  end;
  lIsPassword := TAccessibilityEditProtection.ReadMaskAndName(aControl, lNode, lAccessibleName);
  lCellIsPassword := False;
  lGrid := nil;
  lGridRow := 0;
  lStoredCol := 0;
  lHasGridSnapshot := False;
  lGridSnapshot := Default(TAgentBridgeGridSnapshot);
  if aControl is TStringGrid then
  begin
    lGrid := aControl as TStringGrid;
    if TAccessibilityGridText.IsTmsGrid(lGrid) and not TAccessibilityGridText.UsesTmsMaskPolicy(lGrid) then
    begin
      lGrid := nil;
    end else begin
      lGridRow := lGrid.Row;
      lStoredCol := TAccessibilityGridText.StorageColumn(lGrid, lGrid.Col);
      lCellIsPassword := TAccessibilityGridText.CellIsMasked(lGrid, lStoredCol, lGridRow);
      if not fRefsByControl.ContainsKey(aControl) then
      begin
        Exit;
      end;
    end;
  end else if TryReadRegisteredGridSnapshot(aControl, aIncludeMaskedText, lGridSnapshot) then
  begin
    lHasGridSnapshot := True;
    lCellIsPassword := lGridSnapshot.HasMaskedCells;
  end;
  if lIsPassword or lCellIsPassword or (aControl is TCustomEdit) then
  begin
    AddBool(aJson, 'isPassword', lIsPassword or lCellIsPassword);
  end;
  if not lIsPassword or TAccessibilityEditProtection.ProcessAllowsReadback then
  begin
    lCaption := ReadStringProperty(aControl, 'Caption', aRttiCache);
  end;
  AddBridgeControlText(aJson, 'caption', lCaption, aControl, lIsPassword);
  if lHasGridSnapshot then
  begin
    aJson.AddPair('value', lGridSnapshot.TabText);
  end else begin
    if lGrid <> nil then
    begin
      if (not lCellIsPassword or TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText)) and
        (lStoredCol >= 0) and (lStoredCol < lGrid.ColCount) and (lGridRow >= 0) and (lGridRow < lGrid.RowCount) then
      begin
        lValue := lGrid.Cells[lStoredCol, lGridRow];
      end;
    end else if not lIsPassword then
    begin
      lValue := ReadStringProperty(aControl, 'Text', aRttiCache);
    end else if TAccessibilityEditProtection.CanReadMaskedText(aIncludeMaskedText) then
    begin
      lValue := TAccessibilityEditProtection.ReadMaskedEditText(aControl);
    end;
    AddBridgeControlText(aJson, 'value', lValue, aControl, lIsPassword or lCellIsPassword, False, aIncludeMaskedText);
  end;
  AddBridgeControlText(aJson, 'hint', TAccessibilityText.Clean(aControl.Hint), aControl, lIsPassword, True);

  AddBridgeControlText(aJson, 'accessibleName', lAccessibleName, aControl, lIsPassword, True);
  if lNode <> nil then
  begin
    AddBridgeControlText(aJson, 'helpText', lNode.HelpText, aControl, lIsPassword, True);
  end else begin
    aJson.AddPair('helpText', '');
  end;

  AddNativeControlState(aJson, aControl, aRttiCache, lIsPassword);
  if lHasGridSnapshot then
  begin
    lStateValue := aJson.GetValue('state');
    if lStateValue is TJSONObject then
    begin
      AddGridSnapshotToState(TJSONObject(lStateValue), lGridSnapshot);
    end;
  end;
end;

function TAccessibilityAgentBridgeState.BuildControlAncestors(aControl: TControl): TJSONArray;
var
  lAncestor: TWinControl;
  lAncestorJson: TJSONObject;
  lWindowHandle: HWND;
begin
  Result := TJSONArray.Create;
  lAncestor := aControl.Parent;
  while lAncestor <> nil do
  begin
    lAncestorJson := TJSONObject.Create;
    lAncestorJson.AddPair('name', lAncestor.Name);
    lAncestorJson.AddPair('className', lAncestor.ClassName);
    AddBool(lAncestorJson, 'visible', lAncestor.Visible);
    AddBool(lAncestorJson, 'enabled', lAncestor.Enabled);
    AddBool(lAncestorJson, 'canFocus', lAncestor.CanFocus);
    lWindowHandle := 0;
    if lAncestor.HandleAllocated then
    begin
      lWindowHandle := TAgentBridgeWinControlAccess(lAncestor).WindowHandle;
    end;
    AddUInt(lAncestorJson, 'handle', UInt64(NativeUInt(lWindowHandle))); //PALOFF WARN63 explicit handle-width conversion
    Result.AddElement(lAncestorJson);
    lAncestor := lAncestor.Parent;
  end;
end;

function TAccessibilityAgentBridgeState.BuildControlTarget(aControl: TControl): TJSONObject;
var
  lFocusedHandle: HWND;
  lRect: TRect;
  lRef: string;
begin
  lRect := ControlScreenRect(aControl);
  TAccessibilityDiagnostics.RecordAgentBridgeFocusProbe;
  lFocusedHandle := GetFocus;
  Result := ControlJson(aControl, '', 0, lRect, nil, abmdGeometry, lFocusedHandle, nil, lRef);
  AddControlResolutionContext(Result, aControl);
end;

procedure TAccessibilityAgentBridgeState.AddControlResolutionContext(aJson: TJSONObject; aControl: TControl);
var
  lForm: TCustomForm;
  lFormHandle: HWND;
  lRootHandle: HWND;
begin
  if aControl is TCustomForm then
  begin
    lForm := TCustomForm(aControl);
  end else begin
    lForm := GetParentForm(aControl, False);
  end;

  lFormHandle := 0;
  if (lForm <> nil) and lForm.HandleAllocated then
  begin
    lFormHandle := TAgentBridgeWinControlAccess(lForm).WindowHandle;
  end;
  lRootHandle := 0;
  if lFormHandle <> 0 then
  begin
    lRootHandle := GetAncestor(lFormHandle, GA_ROOT);
    if lRootHandle = 0 then
    begin
      lRootHandle := lFormHandle;
    end;
  end;

  if lForm <> nil then
  begin
    aJson.AddPair('formName', lForm.Name);
    aJson.AddPair('formClassName', lForm.ClassName);
    AddBool(aJson, 'formVisible', lForm.Visible);
    AddBool(aJson, 'formEnabled', lForm.Enabled);
    AddBool(aJson, 'activeForm', Screen.ActiveCustomForm = lForm);
    AddBool(aJson, 'mdiChild', TAgentBridgeFormAccess(lForm).FormStyle = fsMDIChild);
    AddInt(aJson, 'pixelsPerInch', lForm.PixelsPerInch);
  end else begin
    aJson.AddPair('formName', '');
    aJson.AddPair('formClassName', '');
    AddBool(aJson, 'formVisible', False);
    AddBool(aJson, 'formEnabled', False);
    AddBool(aJson, 'activeForm', False);
    AddBool(aJson, 'mdiChild', False);
    AddInt(aJson, 'pixelsPerInch', 0);
  end;
  AddUInt(aJson, 'formHandle', UInt64(NativeUInt(lFormHandle))); //PALOFF WARN63 explicit handle-width conversion
  AddUInt(aJson, 'rootHandle', UInt64(NativeUInt(lRootHandle))); //PALOFF WARN63 explicit handle-width conversion
  AddBool(aJson, 'canFocus', (aControl is TWinControl) and TWinControl(aControl).CanFocus);
  AddBool(aJson, 'valid', not (csDestroying in aControl.ComponentState) and (lForm <> nil));
  aJson.AddPair('coordinateSpace', 'screen-physical-pixels');
end;

procedure TAccessibilityAgentBridgeState.AddControlTargeting(aJson: TJSONObject; aControl: TControl;
  const aScreenRect: TRect; aFocusedHandle: HWND);
var
  lControlTypeId: Integer;
  lTargetPoints: TJSONObject;
  lWindowHandle: HWND;
begin
  aJson.AddPair('name', aControl.Name);
  aJson.AddPair('className', aControl.ClassName);
  lControlTypeId := NativeUiaControlTypeId(aControl);
  AddInt(aJson, 'uiaControlTypeId', lControlTypeId);
  aJson.AddPair('uiaControlType', NativeUiaControlTypeName(lControlTypeId));
  AddBool(aJson, 'visible', aControl.Visible);
  AddBool(aJson, 'enabled', aControl.Enabled);

  lWindowHandle := 0;
  if aControl is TWinControl then
  begin
    if TWinControl(aControl).HandleAllocated then
    begin
      lWindowHandle := TAgentBridgeWinControlAccess(aControl).WindowHandle;
    end;
    AddBool(aJson, 'focused', (lWindowHandle <> 0) and (lWindowHandle = aFocusedHandle));
    AddBool(aJson, 'tabStop', TWinControl(aControl).TabStop);
    AddInt(aJson, 'tabOrder', TWinControl(aControl).TabOrder);
    AddUInt(aJson, 'handle', UInt64(NativeUInt(lWindowHandle))); //PALOFF WARN63 explicit handle-width conversion
  end else begin
    AddBool(aJson, 'focused', False);
    AddBool(aJson, 'tabStop', False);
    AddInt(aJson, 'tabOrder', -1);
    AddUInt(aJson, 'handle', 0);
  end;

  aJson.AddPair('screenRect', RectJson(aScreenRect));

  lTargetPoints := TJSONObject.Create;
  lTargetPoints.AddPair('center',
    PointJson(Point(aScreenRect.Left + (aScreenRect.Width div 2), aScreenRect.Top + (aScreenRect.Height div 2))));
  aJson.AddPair('targetPoints', lTargetPoints);
end;

function TAccessibilityAgentBridgeState.BuildFormMapPrepared(aForm: TCustomForm; aIncludeAccessibility: Boolean;
  aVisibleOnly: Boolean; aDetail: TAccessibilityAgentBridgeMapDetail; aMaxDepth: Integer; aMaxChildren: Integer;
  aMaxControls: Integer; aIncludeMaskedText: Boolean): TAgentBridgeFormMapPayload;
var
  lContext: TAgentBridgeFormMapContext;
  lFormClientOrigin: TPoint;
  lFormRef: string;
  lGuide: string;
  lInitialCapacity: Integer;
  lRootRect: TRect;
begin
  InvalidateSnapshot;
  fForm := aForm;
  fNextRefIndex := 0;
  lContext := Default(TAgentBridgeFormMapContext);
  lContext.Detail := aDetail;
  lContext.IncludeAccessibility := aIncludeAccessibility and (aDetail = abmdFull);
  lContext.IncludeMaskedText := aIncludeMaskedText;
  lContext.MaxChildren := aMaxChildren;
  lContext.MaxControls := aMaxControls;
  lContext.MaxDepth := aMaxDepth;
  lContext.SnapshotId := fSnapshotId;
  lContext.VisibleOnly := aVisibleOnly;
  if aDetail = abmdFull then
  begin
    lContext.GridReaders := SnapshotRegisteredGridReaders;
  end;
  if lContext.IncludeAccessibility then
  begin
    lContext.Tree := TAccessibilityScanner.ScanForm(aForm);
  end;

  lRootRect := ControlScreenRect(aForm);
  TAccessibilityDiagnostics.RecordAgentBridgeFocusProbe;
  lContext.FocusedHandle := GetFocus;

  Result := TAgentBridgeFormMapPayload.Create;
  try
    CaptureControlRecord(aForm, '', 0, lRootRect, lContext.Tree, nil, lContext.Detail, lContext.FocusedHandle,
      lContext.GridReaders, lContext.IncludeMaskedText, Result.Root);
    lFormRef := Result.Root.Ref;
    if TryReadFormAgentGuide(aForm, lGuide) then
    begin
      Result.Root.HasGuide := True;
      Result.Root.Guide := lGuide;
    end;

    lInitialCapacity := aForm.ComponentCount;
    if lInitialCapacity < 32 then
    begin
      lInitialCapacity := 32;
    end;
    if lInitialCapacity > aMaxControls then
    begin
      lInitialCapacity := aMaxControls;
    end;
    SetLength(lContext.Controls, lInitialCapacity);
    lContext.ControlsCapacity := lInitialCapacity;

    lFormClientOrigin := ControlClientOriginForChildren(aForm, lRootRect);
    AddChildControls(aForm, lFormRef, 1, lFormClientOrigin, lContext);

    Result.IncludeAccessibility := lContext.IncludeAccessibility;
    Result.VisibleOnly := lContext.VisibleOnly;
    Result.Detail := lContext.Detail;
    Result.SnapshotId := lContext.SnapshotId;
    Result.MaxDepth := lContext.MaxDepth;
    Result.MaxChildren := lContext.MaxChildren;
    Result.MaxControls := lContext.MaxControls;
    Result.ControlCount := lContext.ControlCount;
    Result.DepthTruncated := lContext.DepthTruncated;
    Result.ChildrenTruncated := lContext.ChildrenTruncated;
    Result.ControlsTruncated := lContext.ControlsTruncated;
    Result.Controls := lContext.Controls;
  except
    Result.Free;
    raise;
  end;
end;

function TAccessibilityAgentBridgeState.BuildProviderMapPrepared(aForm: TCustomForm;
  aDetail: TAccessibilityAgentBridgeMapDetail; aMaxDepth: Integer; aMaxChildren: Integer;
  aIncludeMaskedText: Boolean): TAgentBridgeProviderMapPayload;
var
  lNodeCount: Integer;
  lOwnsProvider: Boolean;
  lProvider: IAccessibilityProviderNode;
  lProviderSource: string;
  lRawProvider: IRawElementProviderSimple;
begin
  lProvider := nil;
  lOwnsProvider := False;
  if TAccessibilityManagerInternals.TryGetInstalledFormProvider(aForm, lRawProvider) then
  begin
    lProviderSource := 'installed';
  end else begin
    lProvider := TAccessibilityVclProviderBuilder.BuildForm(aForm);
    lRawProvider := lProvider.RawElementProvider;
    lProviderSource := 'transient';
    lOwnsProvider := True;
  end;
  Result := TAgentBridgeProviderMapPayload.Create;
  try
    try
      lNodeCount := 0;
      CaptureProviderNode(lRawProvider, 0, aMaxDepth, aMaxChildren, aDetail, Result.Nodes, lNodeCount,
        aIncludeMaskedText);
      Result.ProviderTreeSource := lProviderSource;
      Result.Detail := aDetail;
      Result.MaxDepth := aMaxDepth;
      Result.MaxChildren := aMaxChildren;
      Result.NodeCount := lNodeCount;
    finally
      if lOwnsProvider and (lProvider <> nil) then
      begin
        lProvider.Disconnect;
      end;
    end;
  except
    Result.Free;
    raise;
  end;
end;

procedure TAccessibilityAgentBridgeState.ClearSnapshot;
var
  i: Integer;
begin
  for i := Pred(fObservedControls.Count) downto 0 do
  begin
    fObservedControls[i].RemoveFreeNotification(Self);
  end;

  fObservedControls.Clear;
  fControlsByRef.Clear;
  fRefsByControl.Clear;
  fScreenRectsByControl.Clear;
  fForm := nil;
  fNextRefIndex := 0;
end;

procedure TAccessibilityAgentBridgeState.InvalidateSnapshot;
begin
  ClearSnapshot;
  Inc(fSnapshotId);
  fSnapshotRefPrefix := '@s' + UIntToStr(fSnapshotId) + 'a';
end;

function TAccessibilityAgentBridgeState.ControlAtScreenPoint(aParent: TWinControl; const aPoint: TPoint): TControl;
var
  i: Integer;
  lChild: TControl;
  lChildRect: TRect;
  lNested: TControl;
begin
  Result := nil;
  if (aParent = nil) or (not aParent.Visible and not (aParent is TCustomForm)) then
  begin
    Exit;
  end;

  for i := Pred(aParent.ControlCount) downto 0 do
  begin
    lChild := aParent.Controls[i];
    if not lChild.Visible then
    begin
      Continue;
    end;

    lChildRect := ControlScreenRectFromSnapshot(lChild);
    if not lChildRect.Contains(aPoint) then
    begin
      Continue;
    end;

    if lChild is TWinControl then
    begin
      lNested := ControlAtScreenPoint(TWinControl(lChild), aPoint);
      if lNested <> nil then
      begin
        Exit(lNested);
      end;
    end;

    Exit(lChild); //PALOFF WARN20 intentional early return from recursive hit test
  end;

  if ControlScreenRectFromSnapshot(aParent).Contains(aPoint) then
  begin
    Result := aParent;
  end;
end;

function TAccessibilityAgentBridgeState.ControlIsVisibleChildInActivePage(aControl: TControl): Boolean;
var
  lTabSheet: TTabSheet;
begin
  Result := False;

  if aControl = nil then
  begin
    Exit;
  end;

  if not (aControl is TCustomForm) and not aControl.Visible then
  begin
    Exit;
  end;

  if aControl is TTabSheet then
  begin
    lTabSheet := TTabSheet(aControl);
    if (lTabSheet.PageControl <> nil) and (lTabSheet.PageControl.ActivePage <> lTabSheet) then
    begin
      Exit;
    end;
  end;

  Result := True;
end;

function TAccessibilityAgentBridgeState.ControlJson(aControl: TControl; const aParentRef: string; aDepth: Integer;
  const aScreenRect: TRect; const aTree: IAccessibilityScanTree; aDetail: TAccessibilityAgentBridgeMapDetail;
  aFocusedHandle: HWND; aRttiCache: TAgentBridgeRttiPropertyCache; out aRef: string;
  aIncludeMaskedText: Boolean): TJSONObject;
begin
  aRef := RegisterControl(aControl);
  fScreenRectsByControl.AddOrSetValue(aControl, aScreenRect);
  Result := TJSONObject.Create;
  try
    Result.AddPair('ref', aRef);
    if aParentRef <> '' then
    begin
      Result.AddPair('parentRef', aParentRef);
    end;
    AddInt(Result, 'depth', aDepth);
    AddControlTargeting(Result, aControl, aScreenRect, aFocusedHandle);
    if aDetail = abmdFull then
    begin
      // Application property getters can raise; the caller then receives no object to free.
      AddControlState(Result, aControl, aTree, aRttiCache, aIncludeMaskedText);
    end;
  except
    Result.Free;
    raise;
  end;
end;

function TAccessibilityAgentBridgeState.ControlClientOriginForChildren(aControl: TControl;
  const aScreenRect: TRect): TPoint;
begin
  if aControl is TCustomPanel then
  begin
    Exit(aScreenRect.TopLeft);
  end;

  if (aControl is TWinControl) and TWinControl(aControl).HandleAllocated then
  begin
    TAccessibilityDiagnostics.RecordAgentBridgeChildClientOriginProbe;
    Exit(aControl.ClientToScreen(Point(0, 0)));
  end;

  Result := aScreenRect.TopLeft;
end;

function TAccessibilityAgentBridgeState.ControlScreenRect(aControl: TControl): TRect;
var
  lControl: TControl;
  lForm: TCustomForm;
  lLeft: Integer;
  lOrigin: TPoint;
  lTop: Integer;
begin
  if aControl = nil then
  begin
    Exit(Rect(0, 0, 0, 0));
  end;

  TAccessibilityDiagnostics.RecordAgentBridgeScreenRectProbe;
  if (aControl is TWinControl) and TWinControl(aControl).HandleAllocated then
  begin
    Exit(aControl.ClientToScreen(Rect(0, 0, aControl.Width, aControl.Height)));
  end;
  if aControl is TCustomForm then
  begin
    Exit(aControl.BoundsRect);
  end;

  lForm := GetParentForm(aControl, False);
  if (lForm = nil) or not lForm.HandleAllocated then
  begin
    Exit(Rect(aControl.Left, aControl.Top, aControl.Left + aControl.Width, aControl.Top + aControl.Height));
  end;

  lLeft := 0;
  lTop := 0;
  lControl := aControl;
  while (lControl <> nil) and (lControl <> lForm) do
  begin
    Inc(lLeft, lControl.Left);
    Inc(lTop, lControl.Top);
    lControl := lControl.Parent;
  end;

  lOrigin := lForm.ClientToScreen(Point(0, 0));
  Result := Rect(lOrigin.X + lLeft, lOrigin.Y + lTop, lOrigin.X + lLeft + aControl.Width,
    lOrigin.Y + lTop + aControl.Height);
end;

function TAccessibilityAgentBridgeState.ControlScreenRectFromParentOrigin(aControl: TControl;
  const aParentClientOrigin: TPoint): TRect;
begin
  if aControl = nil then
  begin
    Exit(Rect(0, 0, 0, 0));
  end;

  Result := Rect(aParentClientOrigin.X + aControl.Left, aParentClientOrigin.Y + aControl.Top,
    aParentClientOrigin.X + aControl.Left + aControl.Width, aParentClientOrigin.Y + aControl.Top + aControl.Height);
end;

function TAccessibilityAgentBridgeState.ControlScreenRectFromSnapshot(aControl: TControl): TRect;
begin
  if (aControl <> nil) and fScreenRectsByControl.TryGetValue(aControl, Result) then
  begin
    Exit;
  end;

  Result := ControlScreenRect(aControl);
end;

function TAccessibilityAgentBridgeState.Execute(aRequest: TJSONObject;
  out aPrepared: TAgentBridgePreparedResponse): TJSONObject;
var
  lCommand: string;
begin
  aPrepared := nil;
  lCommand := RequestString(aRequest, 'cmd');
  if lCommand = 'hello' then
  begin
    Result := ExecuteHello;
  end else if lCommand = 'forms.list' then
  begin
    Result := ExecuteFormsList;
  end else if lCommand = 'window.info' then
  begin
    Result := ExecuteWindowInfo(aRequest);
  end else if lCommand = 'form.map' then
  begin
    Result := ExecuteFormMapPrepared(aRequest, aPrepared);
  end else if lCommand = 'form.layoutCheck' then
  begin
    Result := ExecuteFormLayoutCheck(aRequest);
  end else if lCommand = 'provider.map' then
  begin
    Result := ExecuteProviderMapPrepared(aRequest, aPrepared);
  end else if lCommand = 'control.info' then
  begin
    Result := ExecuteControlInfoPrepared(aRequest, aPrepared);
  end else if lCommand = 'control.resolve' then
  begin
    Result := ExecuteControlResolve(aRequest);
  end else if lCommand = 'control.getProperty' then
  begin
    Result := ExecuteGetProperty(aRequest);
  end else if lCommand = 'control.setProperty' then
  begin
    Result := ExecuteSetProperty(aRequest);
  end else if lCommand = 'app.commands' then
  begin
    Result := ExecuteAppCommands;
  end else if lCommand = 'app.call' then
  begin
    Result := ExecuteAppCall(aRequest);
  end else if lCommand = 'controls.info' then
  begin
    Result := ExecuteControlsInfo(aRequest);
  end else if lCommand = 'hitTest' then
  begin
    Result := ExecuteHitTest(aRequest);
  end else if lCommand = 'control.focus' then
  begin
    Result := ExecuteFocus(aRequest);
  end else if lCommand = 'control.click' then
  begin
    Result := ExecuteClick(aRequest);
  end else if lCommand = 'control.invoke' then
  begin
    Result := ExecuteInvoke(aRequest);
  end else if lCommand = 'action.invoke' then
  begin
    Result := ExecuteActionInvoke(aRequest);
  end else if lCommand = 'control.setChecked' then
  begin
    Result := ExecuteSetChecked(aRequest);
  end else if lCommand = 'control.select' then
  begin
    Result := ExecuteSelect(aRequest);
  end else if lCommand = 'operation.status' then
  begin
    Result := ExecuteOperationStatus(aRequest);
  end else if lCommand = 'control.setText' then
  begin
    Result := ExecuteSetText(aRequest, False);
  end else if lCommand = 'control.typeText' then
  begin
    Result := ExecuteSetText(aRequest, True);
  end else if lCommand = 'keyboard.tab' then
  begin
    Result := ExecuteKeyboardTab(aRequest);
  end else if lCommand = 'diagnostics.providerHotspots' then
  begin
    Result := ExecuteProviderHotspots;
  end else if lCommand = 'diagnostics.providerHotspots.enable' then
  begin
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    Result := SuccessCommand(lCommand);
  end else if lCommand = 'diagnostics.providerHotspots.reset' then
  begin
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    Result := SuccessCommand(lCommand);
  end else if lCommand = 'diagnostics.providerHotspots.disable' then
  begin
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    Result := SuccessCommand(lCommand);
  end else begin
    Result := Failure('unknown_command', 'Unknown agent bridge command: ' + lCommand);
  end;
end;

function TAccessibilityAgentBridgeState.ExecuteAppCall(aRequest: TJSONObject): TJSONObject;
var
  lArgs: TJSONObject;
  lArgsValue: TJSONValue;
  lCommand: TAgentBridgeRegisteredCommand;
  lFound: Boolean;
  lName: string;
  lNameValue: TJSONValue;
  lOwnedArgs: TJSONObject;
  lResponse: TJSONObject;
  lResult: TJSONValue;
begin
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  lNameValue := aRequest.GetValue('name');
  if (lNameValue = nil) or (lNameValue.ClassType <> TJSONString) or (lNameValue.Value = '') then
  begin
    Exit(Failure('invalid_request', 'app.call requires a non-empty string name.'));
  end;
  lName := lNameValue.Value;

  lOwnedArgs := nil;
  lArgsValue := aRequest.GetValue('args');
  if lArgsValue = nil then
  begin
    lOwnedArgs := TJSONObject.Create;
    lArgs := lOwnedArgs;
  end else if lArgsValue is TJSONObject then
  begin
    lArgs := TJSONObject(lArgsValue); //PALOFF STWA6 guarded by is TJSONObject
  end else begin
    Exit(Failure('invalid_request', 'app.call args must be a JSON object when provided.'));
  end;

  try
    lFound := False;
    lCommand := Default(TAgentBridgeRegisteredCommand);
    System.TMonitor.Enter(gCommandsLock);
    try
      if gRegisteredCommands <> nil then
      begin
        lFound := gRegisteredCommands.TryGetValue(lName, lCommand);
      end;
    finally
      System.TMonitor.Exit(gCommandsLock);
    end;

    if not lFound or not Assigned(lCommand.Handler) then
    begin
      Exit(Failure('command_not_found', 'Unknown application command: ' + lName));
    end;

    InvalidateSnapshot;
    try
      lResult := lCommand.Handler(lArgs);
    except
      on lError: Exception do
      begin
        lResponse := Failure('command_failed', lError.ClassName + ': ' + lError.Message);
        lResponse.AddPair('name', lName);
        lResponse.AddPair('exceptionClass', lError.ClassName);
        lResponse.AddPair('exceptionMessage', lError.Message);
        Exit(lResponse);
      end;
    end;

    lResponse := SuccessMutation('app.call', 'application-command', True);
    lResponse.AddPair('name', lName);
    if lResult = nil then
    begin
      lResponse.AddPair('result', TJSONNull.Create);
    end else begin
      lResponse.AddPair('result', lResult);
    end;
    Result := lResponse;
  finally
    lOwnedArgs.Free;
  end;
end;

function TAccessibilityAgentBridgeState.ExecuteAppCommands: TJSONObject;
var
  i: Integer;
  lCommand: TAgentBridgeRegisteredCommand;
  lCommands: TJSONArray;
  lEntry: TJSONObject;
  lNames: TArray<string>;
  lResponse: TJSONObject;
begin
  lCommands := TJSONArray.Create;
  System.TMonitor.Enter(gCommandsLock);
  try
    if gRegisteredCommands <> nil then
    begin
      lNames := gRegisteredCommands.Keys.ToArray;
      TArray.Sort<string>(lNames, TStringComparer.Ordinal);
      for i := 0 to High(lNames) do
      begin
        if gRegisteredCommands.TryGetValue(lNames[i], lCommand) then
        begin
          lEntry := TJSONObject.Create;
          lEntry.AddPair('name', lNames[i]);
          lEntry.AddPair('description', lCommand.Description);
          lCommands.AddElement(lEntry);
        end;
      end;
    end;
  finally
    System.TMonitor.Exit(gCommandsLock);
  end;

  lResponse := SuccessCommand('app.commands');
  lResponse.AddPair('commands', lCommands);
  Result := lResponse;
end;

function TAccessibilityAgentBridgeState.ExecuteGetProperty(aRequest: TJSONObject): TJSONObject;
var
  lAvailable: TJSONArray;
  lControl: TControl;
  lErrorCode: string;
  lErrorMessage: string;
  lFailure: TJSONObject;
  lIncludeMaskedText: Boolean;
  lName: string;
  lNameValue: TJSONValue;
  lPropInfo: PPropInfo;
  lPropValue: TJSONValue;
  lResponse: TJSONObject;
  lTargetObject: TObject;
begin
  lNameValue := aRequest.GetValue('name');
  if (lNameValue = nil) or (lNameValue.ClassType <> TJSONString) or (lNameValue.Value = '') then
  begin
    Exit(Failure('invalid_request', 'control.getProperty requires a non-empty string name.'));
  end;
  lName := lNameValue.Value;

  if not ResolveRequestControl(aRequest, False, lControl, lFailure, True) then
  begin
    Exit(lFailure);
  end;

  if not ResolvePublishedProperty(lControl, lName, lTargetObject, lPropInfo, lErrorCode, lErrorMessage, lAvailable) then
  begin
    lResponse := Failure(lErrorCode, lErrorMessage);
    if lAvailable <> nil then
    begin
      lResponse.AddPair('availableProperties', lAvailable);
    end;
    Exit(lResponse);
  end;

  lIncludeMaskedText := RequestIncludesMaskedText(aRequest);
  lPropValue := ReadPublishedPropertyJson(lControl, lTargetObject, lPropInfo, lIncludeMaskedText);
  try
    lResponse := SuccessCommand('control.getProperty');
    lResponse.AddPair('name', lName);
    lResponse.AddPair('kind', PropertyKindName(lPropInfo));
    lResponse.AddPair('value', lPropValue);
    lPropValue := nil;
    Result := lResponse;
  finally
    lPropValue.Free;
  end;
end;

function TAccessibilityAgentBridgeState.ExecuteSetProperty(aRequest: TJSONObject): TJSONObject;
var
  lAvailable: TJSONArray;
  lControl: TControl;
  lErrorCode: string;
  lErrorMessage: string;
  lFailure: TJSONObject;
  lFloatValue: Extended;
  lIncludeMaskedText: Boolean;
  lName: string;
  lNameValue: TJSONValue;
  lNewValue: TJSONValue;
  lOldValue: TJSONValue;
  lOrdValue: Int64;
  lPropInfo: PPropInfo;
  lResponse: TJSONObject;
  lStringValue: string;
  lTargetObject: TObject;
  lValue: TJSONValue;
begin
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  lNameValue := aRequest.GetValue('name');
  if (lNameValue = nil) or (lNameValue.ClassType <> TJSONString) or (lNameValue.Value = '') then
  begin
    Exit(Failure('invalid_request', 'control.setProperty requires a non-empty string name.'));
  end;
  lName := lNameValue.Value;

  lValue := aRequest.GetValue('value');
  if lValue = nil then
  begin
    Exit(Failure('invalid_request', 'control.setProperty requires a value field.'));
  end;

  if not ResolveRequestControl(aRequest, False, lControl, lFailure, True) then
  begin
    Exit(lFailure);
  end;

  if not ResolvePublishedProperty(lControl, lName, lTargetObject, lPropInfo, lErrorCode, lErrorMessage, lAvailable) then
  begin
    lResponse := Failure(lErrorCode, lErrorMessage);
    if lAvailable <> nil then
    begin
      lResponse.AddPair('availableProperties', lAvailable);
    end;
    Exit(lResponse);
  end;

  if TAccessibilityEditProtection.IsMasked(lControl) and IsProtectedMaskingPropertyName(string(lPropInfo.Name)) then
  begin
    Exit(Failure('masked_property_protected',
      'Cannot modify masking property on a masked control: ' + string(lPropInfo.Name)));
  end;

  if not TryValidateAndParsePropertyValue(lPropInfo, lValue, lOrdValue, lFloatValue, lStringValue,
    lErrorCode, lErrorMessage) then
  begin
    Exit(Failure(lErrorCode, lErrorMessage));
  end;

  lIncludeMaskedText := RequestIncludesMaskedText(aRequest);
  lOldValue := ReadPublishedPropertyJson(lControl, lTargetObject, lPropInfo, lIncludeMaskedText);
  try
    InvalidateSnapshot;
    try
      ApplyParsedPropertyValue(lTargetObject, lPropInfo, lOrdValue, lFloatValue, lStringValue);
    except
      on lError: Exception do
      begin
        Exit(Failure('property_set_failed', lError.ClassName + ': ' + RedactBridgeControlText(lControl,
          lError.Message, TAccessibilityEditProtection.IsMasked(lControl))));
      end;
    end;

    lNewValue := ReadPublishedPropertyJson(lControl, lTargetObject, lPropInfo, lIncludeMaskedText);
    try
      lResponse := SuccessMutation('control.setProperty', 'rtti-property-assignment');
      lResponse.AddPair('name', lName);
      lResponse.AddPair('kind', PropertyKindName(lPropInfo));
      lResponse.AddPair('oldValue', lOldValue);
      lOldValue := nil;
      lResponse.AddPair('newValue', lNewValue);
      lNewValue := nil;
      Result := lResponse;
    finally
      lNewValue.Free;
    end;
  finally
    lOldValue.Free;
  end;
end;

function TAccessibilityAgentBridgeState.ExecuteClick(aRequest: TJSONObject): TJSONObject;
var
  lControl: TControl;
  lFailure: TJSONObject;
  lMouseParam: LPARAM;
  lPoint: TPoint;
  lWinControl: TWinControl;
begin
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  if not ResolveRequestControl(aRequest, True, lControl, lFailure) then
  begin
    Exit(lFailure);
  end;

  if lControl is TButton then
  begin
    InvalidateSnapshot;
    TButton(lControl).Click;
    Exit(SuccessMutation('control.click', 'vcl-event-invocation', True));
  end;

  if not (lControl is TWinControl) then
  begin
    Exit(Failure('unsupported_control', 'Control does not support diagnostic click.'));
  end;

  lWinControl := lControl as TWinControl;
  InvalidateSnapshot;
  lWinControl.HandleNeeded;
  lPoint := Point(lWinControl.Width div 2, lWinControl.Height div 2);
  lMouseParam := PointToLParam(lPoint);
  lWinControl.Perform(WM_LBUTTONDOWN, MK_LBUTTON, lMouseParam);
  lWinControl.Perform(WM_LBUTTONUP, 0, lMouseParam);
  Result := SuccessMutation('control.click', 'synthetic-vcl-mouse-messages', True);
end;

function TAccessibilityAgentBridgeState.ExecuteControlInfoPrepared(aRequest: TJSONObject;
  out aPrepared: TAgentBridgePreparedResponse): TJSONObject;
var
  lControl: TControl;
begin
  aPrepared := nil;
  if not ResolveControl(aRequest, lControl) then
  begin
    Exit(Failure('stale_ref', 'Control ref is unknown or no longer alive.'));
  end;

  aPrepared := BuildControlInfoPrepared(lControl, RequestBool(aRequest, 'includeAccessibility', False),
    RequestMapDetail(aRequest), RequestIncludesMaskedText(aRequest));
  Result := nil;
end;

function TAccessibilityAgentBridgeState.ExecuteControlResolve(aRequest: TJSONObject): TJSONObject;
var
  lControl: TControl;
  lControlJson: TJSONObject;
  lFailure: TJSONObject;
  lForm: TCustomForm;
  lResponse: TJSONObject;
  lSnapshotReplaced: Boolean;
begin
  if not ResolveRequestControl(aRequest, False, lControl, lFailure) then
  begin
    Exit(lFailure);
  end;

  lSnapshotReplaced := aRequest.GetValue('target') <> nil;
  if lSnapshotReplaced then
  begin
    if lControl is TCustomForm then
    begin
      lForm := TCustomForm(lControl);
    end else begin
      lForm := GetParentForm(lControl, False);
    end;
    InvalidateSnapshot;
    fForm := lForm;
  end;

  lControlJson := BuildControlTarget(lControl);

  lResponse := TJSONObject.Create;
  AddBool(lResponse, 'ok', True);
  lResponse.AddPair('cmd', 'control.resolve');
  AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
  AddUInt(lResponse, 'snapshotId', fSnapshotId);
  lResponse.AddPair('refModel', 'snapshot');
  AddBool(lResponse, 'snapshotReplaced', lSnapshotReplaced);
  lResponse.AddPair('detail', 'target');
  lResponse.AddPair('control', lControlJson);
  Result := lResponse;
end;

function TAccessibilityAgentBridgeState.ExecuteControlsInfo(aRequest: TJSONObject): TJSONObject;
begin
  Result := BuildControlsInfo(RequestArray(aRequest, 'refs'), RequestBool(aRequest, 'includeAccessibility', False),
    RequestMapDetail(aRequest), RequestIncludesMaskedText(aRequest));
end;

function TAccessibilityAgentBridgeState.ExecuteFocus(aRequest: TJSONObject): TJSONObject;
var
  lControl: TControl;
  lFailure: TJSONObject;
  lWinControl: TWinControl;
begin
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  if not ResolveRequestControl(aRequest, True, lControl, lFailure) then
  begin
    Exit(lFailure);
  end;

  if not (lControl is TWinControl) then
  begin
    Exit(Failure('unsupported_control', 'Control does not support focus.'));
  end;

  lWinControl := lControl as TWinControl;
  if not lWinControl.CanFocus then
  begin
    Exit(FocusFailure(lControl, 'VCL reports that the control cannot receive focus in its current context.'));
  end;

  InvalidateSnapshot;
  try
    FocusWinControl(lWinControl);
  except
    on lError: Exception do
    begin
      Exit(FocusFailure(lControl, 'VCL focus failed. ' + RedactBridgeControlText(lControl, lError.Message,
        TAccessibilityEditProtection.IsMasked(lControl))));
    end;
  end;

  Result := SuccessMutation('control.focus', 'vcl-focus-request');
end;

function LayoutCheckSizeJson(aWidth: Integer; aHeight: Integer): TJSONObject;
begin
  Result := TJSONObject.Create;
  AddInt(Result, 'width', aWidth);
  AddInt(Result, 'height', aHeight);
end;

function LayoutCheckPairKey(aFirst: TControl; aSecond: TControl): string;
var
  lFirst: NativeUInt;
  lSecond: NativeUInt;
begin
  lFirst := NativeUInt(aFirst);
  lSecond := NativeUInt(aSecond);
  if lFirst < lSecond then
  begin
    Result := UIntToStr(lFirst) + ':' + UIntToStr(lSecond);
  end else begin
    Result := UIntToStr(lSecond) + ':' + UIntToStr(lFirst);
  end;
end;

function LayoutCheckControlPath(const aParentPath: string; aControl: TControl; aIndex: Integer): string;
var
  lSegment: string;
begin
  if aControl.Name <> '' then
  begin
    lSegment := aControl.Name;
  end else begin
    lSegment := aControl.ClassName + '[' + IntToStr(aIndex) + ']';
  end;

  if aParentPath <> '' then
  begin
    Result := aParentPath + '.' + lSegment;
  end else begin
    Result := lSegment;
  end;
end;

function TryGetLayoutCheckTextControl(aControl: TControl; out aCaption: string; out aShowAccelChar: Boolean): Boolean;
begin
  Result := False;
  aCaption := '';
  aShowAccelChar := True;
  if aControl = nil then
  begin
    Exit;
  end;

  if aControl is TCustomLabel then
  begin
    if TAgentBridgeLabelAccess(aControl).WordWrap or TAgentBridgeLabelAccess(aControl).AutoSize then
    begin
      Exit;
    end;
    aCaption := TAgentBridgeControlAccess(aControl).Caption;
    aShowAccelChar := TAgentBridgeLabelAccess(aControl).ShowAccelChar;
    Exit(True);
  end;

  if aControl is TCustomStaticText then
  begin
    aCaption := TAgentBridgeControlAccess(aControl).Caption;
    aShowAccelChar := TAgentBridgeStaticTextAccess(aControl).ShowAccelChar;
    Exit(True);
  end;

  if (aControl is TCustomButton) or (aControl is TSpeedButton) or (aControl is TCustomCheckBox) or
    (aControl is TRadioButton) then
  begin
    aCaption := TAgentBridgeControlAccess(aControl).Caption;
    Exit(True);
  end;
end;

function MeasureLayoutTextExtent(aBitmap: TBitmap; aFont: TFont; const aText: string;
  aShowAccelChar: Boolean): TSize;
var
  lDc: HDC;
  lFlags: UINT;
  lOldFont: HGDIOBJ;
  lRect: TRect;
begin
  Result := TSize.Create(0, 0);
  if (aBitmap = nil) or (aFont = nil) or (aText = '') then
  begin
    Exit;
  end;

  aBitmap.Canvas.Font.PixelsPerInch := aFont.PixelsPerInch;
  aBitmap.Canvas.Font.Assign(aFont);
  aBitmap.Canvas.Font.Height := aFont.Height;
  lRect := Rect(0, 0, 0, 0);
  lFlags := DT_CALCRECT;
  if not aShowAccelChar then
  begin
    lFlags := lFlags or DT_NOPREFIX;
  end;
  lDc := aBitmap.Canvas.Handle;
  lOldFont := SelectObject(lDc, aBitmap.Canvas.Font.Handle);
  try
    DrawText(lDc, PChar(aText), Length(aText), lRect, lFlags);
  finally
    SelectObject(lDc, lOldFont);
  end;
  Result := TSize.Create(lRect.Width, lRect.Height);
end;

function CreateLayoutFindingJson(const aKind: string; aForm: TCustomForm; aControl: TControl; const aPath: string;
  aPpi: Integer; const aRect: TRect; const aMeasured: TSize; const aAvailable: TSize): TJSONObject;
begin
  Result := TJSONObject.Create;
  try
    Result.AddPair('kind', aKind);
    Result.AddPair('form', aForm.Name);
    Result.AddPair('control', aControl.Name);
    Result.AddPair('path', aPath);
    Result.AddPair('className', aControl.ClassName);
    AddInt(Result, 'ppi', aPpi);
    Result.AddPair('rect', RectJson(aRect));
    Result.AddPair('measured', LayoutCheckSizeJson(aMeasured.cx, aMeasured.cy));
    Result.AddPair('available', LayoutCheckSizeJson(aAvailable.cx, aAvailable.cy));
  except
    Result.Free;
    raise;
  end;
end;

function ParseLayoutCheckPpis(aRequest: TJSONObject; out aPpis: TArray<Integer>; out aError: string): Boolean;
var
  i: Integer;
  j: Integer;
  lArray: TJSONArray;
  lDuplicate: Boolean;
  lItem: TJSONValue;
  lPpi: Integer;
  lPpisValue: TJSONValue;
  lResultList: TList<Integer>;
begin
  Result := False;
  aPpis := nil;
  aError := '';

  lPpisValue := aRequest.GetValue('ppis');
  if lPpisValue = nil then
  begin
    aPpis := [144, 192];
    Exit(True);
  end;

  if not (lPpisValue is TJSONArray) then
  begin
    aError := 'ppis must be a JSON array of integers in the range 96..480.';
    Exit;
  end;

  lArray := TJSONArray(lPpisValue);
  lResultList := TList<Integer>.Create;
  try
    for i := 0 to Pred(lArray.Count) do
    begin
      lItem := lArray.Items[i];
      if not (lItem is TJSONNumber) or (not TryStrToInt(lItem.Value, lPpi)) then
      begin
        aError := 'Each entry in ppis must be an integer in the range 96..480.';
        Exit;
      end;
      if (lPpi < cLayoutCheckMinPpi) or (lPpi > cLayoutCheckMaxPpi) then
      begin
        aError := Format('Requested PPI %d is outside the allowed range %d..%d.',
          [lPpi, cLayoutCheckMinPpi, cLayoutCheckMaxPpi]);
        Exit;
      end;

      lDuplicate := False;
      for j := 0 to Pred(lResultList.Count) do
      begin
        if lResultList[j] = lPpi then
        begin
          lDuplicate := True;
          Break;
        end;
      end;
      if not lDuplicate then
      begin
        lResultList.Add(lPpi);
      end;
    end;

    aPpis := lResultList.ToArray;
    Result := True;
  finally
    lResultList.Free;
  end;
end;

function CaptureLayoutFormSnapshot(aForm: TCustomForm): TLayoutCheckFormSnapshot;
begin
  Result := Default(TLayoutCheckFormSnapshot);
  Result.Bounds := aForm.BoundsRect;
  Result.FontHeight := aForm.Font.Height;
  Result.Margins := Rect(aForm.Margins.Left, aForm.Margins.Top, aForm.Margins.Right, aForm.Margins.Bottom);
  Result.Padding := Rect(aForm.Padding.Left, aForm.Padding.Top, aForm.Padding.Right, aForm.Padding.Bottom);
  Result.ConstraintsMinWidth := aForm.Constraints.MinWidth;
  Result.ConstraintsMinHeight := aForm.Constraints.MinHeight;
  Result.ConstraintsMaxWidth := aForm.Constraints.MaxWidth;
  Result.ConstraintsMaxHeight := aForm.Constraints.MaxHeight;
  Result.ScaleFactor := aForm.ScaleFactor;
end;

procedure CaptureLayoutControlSnapshots(aParent: TWinControl; const aParentPath: string;
  aSnapshots: TList<TLayoutCheckControlSnapshot>);
var
  k: Integer;
  lChild: TControl;
  lChildPath: string;
  lEntry: TLayoutCheckControlSnapshot;
  lToolBar: TToolBar;
  lWinChild: TWinControl;
begin
  for k := 0 to Pred(aParent.ControlCount) do
  begin
    lChild := aParent.Controls[k];
    lChildPath := LayoutCheckControlPath(aParentPath, lChild, k);
    lEntry := Default(TLayoutCheckControlSnapshot);
    lEntry.Control := lChild;
    lEntry.Path := lChildPath;
    lEntry.Bounds := lChild.BoundsRect;
    lEntry.Margins := Rect(lChild.Margins.Left, lChild.Margins.Top, lChild.Margins.Right, lChild.Margins.Bottom);
    lEntry.HasOwnFont := not TAgentBridgeControlAccess(lChild).ParentFont;
    if lEntry.HasOwnFont then
    begin
      lEntry.FontHeight := TAgentBridgeControlAccess(lChild).Font.Height;
    end;
    if lChild is TWinControl then
    begin
      lWinChild := TWinControl(lChild);
      lEntry.HasPadding := True;
      lEntry.Padding := Rect(lWinChild.Padding.Left, lWinChild.Padding.Top, lWinChild.Padding.Right,
        lWinChild.Padding.Bottom);
    end;
    if lChild is TToolBar then
    begin
      lToolBar := TToolBar(lChild);
      lEntry.IsToolBar := True;
      lEntry.ButtonWidth := lToolBar.ButtonWidth;
      lEntry.ButtonHeight := lToolBar.ButtonHeight;
    end;
    aSnapshots.Add(lEntry);
    if lChild is TWinControl then
    begin
      CaptureLayoutControlSnapshots(TWinControl(lChild), lChildPath, aSnapshots);
    end;
  end;
end;

function HasLayoutSnapshotDrift(aForm: TCustomForm; const aFormSnapshot: TLayoutCheckFormSnapshot;
  aSnapshots: TList<TLayoutCheckControlSnapshot>): Boolean;
var
  k: Integer;
  lRect: TRect;
  lSnapshot: TLayoutCheckControlSnapshot;
  lToolBar: TToolBar;
  lWinChild: TWinControl;
begin
  if (aForm.BoundsRect <> aFormSnapshot.Bounds) or (aForm.Font.Height <> aFormSnapshot.FontHeight) or
    (aForm.Constraints.MinWidth <> aFormSnapshot.ConstraintsMinWidth) or
    (aForm.Constraints.MinHeight <> aFormSnapshot.ConstraintsMinHeight) or
    (aForm.Constraints.MaxWidth <> aFormSnapshot.ConstraintsMaxWidth) or
    (aForm.Constraints.MaxHeight <> aFormSnapshot.ConstraintsMaxHeight) or
    (Abs(aForm.ScaleFactor - aFormSnapshot.ScaleFactor) > 1e-6) then
  begin
    Exit(True);
  end;
  lRect := Rect(aForm.Margins.Left, aForm.Margins.Top, aForm.Margins.Right, aForm.Margins.Bottom);
  if lRect <> aFormSnapshot.Margins then
  begin
    Exit(True);
  end;
  lRect := Rect(aForm.Padding.Left, aForm.Padding.Top, aForm.Padding.Right, aForm.Padding.Bottom);
  if lRect <> aFormSnapshot.Padding then
  begin
    Exit(True);
  end;

  for k := 0 to Pred(aSnapshots.Count) do
  begin
    lSnapshot := aSnapshots[k];
    if csDestroying in lSnapshot.Control.ComponentState then
    begin
      Continue;
    end;
    if lSnapshot.Control.BoundsRect <> lSnapshot.Bounds then
    begin
      Exit(True);
    end;
    if lSnapshot.HasOwnFont and (TAgentBridgeControlAccess(lSnapshot.Control).Font.Height <> lSnapshot.FontHeight) then
    begin
      Exit(True);
    end;
    lRect := Rect(lSnapshot.Control.Margins.Left, lSnapshot.Control.Margins.Top, lSnapshot.Control.Margins.Right,
      lSnapshot.Control.Margins.Bottom);
    if lRect <> lSnapshot.Margins then
    begin
      Exit(True);
    end;
    if lSnapshot.HasPadding and (lSnapshot.Control is TWinControl) then
    begin
      lWinChild := TWinControl(lSnapshot.Control);
      lRect := Rect(lWinChild.Padding.Left, lWinChild.Padding.Top, lWinChild.Padding.Right, lWinChild.Padding.Bottom);
      if lRect <> lSnapshot.Padding then
      begin
        Exit(True);
      end;
    end;
    if lSnapshot.IsToolBar and (lSnapshot.Control is TToolBar) then
    begin
      lToolBar := TToolBar(lSnapshot.Control);
      if (lToolBar.ButtonWidth <> lSnapshot.ButtonWidth) or (lToolBar.ButtonHeight <> lSnapshot.ButtonHeight) then
      begin
        Exit(True);
      end;
    end;
  end;

  Result := False;
end;

procedure RestoreLayoutFormState(aForm: TCustomForm; const aFormSnapshot: TLayoutCheckFormSnapshot);
var
  lRect: TRect;
begin
  lRect := Rect(aForm.Margins.Left, aForm.Margins.Top, aForm.Margins.Right, aForm.Margins.Bottom);
  if lRect <> aFormSnapshot.Margins then
  begin
    aForm.Margins.SetBounds(aFormSnapshot.Margins.Left, aFormSnapshot.Margins.Top, aFormSnapshot.Margins.Right,
      aFormSnapshot.Margins.Bottom);
  end;
  lRect := Rect(aForm.Padding.Left, aForm.Padding.Top, aForm.Padding.Right, aForm.Padding.Bottom);
  if lRect <> aFormSnapshot.Padding then
  begin
    aForm.Padding.SetBounds(aFormSnapshot.Padding.Left, aFormSnapshot.Padding.Top, aFormSnapshot.Padding.Right,
      aFormSnapshot.Padding.Bottom);
  end;
  if (aForm.Constraints.MinWidth <> aFormSnapshot.ConstraintsMinWidth) or
    (aForm.Constraints.MinHeight <> aFormSnapshot.ConstraintsMinHeight) or
    (aForm.Constraints.MaxWidth <> aFormSnapshot.ConstraintsMaxWidth) or
    (aForm.Constraints.MaxHeight <> aFormSnapshot.ConstraintsMaxHeight) then
  begin
    aForm.Constraints.MinWidth := 0;
    aForm.Constraints.MinHeight := 0;
    aForm.Constraints.MaxWidth := aFormSnapshot.ConstraintsMaxWidth;
    aForm.Constraints.MaxHeight := aFormSnapshot.ConstraintsMaxHeight;
    aForm.Constraints.MinWidth := aFormSnapshot.ConstraintsMinWidth;
    aForm.Constraints.MinHeight := aFormSnapshot.ConstraintsMinHeight;
  end;
  if Abs(aForm.ScaleFactor - aFormSnapshot.ScaleFactor) > 1e-6 then
  begin
    TAgentBridgeControlAccess(aForm).FScaleFactor := aFormSnapshot.ScaleFactor;
  end;
  if aForm.Font.Height <> aFormSnapshot.FontHeight then
  begin
    aForm.Font.Height := aFormSnapshot.FontHeight;
  end;
  if aForm.BoundsRect <> aFormSnapshot.Bounds then
  begin
    aForm.BoundsRect := aFormSnapshot.Bounds;
  end;
end;

procedure RestoreLayoutSnapshot(aForm: TCustomForm; const aFormSnapshot: TLayoutCheckFormSnapshot;
  aSnapshots: TList<TLayoutCheckControlSnapshot>);
var
  k: Integer;
  lDisabledContainers: TList<TWinControl>;
  lRect: TRect;
  lSnapshot: TLayoutCheckControlSnapshot;
  lToolBar: TToolBar;
  lWinChild: TWinControl;
begin
  lDisabledContainers := TList<TWinControl>.Create;
  try
    aForm.DisableAlign;
    lDisabledContainers.Add(aForm);
    for k := 0 to Pred(aSnapshots.Count) do
    begin
      lSnapshot := aSnapshots[k];
      if (not (csDestroying in lSnapshot.Control.ComponentState)) and (lSnapshot.Control is TWinControl) then
      begin
        lWinChild := TWinControl(lSnapshot.Control);
        lWinChild.DisableAlign;
        lDisabledContainers.Add(lWinChild);
      end;
    end;

    try
      RestoreLayoutFormState(aForm, aFormSnapshot);

      for k := 0 to Pred(aSnapshots.Count) do
      begin
        lSnapshot := aSnapshots[k];
        if csDestroying in lSnapshot.Control.ComponentState then
        begin
          Continue;
        end;

        lRect := Rect(lSnapshot.Control.Margins.Left, lSnapshot.Control.Margins.Top, lSnapshot.Control.Margins.Right,
          lSnapshot.Control.Margins.Bottom);
        if lRect <> lSnapshot.Margins then
        begin
          lSnapshot.Control.Margins.SetBounds(lSnapshot.Margins.Left, lSnapshot.Margins.Top, lSnapshot.Margins.Right,
            lSnapshot.Margins.Bottom);
        end;

        if lSnapshot.HasPadding and (lSnapshot.Control is TWinControl) then
        begin
          lWinChild := TWinControl(lSnapshot.Control);
          lRect := Rect(lWinChild.Padding.Left, lWinChild.Padding.Top, lWinChild.Padding.Right,
            lWinChild.Padding.Bottom);
          if lRect <> lSnapshot.Padding then
          begin
            lWinChild.Padding.SetBounds(lSnapshot.Padding.Left, lSnapshot.Padding.Top, lSnapshot.Padding.Right,
              lSnapshot.Padding.Bottom);
          end;
        end;

        if lSnapshot.IsToolBar and (lSnapshot.Control is TToolBar) then
        begin
          lToolBar := TToolBar(lSnapshot.Control);
          if lToolBar.ButtonWidth <> lSnapshot.ButtonWidth then
          begin
            lToolBar.ButtonWidth := lSnapshot.ButtonWidth;
          end;
          if lToolBar.ButtonHeight <> lSnapshot.ButtonHeight then
          begin
            lToolBar.ButtonHeight := lSnapshot.ButtonHeight;
          end;
        end;

        if lSnapshot.HasOwnFont and
          (TAgentBridgeControlAccess(lSnapshot.Control).Font.Height <> lSnapshot.FontHeight) then
        begin
          TAgentBridgeControlAccess(lSnapshot.Control).Font.Height := lSnapshot.FontHeight;
        end;

        if lSnapshot.Control.BoundsRect <> lSnapshot.Bounds then
        begin
          lSnapshot.Control.BoundsRect := lSnapshot.Bounds;
        end;
      end;
    finally
      for k := Pred(lDisabledContainers.Count) downto 0 do
      begin
        lDisabledContainers[k].EnableAlign;
      end;
    end;
  finally
    lDisabledContainers.Free;
  end;
end;

procedure TAccessibilityAgentBridgeState.CheckLayoutContainer(aForm: TCustomForm; aParent: TWinControl;
  const aParentPath: string; aPpi: Integer; aIsBaseline: Boolean; aBitmap: TBitmap;
  aBaselineOverlaps: THashSet<string>; aFindings: TJSONArray);
var
  k: Integer;
  m: Integer;
  lAvailable: TSize;
  lCaption: string;
  lChild: TControl;
  lChildPath: string;
  lChildRect: TRect;
  lExtent: TSize;
  lFinding: TJSONObject;
  lIntersect: TRect;
  lOther: TControl;
  lOtherPath: string;
  lOtherRect: TRect;
  lPairKey: string;
  lParentClient: TRect;
  lScrollEdge: Integer;
  lScrollParent: TScrollingWinControl;
  lShowAccelChar: Boolean;
  lVisibleChildren: TList<TControl>;
  lVisiblePaths: TList<string>;
begin
  lParentClient := Rect(0, 0, aParent.ClientWidth, aParent.ClientHeight);
  if aParent is TScrollingWinControl then
  begin
    lScrollParent := TScrollingWinControl(aParent);
    if lScrollParent.HorzScrollBar.Visible and
      ((lScrollParent.HorzScrollBar.Range > 0) or (lScrollParent.HorzScrollBar.Position > 0)) then
    begin
      lParentClient.Left := -lScrollParent.HorzScrollBar.Position;
      lScrollEdge := lScrollParent.HorzScrollBar.Range - lScrollParent.HorzScrollBar.Position;
      if lScrollEdge > lParentClient.Right then
      begin
        lParentClient.Right := lScrollEdge;
      end;
    end;
    if lScrollParent.VertScrollBar.Visible and
      ((lScrollParent.VertScrollBar.Range > 0) or (lScrollParent.VertScrollBar.Position > 0)) then
    begin
      lParentClient.Top := -lScrollParent.VertScrollBar.Position;
      lScrollEdge := lScrollParent.VertScrollBar.Range - lScrollParent.VertScrollBar.Position;
      if lScrollEdge > lParentClient.Bottom then
      begin
        lParentClient.Bottom := lScrollEdge;
      end;
    end;
  end;
  lVisibleChildren := TList<TControl>.Create;
  lVisiblePaths := TList<string>.Create;
  try
    for k := 0 to Pred(aParent.ControlCount) do
    begin
      lChild := aParent.Controls[k];
      if not ControlIsVisibleChildInActivePage(lChild) then
      begin
        Continue;
      end;

      lChildPath := LayoutCheckControlPath(aParentPath, lChild, k);
      lChildRect := lChild.BoundsRect;
      lVisibleChildren.Add(lChild);
      lVisiblePaths.Add(lChildPath);

      if (lChildRect.Left < lParentClient.Left) or (lChildRect.Top < lParentClient.Top) or
        (lChildRect.Right > lParentClient.Right) or (lChildRect.Bottom > lParentClient.Bottom) then
      begin
        lFinding := CreateLayoutFindingJson('OUTSIDE', aForm, lChild, lChildPath, aPpi, lChildRect,
          TSize.Create(lChildRect.Width, lChildRect.Height),
          TSize.Create(lParentClient.Width, lParentClient.Height));
        aFindings.AddElement(lFinding);
        lFinding.AddPair('parentControl', aParent.Name);
        lFinding.AddPair('parentRect', RectJson(lParentClient));
      end;

      if TryGetLayoutCheckTextControl(lChild, lCaption, lShowAccelChar) and (lCaption <> '') then
      begin
        lExtent := MeasureLayoutTextExtent(aBitmap, TAgentBridgeControlAccess(lChild).Font, lCaption,
          lShowAccelChar);
        lAvailable := TSize.Create(lChild.ClientWidth, lChild.ClientHeight);
        if lExtent.cx > lAvailable.cx then
        begin
          lFinding := CreateLayoutFindingJson('TEXT_WIDE', aForm, lChild, lChildPath, aPpi, lChildRect,
            lExtent, lAvailable);
          aFindings.AddElement(lFinding);
        end;
        if lExtent.cy > lAvailable.cy then
        begin
          lFinding := CreateLayoutFindingJson('TEXT_TALL', aForm, lChild, lChildPath, aPpi, lChildRect,
            lExtent, lAvailable);
          aFindings.AddElement(lFinding);
        end;
      end;

      if (lChild is TWinControl) and (TWinControl(lChild).ControlCount > 0) then
      begin
        CheckLayoutContainer(aForm, TWinControl(lChild), lChildPath, aPpi, aIsBaseline, aBitmap,
          aBaselineOverlaps, aFindings);
      end;
    end;

    for k := 0 to Pred(lVisibleChildren.Count) do
    begin
      lChild := lVisibleChildren[k];
      lChildRect := lChild.BoundsRect;
      for m := k + 1 to Pred(lVisibleChildren.Count) do
      begin
        lOther := lVisibleChildren[m];
        lOtherRect := lOther.BoundsRect;
        if IntersectRect(lIntersect, lChildRect, lOtherRect) then
        begin
          lPairKey := LayoutCheckPairKey(lChild, lOther);
          if aIsBaseline then
          begin
            aBaselineOverlaps.Add(lPairKey);
          end else if not aBaselineOverlaps.Contains(lPairKey) then
          begin
            lChildPath := lVisiblePaths[k];
            lOtherPath := lVisiblePaths[m];
            lFinding := CreateLayoutFindingJson('OVERLAP', aForm, lChild, lChildPath, aPpi, lChildRect,
              TSize.Create(lIntersect.Width, lIntersect.Height),
              TSize.Create(lChildRect.Width, lChildRect.Height));
            aFindings.AddElement(lFinding);
            lFinding.AddPair('otherControl', lOther.Name);
            lFinding.AddPair('otherPath', lOtherPath);
            lFinding.AddPair('otherClassName', lOther.ClassName);
            lFinding.AddPair('otherRect', RectJson(lOtherRect));
            lFinding.AddPair('intersectionRect', RectJson(lIntersect));
          end;
        end;
      end;
    end;
  finally
    lVisiblePaths.Free;
    lVisibleChildren.Free;
  end;
end;

function TAccessibilityAgentBridgeState.ExecuteFormLayoutCheck(aRequest: TJSONObject): TJSONObject;
var
  i: Integer;
  j: Integer;
  lAnyRestoreIncomplete: Boolean;
  lAttemptedPpi: Integer;
  lBaselineOverlaps: THashSet<string>;
  lBitmap: TBitmap;
  lCheckedPpis: TJSONArray;
  lControlDrift: TJSONObject;
  lControlDrifts: TJSONArray;
  lControlSnapshots: TList<TLayoutCheckControlSnapshot>;
  lCtrlBounds: TRect;
  lCtrlDriftFontHeight: Integer;
  lCtrlDriftHeight: Integer;
  lCtrlDriftLeft: Integer;
  lCtrlDriftTop: Integer;
  lCtrlDriftWidth: Integer;
  lDrift: TJSONObject;
  lDrifted: Boolean;
  lDriftFontHeight: Integer;
  lDriftHeight: Integer;
  lDriftLeft: Integer;
  lDriftPpi: Integer;
  lDriftTop: Integer;
  lDriftWidth: Integer;
  lError: string;
  lFindings: TJSONArray;
  lFirstScaleError: string;
  lForm: TCustomForm;
  lFormEntry: TJSONObject;
  lFormName: string;
  lFormParam: TJSONValue;
  lFormPath: string;
  lForms: TList<TCustomForm>;
  lFormsJson: TJSONArray;
  lMatchCount: Integer;
  lNeedsMutation: Boolean;
  lOriginalBounds: TRect;
  lOriginalFormFontHeight: Integer;
  lOriginalFormSnapshot: TLayoutCheckFormSnapshot;
  lOriginalPpi: Integer;
  lPpi: Integer;
  lPpis: TArray<Integer>;
  lRestoreIncomplete: Boolean;
  lRestoredBounds: TRect;
  lRestoredPpi: Integer;
  lResponse: TJSONObject;
  lScaleError: string;
  lScaleSucceeded: Boolean;
  lSnapshot: TLayoutCheckControlSnapshot;
  lTargetValue: string;
  lWildcard: Boolean;
begin
  if not ParseLayoutCheckPpis(aRequest, lPpis, lError) then
  begin
    Exit(Failure('invalid_request', lError));
  end;

  lForms := TList<TCustomForm>.Create;
  try
    lWildcard := False;
    lFormParam := aRequest.GetValue('form');
    lTargetValue := RequestString(aRequest, 'target');
    if lFormParam <> nil then
    begin
      if not (lFormParam is TJSONString) then
      begin
        Exit(Failure('invalid_request', 'form must be a JSON string (form name or "*").'));
      end;
      lFormName := TJSONString(lFormParam).Value;
      if lFormName = '*' then
      begin
        lWildcard := True;
      end else if lFormName <> '' then
      begin
        lForm := FindFormByName(lFormName, lMatchCount);
        if lMatchCount > 1 then
        begin
          Exit(Failure('ambiguous_form', 'More than one current form has the requested name: ' + lFormName));
        end;
        if lForm = nil then
        begin
          Exit(Failure('form_not_found', 'Requested form was not found.'));
        end;
        lForms.Add(lForm);
      end else begin
        Exit(Failure('invalid_request', 'form must not be empty.'));
      end;
    end else if lTargetValue = '*' then
    begin
      lWildcard := True;
    end else begin
      lForm := ResolveForm(aRequest);
      if lForm = nil then
      begin
        Exit(Failure('form_not_found', 'Requested form was not found.'));
      end;
      lForms.Add(lForm);
    end;

    if lWildcard then
    begin
      for i := 0 to Pred(Screen.CustomFormCount) do
      begin
        lForm := Screen.CustomForms[i];
        if lForm.Visible and (lForm.Name <> '') then
        begin
          lForms.Add(lForm);
        end;
      end;
    end;

    lNeedsMutation := False;
    for i := 0 to Pred(lForms.Count) do
    begin
      lForm := lForms[i];
      lOriginalPpi := lForm.PixelsPerInch;
      for j := 0 to High(lPpis) do
      begin
        if lPpis[j] <> lOriginalPpi then
        begin
          lNeedsMutation := True;
          Break;
        end;
      end;
      if lNeedsMutation then
      begin
        Break;
      end;
    end;

    if lNeedsMutation and (not gMutationEnabled) then
    begin
      Exit(Failure('mutation_disabled',
        'Bridge mutations are disabled. Only current-PPI layout checks are allowed.'));
    end;

    lAnyRestoreIncomplete := False;
    lFirstScaleError := '';
    lResponse := nil;
    lFormsJson := nil;
    lBitmap := nil;
    lFindings := TJSONArray.Create;
    try
      lFormsJson := TJSONArray.Create;
      lBitmap := TBitmap.Create;
      lBitmap.SetSize(1, 1);
      for i := 0 to Pred(lForms.Count) do
      begin
        lForm := lForms[i];
        lOriginalPpi := lForm.PixelsPerInch;
        lOriginalFormSnapshot := CaptureLayoutFormSnapshot(lForm);
        lOriginalBounds := lOriginalFormSnapshot.Bounds;
        lOriginalFormFontHeight := lOriginalFormSnapshot.FontHeight;
        lFormPath := lForm.Name;
        if lFormPath = '' then
        begin
          lFormPath := lForm.ClassName;
        end;

        lRestoreIncomplete := False;
        lScaleError := '';
        lControlDrifts := nil;
        lDrift := nil;
        lFormEntry := nil;
        lCheckedPpis := nil;
        lControlSnapshots := nil;
        try
          lCheckedPpis := TJSONArray.Create;
          lControlSnapshots := TList<TLayoutCheckControlSnapshot>.Create;
          CaptureLayoutControlSnapshots(lForm, lFormPath, lControlSnapshots);
          lCheckedPpis.Add(lOriginalPpi);
          lBaselineOverlaps := THashSet<string>.Create(TStringComparer.Ordinal);
          try
            CheckLayoutContainer(lForm, lForm, lFormPath, lOriginalPpi, True, lBitmap, lBaselineOverlaps,
              lFindings);

            for j := 0 to High(lPpis) do
            begin
              lPpi := lPpis[j];
              if lPpi = lOriginalPpi then
              begin
                Continue;
              end;

              lAttemptedPpi := lPpi;
              lScaleSucceeded := False;
              try
                try
                  lForm.ScaleForPPI(lPpi);
                  lForm.Realign;
                  lScaleSucceeded := True;
                  lCheckedPpis.Add(lPpi);
                  CheckLayoutContainer(lForm, lForm, lFormPath, lPpi, False, lBitmap, lBaselineOverlaps,
                    lFindings);
                except
                  on lEx: Exception do
                  begin
                    lScaleError := lEx.ClassName + ': ' + lEx.Message;
                  end;
                end;
              finally
                if (lForm.PixelsPerInch <> lOriginalPpi) or (lAttemptedPpi <> lOriginalPpi) then
                begin
                  try
                    if lForm.PixelsPerInch <> lOriginalPpi then
                    begin
                      lForm.ScaleForPPI(lOriginalPpi);
                      lForm.Realign;
                      if HasLayoutSnapshotDrift(lForm, lOriginalFormSnapshot, lControlSnapshots) then
                      begin
                        RestoreLayoutSnapshot(lForm, lOriginalFormSnapshot, lControlSnapshots);
                      end;
                    end else if not lScaleSucceeded then
                    begin
                      // ScaleForPPI raised before updating FPixelsPerInch; child controls and bounds
                      // may already be partially scaled, so unwind what VCL allows and flag restoreIncomplete.
                      TAgentBridgeWinControlAccess(lForm).ScaleControlsForDpi(lOriginalPpi);
                      RestoreLayoutFormState(lForm, lOriginalFormSnapshot);
                      lForm.Realign;
                      lRestoreIncomplete := True;
                    end;
                  except
                    on lRestoreEx: Exception do
                    begin
                      lRestoreIncomplete := True;
                      if lScaleError <> '' then
                      begin
                        lScaleError := lScaleError + '; restore failed: ' + lRestoreEx.ClassName + ': ' +
                          lRestoreEx.Message;
                      end else begin
                        lScaleError := 'Restore failed: ' + lRestoreEx.ClassName + ': ' + lRestoreEx.Message;
                      end;
                    end;
                  end;
                end;
              end;

              if lForm.PixelsPerInch <> lOriginalPpi then
              begin
                lRestoreIncomplete := True;
              end;
              if lScaleError <> '' then
              begin
                Break;
              end;
            end;
          finally
            lBaselineOverlaps.Free;
          end;

          if lRestoreIncomplete then
          begin
            lAnyRestoreIncomplete := True;
          end;
          if (lScaleError <> '') and (lFirstScaleError = '') then
          begin
            lFirstScaleError := lScaleError;
          end;

          lRestoredPpi := lForm.PixelsPerInch;
          lRestoredBounds := lForm.BoundsRect;
          lDriftLeft := lRestoredBounds.Left - lOriginalBounds.Left;
          lDriftTop := lRestoredBounds.Top - lOriginalBounds.Top;
          lDriftWidth := lRestoredBounds.Width - lOriginalBounds.Width;
          lDriftHeight := lRestoredBounds.Height - lOriginalBounds.Height;
          lDriftPpi := lRestoredPpi - lOriginalPpi;
          lDriftFontHeight := lForm.Font.Height - lOriginalFormFontHeight;

          lControlDrifts := TJSONArray.Create;
          for j := 0 to Pred(lControlSnapshots.Count) do
          begin
            lSnapshot := lControlSnapshots[j];
            if csDestroying in lSnapshot.Control.ComponentState then
            begin
              Continue;
            end;
            lCtrlBounds := lSnapshot.Control.BoundsRect;
            lCtrlDriftLeft := lCtrlBounds.Left - lSnapshot.Bounds.Left;
            lCtrlDriftTop := lCtrlBounds.Top - lSnapshot.Bounds.Top;
            lCtrlDriftWidth := lCtrlBounds.Width - lSnapshot.Bounds.Width;
            lCtrlDriftHeight := lCtrlBounds.Height - lSnapshot.Bounds.Height;
            lCtrlDriftFontHeight := 0;
            if lSnapshot.HasOwnFont then
            begin
              lCtrlDriftFontHeight := TAgentBridgeControlAccess(lSnapshot.Control).Font.Height - lSnapshot.FontHeight;
            end;
            if (lCtrlDriftLeft <> 0) or (lCtrlDriftTop <> 0) or (lCtrlDriftWidth <> 0) or
              (lCtrlDriftHeight <> 0) or (lCtrlDriftFontHeight <> 0) then
            begin
              lControlDrift := TJSONObject.Create;
              lControlDrifts.AddElement(lControlDrift);
              lControlDrift.AddPair('control', lSnapshot.Control.Name);
              lControlDrift.AddPair('path', lSnapshot.Path);
              lControlDrift.AddPair('className', lSnapshot.Control.ClassName);
              AddInt(lControlDrift, 'left', lCtrlDriftLeft);
              AddInt(lControlDrift, 'top', lCtrlDriftTop);
              AddInt(lControlDrift, 'width', lCtrlDriftWidth);
              AddInt(lControlDrift, 'height', lCtrlDriftHeight);
              AddInt(lControlDrift, 'fontHeight', lCtrlDriftFontHeight);
            end;
          end;

          lDrift := TJSONObject.Create;
          AddInt(lDrift, 'left', lDriftLeft);
          AddInt(lDrift, 'top', lDriftTop);
          AddInt(lDrift, 'width', lDriftWidth);
          AddInt(lDrift, 'height', lDriftHeight);
          AddInt(lDrift, 'ppi', lDriftPpi);
          AddInt(lDrift, 'fontHeight', lDriftFontHeight);
          AddInt(lDrift, 'controlDriftCount', lControlDrifts.Count);
          lDrifted := (lDriftPpi <> 0) or (lDriftLeft <> 0) or (lDriftTop <> 0) or (lDriftWidth <> 0) or
            (lDriftHeight <> 0) or (lDriftFontHeight <> 0) or (lControlDrifts.Count > 0);
          lDrift.AddPair('controls', lControlDrifts);
          lControlDrifts := nil;
          AddBool(lDrift, 'drifted', lDrifted);

          lFormEntry := TJSONObject.Create;
          lFormEntry.AddPair('formName', lForm.Name);
          lFormEntry.AddPair('className', lForm.ClassName);
          AddInt(lFormEntry, 'originalPpi', lOriginalPpi);
          AddInt(lFormEntry, 'restoredPpi', lRestoredPpi);
          lFormEntry.AddPair('checkedPpis', lCheckedPpis);
          lCheckedPpis := nil;
          lFormEntry.AddPair('originalBounds', RectJson(lOriginalBounds));
          lFormEntry.AddPair('restoredBounds', RectJson(lRestoredBounds));
          lFormEntry.AddPair('drift', lDrift);
          lDrift := nil;
          AddBool(lFormEntry, 'restoreIncomplete', lRestoreIncomplete);
          if lScaleError <> '' then
          begin
            lFormEntry.AddPair('error', lScaleError);
          end;
          lFormsJson.AddElement(lFormEntry);
          lFormEntry := nil;
        finally
          lFormEntry.Free;
          lDrift.Free;
          lControlDrifts.Free;
          lControlSnapshots.Free;
          lCheckedPpis.Free;
        end;
      end;

      if lNeedsMutation then
      begin
        InvalidateSnapshot;
        lResponse := SuccessMutation('form.layoutCheck', 'vcl-scale-for-ppi', True);
      end else begin
        lResponse := SuccessCommand('form.layoutCheck');
        AddBool(lResponse, 'snapshotInvalidated', False);
        AddBool(lResponse, 'mayBlockSynchronously', False);
      end;
      AddBool(lResponse, 'mutated', lNeedsMutation);
      AddBool(lResponse, 'restoreIncomplete', lAnyRestoreIncomplete);
      if lFirstScaleError <> '' then
      begin
        lResponse.AddPair('error', lFirstScaleError);
      end;
      AddInt(lResponse, 'formCount', lFormsJson.Count);
      lResponse.AddPair('forms', lFormsJson);
      lFormsJson := nil;
      AddInt(lResponse, 'findingCount', lFindings.Count);
      lResponse.AddPair('findings', lFindings);
      lFindings := nil;
      Result := lResponse;
      lResponse := nil;
    finally
      lResponse.Free;
      lBitmap.Free;
      lFormsJson.Free;
      lFindings.Free;
    end;
  finally
    lForms.Free;
  end;
end;

function TAccessibilityAgentBridgeState.ExecuteFormMapPrepared(aRequest: TJSONObject;
  out aPrepared: TAgentBridgePreparedResponse): TJSONObject;
var
  lForm: TCustomForm;
begin
  aPrepared := nil;
  lForm := ResolveForm(aRequest);
  if lForm = nil then
  begin
    Exit(Failure('form_not_found', 'Requested form was not found.'));
  end;

  aPrepared := BuildFormMapPrepared(lForm, RequestBool(aRequest, 'includeAccessibility', True),
    RequestBool(aRequest, 'visibleOnly', False), RequestMapDetail(aRequest),
    RequestBoundedInt(aRequest, 'maxDepth', cFormMapDefaultMaxDepth, 0, cFormMapMaximumMaxDepth),
    RequestBoundedInt(aRequest, 'maxChildren', cFormMapDefaultMaxChildren, 1, cFormMapMaximumMaxChildren),
    RequestBoundedInt(aRequest, 'maxControls', cFormMapDefaultMaxControls, 1, cFormMapMaximumMaxControls),
    RequestIncludesMaskedText(aRequest));
  Result := nil;
end;

function TAccessibilityAgentBridgeState.ExecuteProviderMapPrepared(aRequest: TJSONObject;
  out aPrepared: TAgentBridgePreparedResponse): TJSONObject;
var
  lForm: TCustomForm;
begin
  aPrepared := nil;
  lForm := ResolveForm(aRequest);
  if lForm = nil then
  begin
    Exit(Failure('form_not_found', 'Requested form was not found.'));
  end;

  aPrepared := BuildProviderMapPrepared(lForm, RequestMapDetail(aRequest),
    RequestBoundedInt(aRequest, 'maxDepth', 3, 0, 16), RequestBoundedInt(aRequest, 'maxChildren', 200, 1, 2000),
    RequestIncludesMaskedText(aRequest));
  Result := nil;
end;

function TAccessibilityAgentBridgeState.ExecuteFormsList: TJSONObject;
var
  i: Integer;
  lForms: TJSONArray;
  lResponse: TJSONObject;
begin
  lForms := TJSONArray.Create;
  for i := 0 to Pred(Screen.CustomFormCount) do
  begin
    if Screen.CustomForms[i].Visible then
    begin
      lForms.AddElement(FormSummaryJson(Screen.CustomForms[i]));
    end;
  end;

  lResponse := TJSONObject.Create;
  AddBool(lResponse, 'ok', True);
  lResponse.AddPair('cmd', 'forms.list');
  AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
  lResponse.AddPair('forms', lForms);
  Result := lResponse;
end;

function TAccessibilityAgentBridgeState.ExecuteHello: TJSONObject;
var
  lCapabilities: TJSONArray;
  lResponse: TJSONObject;
begin
  lCapabilities := TJSONArray.Create;
  lCapabilities.AddElement(TJSONString.Create('background-command-mode'));
  lCapabilities.AddElement(TJSONString.Create('snapshot-refs-v2'));
  lCapabilities.AddElement(TJSONString.Create('atomic-control-targets'));
  lCapabilities.AddElement(TJSONString.Create('action-invoke'));
  lCapabilities.AddElement(TJSONString.Create('control-properties'));
  lCapabilities.AddElement(TJSONString.Create('app-commands'));
  lCapabilities.AddElement(TJSONString.Create('checklist-set-checked'));
  lCapabilities.AddElement(TJSONString.Create('form-layout-check'));
  lResponse := TJSONObject.Create;
  AddBool(lResponse, 'ok', True);
  lResponse.AddPair('cmd', 'hello');
  AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
  lResponse.AddPair('frameworkName', cAccessibilityFrameworkName);
  AddUInt(lResponse, 'processId', GetCurrentProcessId);
  AddBool(lResponse, 'mutationEnabled', gMutationEnabled);
  lResponse.AddPair('capabilities', lCapabilities);
  Result := lResponse;
end;

function TAccessibilityAgentBridgeState.ExecuteHitTest(aRequest: TJSONObject): TJSONObject;
var
  lControl: TControl;
  lPoint: TPoint;
  lRef: string;
  x: Integer;
  y: Integer;
  lResponse: TJSONObject;
begin
  if (not RequestInt(aRequest, 'x', x)) or (not RequestInt(aRequest, 'y', y)) then
  begin
    Exit(Failure('invalid_request', 'hitTest requires integer x and y.'));
  end;

  lPoint := Point(x, y);
  lControl := HitControlAt(lPoint);
  if lControl = nil then
  begin
    Exit(Failure('no_hit', 'No VCL control was found at the requested point.'));
  end;

  if not RefForControl(lControl, lRef) then
  begin
    Exit(Failure('no_snapshot_ref', 'Hit control is not part of the current snapshot.'));
  end;

  lResponse := TJSONObject.Create;
  AddBool(lResponse, 'ok', True);
  lResponse.AddPair('cmd', 'hitTest');
  AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
  AddUInt(lResponse, 'snapshotId', fSnapshotId);
  lResponse.AddPair('ref', lRef);
  lResponse.AddPair('name', lControl.Name);
  lResponse.AddPair('className', lControl.ClassName);
  Result := lResponse;
end;

function TAccessibilityAgentBridgeState.ExecuteInvoke(aRequest: TJSONObject): TJSONObject;
var
  lControl: TControl;
  lFailure: TJSONObject;
  lOperation: TAgentBridgeOperation;
  lOperationId: string;
begin
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  if not ResolveRequestControl(aRequest, True, lControl, lFailure) then
  begin
    Exit(lFailure);
  end;

  if not ((lControl is TCustomButton) or (lControl is TSpeedButton) or (lControl is TToolButton) or
    (lControl.Action <> nil)) then
  begin
    Exit(Failure('unsupported_control', 'Control does not expose a supported invoke action.'));
  end;

  if not MakeOperationRoom then
  begin
    Exit(Failure('operation_limit', 'Too many queued or running bridge operations.'));
  end;

  Inc(fNextOperationSequence);
  lOperationId := 'op' + UIntToStr(fNextOperationSequence);
  lOperation := TAgentBridgeOperation.Create(lOperationId, fNextOperationSequence, lControl);
  try
    InvalidateSnapshot;
    fOperations.Add(lOperationId, lOperation);
  except
    lOperation.Free;
    raise;
  end;

  try
    TThread.ForceQueue(nil, RunQueuedOperation);
  except
    fOperations.Remove(lOperationId);
    raise;
  end;
  Result := SuccessMutation('control.invoke', 'queued-vcl-event-invocation');
  Result.AddPair('operationId', lOperationId);
  Result.AddPair('status', 'queued');
end;

function TryResolveMutationFormHandle(aTarget: TJSONObject; out aForm: TCustomForm): Boolean;
var
  i: Integer;
  lForm: TCustomForm;
  lFormHandle: UInt64;
  lValue: TJSONValue;
begin
  aForm := nil;
  lValue := aTarget.GetValue('formHandle');
  if (lValue = nil) or (lValue.ClassType <> TJSONNumber) or
    (not TryStrToUInt64(lValue.Value, lFormHandle)) or (lFormHandle = 0) then
  begin
    Exit(False);
  end;

  for i := 0 to Pred(Screen.CustomFormCount) do
  begin
    lForm := Screen.CustomForms[i];
    if lForm.HandleAllocated and
      (UInt64(NativeUInt(TAgentBridgeWinControlAccess(lForm).WindowHandle)) = lFormHandle) then
    begin
      aForm := lForm;
      Break;
    end;
  end;

  // A valid number can identify no current form.
  Result := True;
end;

function TAccessibilityAgentBridgeState.ExecuteActionInvoke(aRequest: TJSONObject): TJSONObject;
var
  lAction: TCustomAction;
  lComponent: TComponent;
  lComponentName: string;
  lComponentNameValue: TJSONValue;
  lDataModule: TDataModule;
  lDataModuleName: string;
  lDataModuleNamePresent: Boolean;
  lDataModuleNameValue: TJSONValue;
  lForm: TCustomForm;
  lFormHandlePresent: Boolean;
  lFormName: string;
  lFormNamePresent: Boolean;
  lFormNameValue: TJSONValue;
  lMatchCount: Integer;
  lMenuItem: TMenuItem;
  lOperation: TAgentBridgeOperation;
  lOperationId: string;
  lOwner: TComponent;
  lOwnerSelectorCount: Integer;
  lTarget: TJSONObject;
  lTargetValue: TJSONValue;
begin
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  lTargetValue := aRequest.GetValue('target');
  if not (lTargetValue is TJSONObject) then
  begin
    Exit(Failure('invalid_request', 'Action target must be an object.'));
  end;
  lTarget := TJSONObject(lTargetValue); //PALOFF STWA6 guarded by JSON type assertion
  if lTarget.Count <> 2 then
  begin
    Exit(Failure('invalid_request', 'Action target requires exactly one owner selector and componentName.'));
  end;
  lComponentNameValue := lTarget.GetValue('componentName');
  lFormNamePresent := lTarget.GetValue('formName') <> nil;
  lFormHandlePresent := lTarget.GetValue('formHandle') <> nil;
  lDataModuleNamePresent := lTarget.GetValue('dataModuleName') <> nil;
  lOwnerSelectorCount := 0;
  if lFormNamePresent then
  begin
    Inc(lOwnerSelectorCount);
  end;
  if lFormHandlePresent then
  begin
    Inc(lOwnerSelectorCount);
  end;
  if lDataModuleNamePresent then
  begin
    Inc(lOwnerSelectorCount);
  end;
  if (lComponentNameValue = nil) or (lComponentNameValue.ClassType <> TJSONString) or
    (lOwnerSelectorCount <> 1) then
  begin
    Exit(Failure('invalid_request', 'Action target requires componentName and exactly one owner selector.'));
  end;
  lComponentName := lComponentNameValue.Value;
  if lComponentName = '' then
  begin
    Exit(Failure('invalid_request', 'Action target componentName must not be empty.'));
  end;

  lForm := nil;
  if lFormNamePresent then
  begin
    lFormNameValue := lTarget.GetValue('formName');
    if (lFormNameValue.ClassType <> TJSONString) or (lFormNameValue.Value = '') then
    begin
      Exit(Failure('invalid_request', 'Action target formName must be a non-empty string.'));
    end;
    lFormName := lFormNameValue.Value;
    lForm := FindFormByName(lFormName, lMatchCount);
    if lMatchCount > 1 then
    begin
      Exit(Failure('ambiguous_form', 'More than one current form has the requested name: ' + lFormName));
    end;
    if lForm = nil then
    begin
      Exit(Failure('form_not_found', 'Requested form is not a current VCL form.'));
    end;
    lOwner := lForm;
  end else if lFormHandlePresent then
  begin
    if not TryResolveMutationFormHandle(lTarget, lForm) then
    begin
      Exit(Failure('invalid_request', 'Action target formHandle must be a non-zero integer.'));
    end;
    if lForm = nil then
    begin
      Exit(Failure('form_not_found', 'Requested form handle is not a current VCL form.'));
    end;
    lOwner := lForm;
  end else begin
    lDataModuleNameValue := lTarget.GetValue('dataModuleName');
    if (lDataModuleNameValue.ClassType <> TJSONString) or (lDataModuleNameValue.Value = '') then
    begin
      Exit(Failure('invalid_request', 'Action target dataModuleName must be a non-empty string.'));
    end;
    lDataModuleName := lDataModuleNameValue.Value;
    lDataModule := FindDataModuleByName(lDataModuleName, lMatchCount);
    if lMatchCount > 1 then
    begin
      Exit(Failure('ambiguous_data_module',
        'More than one current data module has the requested name: ' + lDataModuleName));
    end;
    if lDataModule = nil then
    begin
      Exit(Failure('data_module_not_found', 'Requested data module is not a current VCL data module.'));
    end;
    if csDestroying in lDataModule.ComponentState then
    begin
      Exit(Failure('data_module_not_actionable', 'Requested data module is being destroyed.'));
    end;
    lOwner := lDataModule;
  end;
  if (lForm <> nil) and
    ((csDestroying in lForm.ComponentState) or (not lForm.Visible) or (not lForm.Enabled)) then
  begin
    Exit(Failure('form_not_actionable', 'Requested form is not actionable.'));
  end;

  lComponent := FindComponentByName(lOwner, lComponentName, lMatchCount);
  if lMatchCount > 1 then
  begin
    Exit(Failure('ambiguous_component',
      'More than one component under the requested form has the name: ' + lComponentName));
  end;
  if lComponent = nil then
  begin
    Exit(Failure('component_not_found', 'Requested action component was not found: ' + lComponentName));
  end;
  if not ((lComponent is TCustomAction) or (lComponent is TMenuItem)) then
  begin
    Exit(Failure('unsupported_component', 'Component does not expose a supported VCL action or menu command.'));
  end;
  if lComponent is TCustomAction then
  begin
    lAction := TCustomAction(lComponent); //PALOFF STWA6 guarded by component type assertion
    if (csDestroying in lAction.ComponentState) or (not lAction.Visible) or (not lAction.Enabled) then
    begin
      Exit(Failure('action_not_actionable', 'Requested action is hidden, disabled, or being destroyed.'));
    end;
  end else begin
    lMenuItem := TMenuItem(lComponent); //PALOFF STWA6 guarded by component type assertion
    if (csDestroying in lMenuItem.ComponentState) or (not lMenuItem.Visible) or (not lMenuItem.Enabled) then
    begin
      Exit(Failure('action_not_actionable', 'Requested menu command is hidden, disabled, or being destroyed.'));
    end;
    if (not Assigned(lMenuItem.OnClick)) and (lMenuItem.Action = nil) and (not lMenuItem.AutoCheck) then
    begin
      Exit(Failure('unsupported_component', 'Menu component does not expose an invokable command.'));
    end;
  end;

  if not MakeOperationRoom then
  begin
    Exit(Failure('operation_limit', 'Too many queued or running bridge operations.'));
  end;

  Inc(fNextOperationSequence);
  lOperationId := 'op' + UIntToStr(fNextOperationSequence);
  lOperation := TAgentBridgeOperation.Create(lOperationId, fNextOperationSequence, lComponent);
  try
    InvalidateSnapshot;
    fOperations.Add(lOperationId, lOperation);
  except
    lOperation.Free;
    raise;
  end;

  try
    TThread.ForceQueue(nil, RunQueuedOperation);
  except
    fOperations.Remove(lOperationId);
    raise;
  end;
  Result := SuccessMutation('action.invoke', 'queued-vcl-action-invocation');
  Result.AddPair('operationId', lOperationId);
  Result.AddPair('status', 'queued');
end;

function TAccessibilityAgentBridgeState.ExecuteKeyboardTab(aRequest: TJSONObject): TJSONObject;
var
  lForm: TCustomForm;
  lForward: Boolean;
  lShift: string;
begin
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  lForm := fForm;
  if lForm = nil then
  begin
    lForm := Screen.ActiveCustomForm;
  end;
  if lForm = nil then
  begin
    Exit(Failure('form_not_found', 'No form is available for keyboard.tab.'));
  end;

  lShift := LowerCase(RequestString(aRequest, 'shift'));
  lForward := not ((lShift = 'true') or (lShift = '1'));
  InvalidateSnapshot;
  TAgentBridgeWinControlAccess(lForm).SelectNext(lForm.ActiveControl, lForward, True);
  if lForm.ActiveControl = nil then
  begin
    Exit(Failure('no_tab_target', 'No tab-stop controls were found.'));
  end;

  Result := SuccessMutation('keyboard.tab', 'keyboard-equivalent-navigation');
end;

function TAccessibilityAgentBridgeState.ExecuteOperationStatus(aRequest: TJSONObject): TJSONObject;
var
  lConsume: Boolean;
  lConsumeValue: TJSONValue;
  lOperation: TAgentBridgeOperation;
  lOperationId: string;
  lOperationIdValue: TJSONValue;
  lTerminal: Boolean;
begin
  lOperationIdValue := aRequest.GetValue('operationId');
  if (lOperationIdValue = nil) or (lOperationIdValue.ClassType <> TJSONString) or
    (lOperationIdValue.Value = '') then
  begin
    Exit(Failure('invalid_request', 'operation.status requires a non-empty string operationId.'));
  end;
  lOperationId := lOperationIdValue.Value;

  lConsume := True;
  lConsumeValue := aRequest.GetValue('consume');
  if lConsumeValue <> nil then
  begin
    if not (lConsumeValue is TJSONBool) then
    begin
      Exit(Failure('invalid_request', 'operation.status consume must be Boolean.'));
    end;
    lConsume := TJSONBool(lConsumeValue).AsBoolean; //PALOFF STWA6 guarded by is TJSONBool
  end;

  if not fOperations.TryGetValue(lOperationId, lOperation) then
  begin
    Exit(Failure('operation_not_found', 'The requested bridge operation is not retained.'));
  end;

  lTerminal := lOperation.Status in [abosSucceeded, abosFailed];
  Result := SuccessCommand('operation.status');
  Result.AddPair('driveMode', 'background-command');
  Result.AddPair('operationId', lOperation.Id);
  Result.AddPair('status', OperationStatusName(lOperation.Status));
  AddBool(Result, 'terminal', lTerminal);
  AddBool(Result, 'consumed', lConsume and lTerminal);
  if lOperation.Status = abosFailed then
  begin
    Result.AddPair('operationErrorCode', lOperation.ErrorCode);
    Result.AddPair('operationMessage', lOperation.ErrorMessage);
  end;

  if lConsume and lTerminal then
  begin
    fOperations.Remove(lOperationId);
  end;
end;

function TAccessibilityAgentBridgeState.ExecuteProviderHotspots: TJSONObject;
var
  lMetrics: TJSONValue;
  lResponse: TJSONObject;
begin
  lMetrics := TJSONObject.ParseJSONValue(
    TAccessibilityDiagnostics.ProviderHotspotMetrics.ToJson('agent-bridge', 'diagnostics'), True, True);
  if not (lMetrics is TJSONObject) then
  begin
    lMetrics.Free;
    Exit(Failure('metrics_json_error', 'Provider hotspot metrics could not be serialized.'));
  end;

  lResponse := TJSONObject.Create;
  AddBool(lResponse, 'ok', True);
  lResponse.AddPair('cmd', 'diagnostics.providerHotspots');
  AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
  lResponse.AddPair('metrics', lMetrics);
  Result := lResponse;
end;

function TAccessibilityAgentBridgeState.ExecuteSelect(aRequest: TJSONObject): TJSONObject;
var
  i: Integer;
  j: Integer;
  lChanged: Boolean;
  lComboBox: TCustomComboBox;
  lControl: TControl;
  lFailure: TJSONObject;
  lIndex: Integer;
  lIndexValue: TJSONValue;
  lIndices: TJSONArray;
  lIndicesValue: TJSONValue;
  lItems: TStrings;
  lListBox: TCustomListBox;
  lMatchCount: Integer;
  lSelectorCount: Integer;
  lSelectionBits: TBits;
  lText: string;
  lTextValue: TJSONValue;
  lTexts: TJSONArray;
  lTextsValue: TJSONValue;
begin
  lComboBox := nil;
  lListBox := nil;
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  lIndexValue := aRequest.GetValue('index');
  lTextValue := aRequest.GetValue('text');
  lIndicesValue := aRequest.GetValue('indices');
  lTextsValue := aRequest.GetValue('texts');
  lSelectorCount := 0;
  if lIndexValue <> nil then
  begin
    Inc(lSelectorCount);
  end;
  if lTextValue <> nil then
  begin
    Inc(lSelectorCount);
  end;
  if lIndicesValue <> nil then
  begin
    Inc(lSelectorCount);
  end;
  if lTextsValue <> nil then
  begin
    Inc(lSelectorCount);
  end;
  if (lSelectorCount <> 1) or
    ((lIndexValue <> nil) and not (lIndexValue is TJSONNumber)) or
    ((lTextValue <> nil) and (lTextValue.ClassType <> TJSONString)) or
    ((lIndicesValue <> nil) and not (lIndicesValue is TJSONArray)) or
    ((lTextsValue <> nil) and not (lTextsValue is TJSONArray)) then
  begin
    Exit(Failure('invalid_request',
      'control.select requires exactly one index, text, indices, or texts selector.'));
  end;

  if not ResolveRequestControl(aRequest, True, lControl, lFailure) then
  begin
    Exit(lFailure);
  end;

  if lControl is TCustomListBox then
  begin
    lListBox := TCustomListBox(lControl);
    lItems := lListBox.Items;
  end else if lControl is TCustomComboBox then
  begin
    lComboBox := TCustomComboBox(lControl);
    lItems := lComboBox.Items;
  end else begin
    Exit(Failure('unsupported_control', 'Control does not expose a supported single selection.'));
  end;

  if (lListBox <> nil) and lListBox.MultiSelect then
  begin
    if (lIndicesValue = nil) and (lTextsValue = nil) then
    begin
      Exit(Failure('unsupported_control', 'Multi-select lists require an indices or texts array.'));
    end;

    lSelectionBits := TBits.Create;
    try
      lSelectionBits.Size := lItems.Count;
      if lIndicesValue <> nil then
      begin
        lIndices := TJSONArray(lIndicesValue); //PALOFF STWA6 guarded by is TJSONArray
        for i := 0 to Pred(lIndices.Count) do
        begin
          if not (lIndices.Items[i] is TJSONNumber) or not TryStrToInt(lIndices.Items[i].Value, lIndex) then
          begin
            Exit(Failure('invalid_request', 'control.select indices must contain only integers.'));
          end;
          if (lIndex < 0) or (lIndex >= lItems.Count) then
          begin
            Exit(Failure('index_out_of_bounds', 'Selection index is outside the available item range.'));
          end;
          lSelectionBits[lIndex] := True;
        end;
      end else begin
        lTexts := TJSONArray(lTextsValue); //PALOFF STWA6 guarded by is TJSONArray
        for i := 0 to Pred(lTexts.Count) do
        begin
          if lTexts.Items[i].ClassType <> TJSONString then
          begin
            Exit(Failure('invalid_request', 'control.select texts must contain only strings.'));
          end;
          lText := lTexts.Items[i].Value;
          lIndex := -1;
          lMatchCount := 0;
          for j := 0 to Pred(lItems.Count) do
          begin
            if lItems[j] = lText then
            begin
              lIndex := j;
              Inc(lMatchCount);
            end;
          end;
          if lMatchCount = 0 then
          begin
            Exit(Failure('item_not_found', 'No item exactly matches the requested text.'));
          end;
          if lMatchCount > 1 then
          begin
            Exit(Failure('ambiguous_item_text', 'More than one item exactly matches the requested text.'));
          end;
          lSelectionBits[lIndex] := True;
        end;
      end;

      lChanged := False;
      for i := 0 to Pred(lItems.Count) do
      begin
        if lListBox.Selected[i] <> lSelectionBits[i] then
        begin
          lChanged := True;
          Break;
        end;
      end;

      InvalidateSnapshot;
      if lChanged then
      begin
        for i := 0 to Pred(lItems.Count) do
        begin
          lListBox.Selected[i] := lSelectionBits[i];
        end;
        lListBox.Perform(CN_COMMAND, MakeWParam(0, LBN_SELCHANGE), 0);
      end;
    finally
      lSelectionBits.Free;
    end;
    Exit(SuccessMutation('control.select', 'vcl-selection-notification'));
  end;

  if (lIndicesValue <> nil) or (lTextsValue <> nil) then
  begin
    Exit(Failure('invalid_request', 'Single-select lists and combos require an index or text selector.'));
  end;

  if lIndexValue <> nil then
  begin
    if not TryStrToInt(lIndexValue.Value, lIndex) then
    begin
      Exit(Failure('invalid_request', 'control.select index must be an integer.'));
    end;
  end else begin
    lText := lTextValue.Value;
    lIndex := -1;
    for i := 0 to Pred(lItems.Count) do
    begin
      if lItems[i] = lText then
      begin
        lIndex := i;
        Break;
      end;
    end;
    if lIndex < 0 then
    begin
      Exit(Failure('item_not_found', 'No item exactly matches the requested text.'));
    end;
  end;

  if (lIndex < 0) or (lIndex >= lItems.Count) then
  begin
    Exit(Failure('index_out_of_bounds', 'Selection index is outside the available item range.'));
  end;

  InvalidateSnapshot;
  if lControl is TCustomListBox then
  begin
    if lListBox.ItemIndex <> lIndex then
    begin
      lListBox.ItemIndex := lIndex;
      lListBox.Perform(CN_COMMAND, MakeWParam(0, LBN_SELCHANGE), 0);
    end;
  end else if lComboBox.ItemIndex <> lIndex then
  begin
    lComboBox.ItemIndex := lIndex;
    lComboBox.Perform(CN_COMMAND, MakeWParam(0, CBN_SELCHANGE), 0);
  end;

  Result := SuccessMutation('control.select', 'vcl-selection-notification');
end;

function TAccessibilityAgentBridgeState.ExecuteSetChecked(aRequest: TJSONObject): TJSONObject;
var
  lAfter: TCheckBoxState;
  lBefore: TCheckBoxState;
  lChanged: Boolean;
  lCheckBox: TCustomCheckBox;
  lCheckList: TCustomCheckListBox;
  lChecked: Boolean;
  lCheckedValue: TJSONValue;
  lControl: TControl;
  lFailure: TJSONObject;
  lIndex: Integer;
  lIndexValue: TJSONValue;
  lRadioButton: TRadioButton;
  lStateText: string;
  lStateValue: TJSONValue;
  lTargetState: TCheckBoxState;
begin
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  lCheckedValue := aRequest.GetValue('checked');
  lStateValue := aRequest.GetValue('state');
  if lStateValue <> nil then
  begin
    if lStateValue.ClassType <> TJSONString then
    begin
      Exit(Failure('invalid_request', 'control.setChecked state must be "checked", "unchecked", or "grayed".'));
    end;
    lStateText := lStateValue.Value;
    if SameText(lStateText, 'checked') then
    begin
      lTargetState := cbChecked;
      lChecked := True;
    end else if SameText(lStateText, 'unchecked') then
    begin
      lTargetState := cbUnchecked;
      lChecked := False;
    end else if SameText(lStateText, 'grayed') then
    begin
      lTargetState := cbGrayed;
      lChecked := False;
    end else begin
      Exit(Failure('invalid_request', 'control.setChecked state must be "checked", "unchecked", or "grayed".'));
    end;
    if lCheckedValue <> nil then
    begin
      if (not (lCheckedValue is TJSONBool)) or (lTargetState = cbGrayed) or
        (TJSONBool(lCheckedValue).AsBoolean <> lChecked) then //PALOFF STWA6 guarded by is TJSONBool
      begin
        Exit(Failure('invalid_request', 'control.setChecked checked value conflicts with state.'));
      end;
    end;
  end else begin
    if not (lCheckedValue is TJSONBool) then
    begin
      Exit(Failure('invalid_request', 'control.setChecked requires a Boolean checked value or state.'));
    end;
    lChecked := TJSONBool(lCheckedValue).AsBoolean; //PALOFF STWA6 guarded by is TJSONBool
    if lChecked then
    begin
      lTargetState := cbChecked;
    end else begin
      lTargetState := cbUnchecked;
    end;
  end;

  lIndex := -1;
  lIndexValue := aRequest.GetValue('index');
  if lIndexValue <> nil then
  begin
    if (not (lIndexValue is TJSONNumber)) or (not TryStrToInt(lIndexValue.Value, lIndex)) then
    begin
      Exit(Failure('invalid_request', 'control.setChecked index must be an integer.'));
    end;
  end;

  if not ResolveRequestControl(aRequest, True, lControl, lFailure) then
  begin
    Exit(lFailure);
  end;

  if lControl is TCustomCheckListBox then
  begin
    if lIndexValue = nil then
    begin
      Exit(Failure('invalid_request', 'control.setChecked requires an integer index for TCustomCheckListBox.'));
    end;
    lCheckList := TCustomCheckListBox(lControl);
    if (lIndex < 0) or (lIndex >= lCheckList.Items.Count) then
    begin
      Exit(Failure('index_out_of_bounds', 'CheckListBox item index is outside the available item range.'));
    end;
    if lCheckList.Header[lIndex] then
    begin
      Exit(Failure('unsupported_control', 'CheckListBox header items cannot be checked.'));
    end;
    if not lCheckList.ItemEnabled[lIndex] then
    begin
      Exit(Failure('control_disabled', 'CheckListBox item is disabled.'));
    end;
    if (lTargetState = cbGrayed) and not lCheckList.AllowGrayed then
    begin
      Exit(Failure('invalid_request', 'CheckListBox does not allow grayed state.'));
    end;

    lBefore := lCheckList.State[lIndex];
    InvalidateSnapshot;
    if lBefore <> lTargetState then
    begin
      lCheckList.State[lIndex] := lTargetState;
      TAgentBridgeCheckListBoxAccess(lCheckList).ClickCheck;
      if (lIndex >= 0) and (lIndex < lCheckList.Items.Count) then
      begin
        lAfter := lCheckList.State[lIndex];
        if lAfter <> lBefore then
        begin
          TAccessibilityManagerInternals.NotifyCheckListStateChanged(lCheckList, lIndex, Ord(lBefore), Ord(lAfter));
        end;
      end;
    end;
  end else begin
    if lIndexValue <> nil then
    begin
      Exit(Failure('unsupported_control', 'Indexed control.setChecked requires a TCustomCheckListBox control.'));
    end;

    if lControl is TCustomCheckBox then
    begin
      lCheckBox := lControl as TCustomCheckBox;
      if (lTargetState = cbGrayed) and not TAgentBridgeCheckBoxAccess(lCheckBox).AllowGrayed then
      begin
        Exit(Failure('invalid_request', 'CheckBox does not allow grayed state.'));
      end;
      InvalidateSnapshot;
      if lStateValue <> nil then
      begin
        TAgentBridgeCheckBoxAccess(lCheckBox).State := lTargetState;
      end else begin
        TAgentBridgeCheckBoxAccess(lCheckBox).Checked := lChecked;
      end;
    end else if lControl is TRadioButton then
    begin
      if lTargetState = cbGrayed then
      begin
        Exit(Failure('invalid_request', 'RadioButton does not support grayed state.'));
      end;
      lRadioButton := TRadioButton(lControl);
      lChanged := lRadioButton.Checked <> lChecked;
      InvalidateSnapshot;
      lRadioButton.Checked := lChecked;
      if lChanged and not lChecked then
      begin
        TAgentBridgeControlAccess(lRadioButton).Click;
      end;
    end else begin
      Exit(Failure('unsupported_control', 'Control does not expose a supported checked state.'));
    end;
  end;

  Result := SuccessMutation('control.setChecked', 'vcl-checked-state');
end;

function TAccessibilityAgentBridgeState.ExecuteSetText(aRequest: TJSONObject; aAppend: Boolean): TJSONObject;
var
  lControl: TControl;
  lCurrentText: string;
  lFailure: TJSONObject;
  lText: string;
begin
  if not gMutationEnabled then
  begin
    Exit(Failure('mutation_disabled', 'Mutation commands are disabled.'));
  end;

  if not ResolveRequestControl(aRequest, True, lControl, lFailure) then
  begin
    Exit(lFailure);
  end;

  lText := RequestString(aRequest, 'text');
  if aAppend then
  begin
    lCurrentText := ReadStringProperty(lControl, 'Text', nil);
    lText := lCurrentText + lText;
  end;

  InvalidateSnapshot;
  if not WriteStringProperty(lControl, 'Text', lText) then
  begin
    Exit(Failure('unsupported_control', 'Control does not expose a writable Text property.'));
  end;

  if aAppend then
  begin
    Result := SuccessMutation('control.typeText', 'raw-property-assignment');
  end else begin
    Result := SuccessMutation('control.setText', 'raw-property-assignment');
  end;
end;

function TAccessibilityAgentBridgeState.ExecuteWindowInfo(aRequest: TJSONObject): TJSONObject;
var
  lForm: TCustomForm;
  lResponse: TJSONObject;
begin
  lForm := ResolveForm(aRequest);
  if lForm = nil then
  begin
    Exit(Failure('form_not_found', 'Requested form was not found.'));
  end;

  lResponse := TJSONObject.Create;
  AddBool(lResponse, 'ok', True);
  lResponse.AddPair('cmd', 'window.info');
  AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
  lResponse.AddPair('window', WindowInfoJson(lForm));
  Result := lResponse;
end;

function TAccessibilityAgentBridgeState.Failure(const aErrorCode: string; const aMessage: string): TJSONObject;
begin
  Result := FailureJson(aErrorCode, aMessage);
end;

function TAccessibilityAgentBridgeState.FocusFailure(aControl: TControl; const aMessage: string): TJSONObject;
begin
  Result := Failure('focus_failed', aMessage);
  Result.AddPair('control', BuildControlTarget(aControl));
  Result.AddPair('ancestors', BuildControlAncestors(aControl));
  Result.AddPair('recommendedFallback',
    'Activate rootHandle, resolve again, and use a guarded OS click only if the refreshed target is actionable.');
end;

function TAccessibilityAgentBridgeState.FindControlByName(aOwner: TComponent; const aName: string;
  out aMatchCount: Integer): TControl;
var
  i: Integer;
  lChildMatchCount: Integer;
  lChildResult: TControl;
  lComponent: TComponent;
begin
  Result := nil;
  aMatchCount := 0;
  if aOwner = nil then
  begin
    Exit;
  end;

  if (aOwner is TControl) and SameText(aOwner.Name, aName) then
  begin
    Result := TControl(aOwner);
    Inc(aMatchCount);
  end;

  for i := 0 to Pred(aOwner.ComponentCount) do
  begin
    lComponent := aOwner.Components[i];
    lChildResult := FindControlByName(lComponent, aName, lChildMatchCount);
    Inc(aMatchCount, lChildMatchCount);
    if (Result = nil) and (lChildResult <> nil) then
    begin
      Result := lChildResult;
    end;
  end;
end;

function TAccessibilityAgentBridgeState.FindComponentByName(aOwner: TComponent; const aName: string;
  out aMatchCount: Integer): TComponent;
var
  i: Integer;
  lChildMatchCount: Integer;
  lChildResult: TComponent;
  lComponent: TComponent;
begin
  Result := nil;
  aMatchCount := 0;
  if aOwner = nil then
  begin
    Exit;
  end;

  if SameText(aOwner.Name, aName) then
  begin
    Result := aOwner;
    Inc(aMatchCount);
  end;

  for i := 0 to Pred(aOwner.ComponentCount) do
  begin
    lComponent := aOwner.Components[i];
    lChildResult := FindComponentByName(lComponent, aName, lChildMatchCount);
    Inc(aMatchCount, lChildMatchCount);
    if (Result = nil) and (lChildResult <> nil) then
    begin
      Result := lChildResult;
    end;
  end;
end;

function TAccessibilityAgentBridgeState.FindDataModuleByName(const aName: string;
  out aMatchCount: Integer): TDataModule;
var
  i: Integer;
begin
  Result := nil;
  aMatchCount := 0;
  for i := 0 to Pred(Screen.DataModuleCount) do
  begin
    if SameText(Screen.DataModules[i].Name, aName) then
    begin
      Inc(aMatchCount);
      if Result = nil then
      begin
        Result := Screen.DataModules[i];
      end;
    end;
  end;
end;

function TAccessibilityAgentBridgeState.FindFormByName(const aName: string; out aMatchCount: Integer): TCustomForm;
var
  i: Integer;
begin
  Result := nil;
  aMatchCount := 0;
  for i := 0 to Pred(Screen.CustomFormCount) do
  begin
    if SameText(Screen.CustomForms[i].Name, aName) then
    begin
      Inc(aMatchCount);
      if Result = nil then
      begin
        Result := Screen.CustomForms[i];
      end;
    end;
  end;
end;

function TAccessibilityAgentBridgeState.FormSummaryJson(aForm: TCustomForm): TJSONObject;
var
  lGuide: string;
begin
  Result := TJSONObject.Create;
  Result.AddPair('name', aForm.Name);
  Result.AddPair('className', aForm.ClassName);
  AddBridgeControlText(Result, 'caption', TAccessibilityText.Clean(aForm.Caption), aForm,
    TAccessibilityEditProtection.IsMasked(aForm));
  AddBool(Result, 'visible', aForm.Visible);
  AddBool(Result, 'enabled', aForm.Enabled);
  AddBool(Result, 'active', Screen.ActiveCustomForm = aForm);
  AddUInt(Result, 'handle', UInt64(NativeUInt(TAccessibilityScanner.AllocatedControlHandle(aForm))));
  Result.AddPair('screenRect', RectJson(ControlScreenRect(aForm)));
  if TryReadFormAgentGuide(aForm, lGuide) then
  begin
    Result.AddPair('guide', lGuide);
  end;
end;

procedure TAccessibilityAgentBridgeState.FocusWinControl(aControl: TWinControl);
var
  lForm: TCustomForm;
begin
  lForm := GetParentForm(aControl, False);
  if lForm <> nil then
  begin
    lForm.ActiveControl := aControl;
  end;

  if aControl.CanFocus then
  begin
    aControl.SetFocus;
  end;
end;

function TAccessibilityAgentBridgeState.HitControlAt(const aPoint: TPoint): TControl;
var
  lForm: TCustomForm;
  lWindow: TWinControl;
begin
  Result := nil;
  if fForm <> nil then
  begin
    Result := ControlAtScreenPoint(fForm, aPoint);
    if Result <> nil then
    begin
      Exit;
    end;
  end;

  lWindow := FindVCLWindow(aPoint);
  if lWindow = nil then
  begin
    Exit;
  end;

  lForm := GetParentForm(lWindow, False);
  if lForm <> nil then
  begin
    Result := ControlAtScreenPoint(lForm, aPoint);
  end else begin
    Result := lWindow;
  end;
end;

function TAccessibilityAgentBridgeState.IsIdle: Boolean;
var
  lOperation: TAgentBridgeOperation;
begin
  // Idle means no snapshot entry and no queued or running operation. Completed operations stay in the bounded history.
  Result := (fObservedControls.Count = 0) and (fControlsByRef.Count = 0) and (fRefsByControl.Count = 0) and
    (fScreenRectsByControl.Count = 0);
  if not Result then
  begin
    Exit;
  end;
  for lOperation in fOperations.Values do
  begin
    if lOperation.Status in [abosQueued, abosRunning] then
    begin
      Exit(False);
    end;
  end;
end;

function TAccessibilityAgentBridgeState.MakeOperationRoom: Boolean;
var
  lOldestOperationId: string;
  lOldestSequence: UInt64;
  lOperation: TAgentBridgeOperation;
begin
  if fOperations.Count < cAgentBridgeMaxOperations then
  begin
    Exit(True);
  end;

  lOldestOperationId := '';
  lOldestSequence := High(UInt64);
  for lOperation in fOperations.Values do
  begin
    if (lOperation.Status in [abosSucceeded, abosFailed]) and
      ((lOldestOperationId = '') or (lOperation.Sequence < lOldestSequence)) then
    begin
      lOldestOperationId := lOperation.Id;
      lOldestSequence := lOperation.Sequence;
    end;
  end;

  Result := lOldestOperationId <> '';
  if Result then
  begin
    fOperations.Remove(lOldestOperationId);
  end;
end;

procedure TAccessibilityAgentBridgeState.Notification(aComponent: TComponent; aOperation: TOperation);
var
  lControl: TControl;
  lRef: string;
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation <> opRemove) or not (aComponent is TControl) then
  begin
    Exit;
  end;

  lControl := aComponent as TControl;
  if fRefsByControl.TryGetValue(lControl, lRef) then
  begin
    fRefsByControl.Remove(lControl);
    fControlsByRef.Remove(lRef);
    fScreenRectsByControl.Remove(lControl);
  end;
  fObservedControls.Remove(aComponent);

  if aComponent = fForm then
  begin
    fForm := nil;
  end;
end;

procedure TAccessibilityAgentBridgeState.OperationValueNotify(aSender: TObject;
  const aOperation: TAgentBridgeOperation; aAction: TCollectionNotification);
begin
  if aAction = cnRemoved then
  begin
    aOperation.Release;
  end;
end;

function ControlEligibilityError(aControl: TControl; aRequireActionable: Boolean;
  out aMessage: string): string;
var
  lControl: TControl;
begin
  aMessage := '';
  if csDestroying in aControl.ComponentState then
  begin
    aMessage := 'Requested control is being destroyed.';
    Exit('control_destroying');
  end;
  if not aRequireActionable then
  begin
    Exit('');
  end;
  if not (aControl is TCustomForm) and (GetParentForm(aControl, False) = nil) then
  begin
    aMessage := 'Requested control is not attached to a current form.';
    Exit('control_not_actionable');
  end;

  lControl := aControl;
  while lControl <> nil do
  begin
    if csDestroying in lControl.ComponentState then
    begin
      aMessage := 'Requested control or one of its parents is being destroyed.';
      Exit('control_destroying');
    end;
    if not lControl.Visible then
    begin
      aMessage := 'Requested control or one of its parents is hidden.';
      Exit('control_hidden');
    end;
    if not lControl.Enabled then
    begin
      aMessage := 'Requested control or one of its parents is disabled.';
      Exit('control_disabled');
    end;
    lControl := lControl.Parent;
  end;
  Result := '';
end;

procedure TAccessibilityAgentBridgeState.RunQueuedOperation;
var
  lOperation: TAgentBridgeOperation;
  lQueuedOperation: TAgentBridgeOperation;
  lQueuedOperationId: string;
  lQueuedSequence: UInt64;
  lTarget: TComponent;
begin
  lQueuedOperationId := '';
  lQueuedSequence := High(UInt64);
  for lOperation in fOperations.Values do
  begin
    if (lOperation.Status = abosQueued) and
      ((lQueuedOperationId = '') or (lOperation.Sequence < lQueuedSequence)) then
    begin
      lQueuedOperationId := lOperation.Id;
      lQueuedSequence := lOperation.Sequence;
    end;
  end;

  if (lQueuedOperationId = '') or not fOperations.TryGetValue(lQueuedOperationId, lQueuedOperation) then
  begin
    Exit;
  end;

  lTarget := lQueuedOperation.Target;
  if lTarget = nil then
  begin
    lQueuedOperation.MarkFailed('target_destroyed', 'The queued invoke target is no longer available.');
    Exit;
  end;

  // The registry can drop its reference while application code is on the stack.
  lQueuedOperation.Retain;
  try
    lQueuedOperation.MarkRunning;
    try
      if lTarget is TControl then
      begin
        var lErrorMessage: string;
        var lErrorCode := ControlEligibilityError(TControl(lTarget), True, lErrorMessage); //PALOFF STWA6 guarded by is TControl
        if lErrorCode <> '' then
        begin
          lQueuedOperation.MarkFailed(lErrorCode, lErrorMessage);
          Exit;
        end;
        TAgentBridgeControlAccess(lTarget).Click;
      end else if lTarget is TCustomAction then
      begin
        if (csDestroying in lTarget.ComponentState) or (not TCustomAction(lTarget).Visible) or
          (not TCustomAction(lTarget).Enabled) then
        begin
          lQueuedOperation.MarkFailed('action_not_actionable',
            'The queued action is hidden, disabled, or being destroyed.');
          Exit;
        end;
        if not TCustomAction(lTarget).Execute then
        begin
          lQueuedOperation.MarkFailed('invoke_failed', 'The VCL action declined execution.');
          Exit;
        end;
      end else if lTarget is TMenuItem then
      begin
        if (csDestroying in lTarget.ComponentState) or (not TMenuItem(lTarget).Visible) or
          (not TMenuItem(lTarget).Enabled) then
        begin
          lQueuedOperation.MarkFailed('action_not_actionable',
            'The queued menu command is hidden, disabled, or being destroyed.');
          Exit;
        end;
        TMenuItem(lTarget).Click;
      end else begin
        lQueuedOperation.MarkFailed('unsupported_target', 'The queued invoke target type is not supported.');
        Exit;
      end;
      lQueuedOperation.MarkSucceeded;
    except
      on lError: Exception do
      begin
        // Target destruction during Click already transitioned the operation via Notification; do not touch freed lTarget.
        if lQueuedOperation.Status <> abosRunning then
        begin
          Exit;
        end;
        if (lQueuedOperation.Target <> nil) and (lQueuedOperation.Target is TControl) then
        begin
          var lControl := TControl(lQueuedOperation.Target); //PALOFF STWA6 guarded by is TControl
          lQueuedOperation.MarkFailed('invoke_failed', lError.ClassName + ': ' +
            RedactBridgeControlText(lControl, lError.Message, TAccessibilityEditProtection.IsMasked(lControl)));
        end else begin
          lQueuedOperation.MarkFailed('invoke_failed', lError.ClassName + ': ' + lError.Message);
        end;
      end;
    end;
  finally
    lQueuedOperation.Release;
  end;
end;

function TAccessibilityAgentBridgeState.RefForControl(aControl: TControl; out aRef: string): Boolean;
begin
  aRef := '';
  Result := (aControl <> nil) and fRefsByControl.TryGetValue(aControl, aRef);
end;

function TAccessibilityAgentBridgeState.RegisterControl(aControl: TControl): string;
begin
  if fRefsByControl.TryGetValue(aControl, Result) then
  begin
    Exit;
  end;

  Result := fSnapshotRefPrefix + IntToStr(fNextRefIndex);
  Inc(fNextRefIndex);
  fControlsByRef.Add(Result, aControl);
  fRefsByControl.Add(aControl, Result);
  aControl.FreeNotification(Self);
  fObservedControls.Add(aControl);
end;

function TAccessibilityAgentBridgeState.ResolveControl(aRequest: TJSONObject; out aControl: TControl): Boolean;
var
  lRef: string;
begin
  aControl := nil;
  lRef := RequestString(aRequest, 'ref');
  Result := (lRef <> '') and fControlsByRef.TryGetValue(lRef, aControl) and (aControl <> nil) and
    not (csDestroying in aControl.ComponentState);
end;

function TAccessibilityAgentBridgeState.ResolveRequestControl(aRequest: TJSONObject; aRequireActionable: Boolean;
  out aControl: TControl; out aFailure: TJSONObject; aAllowFormTarget: Boolean): Boolean;
var
  lControlName: string;
  lControlNameValue: TJSONValue;
  lErrorCode: string;
  lErrorMessage: string;
  lForm: TCustomForm;
  lFormHandlePresent: Boolean;
  lFormName: string;
  lFormNamePresent: Boolean;
  lFormNameValue: TJSONValue;
  lMatchCount: Integer;
  lRef: string;
  lRefPresent: Boolean;
  lRefValue: TJSONValue;
  lTarget: TJSONObject;
  lTargetValue: TJSONValue;
begin
  Result := False;
  aControl := nil;
  aFailure := nil;
  lRef := '';
  lRefValue := aRequest.GetValue('ref');
  lRefPresent := lRefValue <> nil;
  lTargetValue := aRequest.GetValue('target');
  if lRefPresent = (lTargetValue <> nil) then
  begin
    aFailure := Failure('invalid_request', 'Control command requires exactly one current ref or target object.');
    Exit;
  end;

  if lRefPresent then
  begin
    if lRefValue.ClassType <> TJSONString then
    begin
      aFailure := Failure('invalid_request', 'Control ref must be a string.');
      Exit;
    end;
    lRef := lRefValue.Value;
    if lRef = '' then
    begin
      aFailure := Failure('invalid_request', 'Control ref must not be empty.');
      Exit;
    end;
    if not ResolveControl(aRequest, aControl) then
    begin
      aFailure := Failure('stale_ref', 'Control ref is unknown or no longer alive.');
      Exit;
    end;
  end else begin
    if not (lTargetValue is TJSONObject) then
    begin
      aFailure := Failure('invalid_request', 'Control target must be an object.');
      Exit;
    end;
    lTarget := TJSONObject(lTargetValue); //PALOFF STWA6 guarded by JSON type assertion
    lControlNameValue := lTarget.GetValue('controlName');
    lFormNamePresent := lTarget.GetValue('formName') <> nil;
    lFormHandlePresent := lTarget.GetValue('formHandle') <> nil;
    if lFormNamePresent = lFormHandlePresent then
    begin
      aFailure := Failure('invalid_request',
        'Control target requires exactly one of formName or formHandle.');
      Exit;
    end;
    if aAllowFormTarget then
    begin
      if (lControlNameValue <> nil) and (lControlNameValue.ClassType <> TJSONString) then
      begin
        aFailure := Failure('invalid_request', 'Control target controlName must be a string.');
        Exit;
      end;
      if lControlNameValue = nil then
      begin
        lControlName := '';
      end else begin
        lControlName := lControlNameValue.Value;
      end;
    end else begin
      if (lControlNameValue = nil) or (lControlNameValue.ClassType <> TJSONString) then
      begin
        aFailure := Failure('invalid_request',
          'Control target requires controlName and exactly one of formName or formHandle.');
        Exit;
      end;
      lControlName := lControlNameValue.Value;
      if lControlName = '' then
      begin
        aFailure := Failure('invalid_request', 'Control target controlName must not be empty.');
        Exit;
      end;
    end;

    if lFormNamePresent then
    begin
      lFormNameValue := lTarget.GetValue('formName');
      if lFormNameValue.ClassType <> TJSONString then
      begin
        aFailure := Failure('invalid_request', 'Control target formName must be a string.');
        Exit;
      end;
      lFormName := lFormNameValue.Value;
      if lFormName = '' then
      begin
        aFailure := Failure('invalid_request', 'Control target formName must not be empty.');
        Exit;
      end;
      lForm := FindFormByName(lFormName, lMatchCount);
      if lMatchCount > 1 then
      begin
        aFailure := Failure('ambiguous_form', 'More than one current form has the requested name: ' + lFormName);
        Exit;
      end;
    end else begin
      if not TryResolveMutationFormHandle(lTarget, lForm) then
      begin
        aFailure := Failure('invalid_request', 'Control target formHandle must be a nonzero integer.');
        Exit;
      end;
    end;

    if lForm = nil then
    begin
      aFailure := Failure('form_not_found', 'Requested form is not a current VCL form.');
      Exit;
    end;
    if csDestroying in lForm.ComponentState then
    begin
      aFailure := Failure('form_destroying', 'Requested form is being destroyed.');
      Exit;
    end;

    if aAllowFormTarget and (lControlName = '') then
    begin
      aControl := lForm;
    end else begin
      aControl := FindControlByName(lForm, lControlName, lMatchCount);
      if lMatchCount > 1 then
      begin
        aControl := nil;
        aFailure := Failure('ambiguous_control',
          'More than one control on the requested form has the name: ' + lControlName);
        Exit;
      end;
      if aControl = nil then
      begin
        aFailure := Failure('control_not_found', 'Requested control was not found: ' + lControlName);
        Exit;
      end;
      if (aControl <> lForm) and (GetParentForm(aControl, False) <> lForm) then
      begin
        aControl := nil;
        aFailure := Failure('control_not_in_form',
          'Requested control is owned by the selected form but belongs to a different visual form.');
        Exit;
      end;
    end;
  end;

  lErrorCode := ControlEligibilityError(aControl, aRequireActionable, lErrorMessage);
  if lErrorCode <> '' then
  begin
    aControl := nil;
    aFailure := Failure(lErrorCode, lErrorMessage);
    Exit;
  end;

  Result := True;
end;

function TAccessibilityAgentBridgeState.ResolveForm(aRequest: TJSONObject): TCustomForm;
var
  i: Integer;
  lHandle: UInt64;
  lTarget: string;
  lWindow: HWND;
  lWinControl: TWinControl;
begin
  Result := nil;
  lTarget := RequestString(aRequest, 'target');

  if lTarget = 'handle' then
  begin
    if not RequestUInt64(aRequest, 'handle', lHandle) then
    begin
      Exit(nil);
    end;
    // Preserve the native-width handle conversion on both platforms.
    lWindow := lHandle and High(NativeUInt);
    lWinControl := FindControl(lWindow);
    if lWinControl <> nil then
    begin
      Result := GetParentForm(lWinControl, False);
      if Result = nil then
      begin
        if lWinControl is TCustomForm then
        begin
          Result := TCustomForm(lWinControl);
        end;
      end;
    end;
    Exit;
  end;

  if lTarget = 'name' then
  begin
    lTarget := RequestString(aRequest, 'name');
    for i := 0 to Pred(Screen.CustomFormCount) do
    begin
      if SameText(Screen.CustomForms[i].Name, lTarget) then
      begin
        Exit(Screen.CustomForms[i]);
      end;
    end;
    Exit;
  end;

  Result := Screen.ActiveCustomForm;
  if (Result = nil) and (Application.MainForm <> nil) then
  begin
    Result := Application.MainForm;
  end;
end;

function TAccessibilityAgentBridgeState.SuccessCommand(const aCommand: string): TJSONObject;
var
  lResponse: TJSONObject;
begin
  lResponse := TJSONObject.Create;
  AddBool(lResponse, 'ok', True);
  lResponse.AddPair('cmd', aCommand);
  AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
  Result := lResponse;
end;

function TAccessibilityAgentBridgeState.SuccessMutation(const aCommand: string; const aSemantics: string;
  aMayBlockSynchronously: Boolean): TJSONObject;
var
  lResponse: TJSONObject;
begin
  lResponse := TJSONObject.Create;
  AddBool(lResponse, 'ok', True);
  lResponse.AddPair('cmd', aCommand);
  AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
  AddBool(lResponse, 'snapshotInvalidated', True);
  lResponse.AddPair('driveMode', 'background-command');
  lResponse.AddPair('mutationSemantics', aSemantics);
  AddBool(lResponse, 'humanEquivalent', False);
  AddBool(lResponse, 'userInputEventsGenerated', False);
  AddBool(lResponse, 'mayBlockSynchronously', aMayBlockSynchronously);
  Result := lResponse;
end;

function TAccessibilityAgentBridgeState.WindowInfoJson(aForm: TCustomForm): TJSONObject;
var
  lClientRect: TRect;
  lClientScreenRect: TRect;
begin
  Result := FormSummaryJson(aForm);
  AddInt(Result, 'pixelsPerInch', aForm.PixelsPerInch);
  Result.AddPair('windowState', GetEnumName(TypeInfo(TWindowState), Ord(aForm.WindowState)));

  lClientRect := Default(TRect);
  lClientScreenRect := Default(TRect);
  if aForm.HandleAllocated then
  begin
    lClientRect := Rect(0, 0, aForm.ClientWidth, aForm.ClientHeight);
    lClientScreenRect := aForm.ClientToScreen(lClientRect);
  end;
  Result.AddPair('clientRect', RectJson(lClientRect));
  Result.AddPair('clientScreenRect', RectJson(lClientScreenRect));
end;

function ElapsedMillisecondsFromTicks(aElapsedTicks: Int64): Int64;
begin
  Result := ((aElapsedTicks div TStopwatch.Frequency) * 1000) +
    (((aElapsedTicks mod TStopwatch.Frequency) * 1000) div TStopwatch.Frequency);
end;

procedure AppendBridgeTimingToBuilder(aBuilder: TStringBuilder; aHasLeadingFields: Boolean;
  aRequestElapsedTicks: Int64; const aTicks: TAgentBridgeTimingTicks;
  const aThreadIds: TAgentBridgeTimingThreadIds);
begin
  if aHasLeadingFields then
  begin
    aBuilder.Append(',');
  end;
  aBuilder.Append('"elapsedMs":');
  aBuilder.Append(ElapsedMillisecondsFromTicks(aRequestElapsedTicks));
  aBuilder.Append(',"elapsedTicks":');
  aBuilder.Append(aRequestElapsedTicks);
  aBuilder.Append(',"captureBuildElapsedMs":');
  aBuilder.Append(ElapsedMillisecondsFromTicks(aTicks[btpCapture]));
  aBuilder.Append(',"captureBuildElapsedTicks":');
  aBuilder.Append(aTicks[btpCapture]);
  aBuilder.Append(',"synchronizedElapsedMs":');
  aBuilder.Append(ElapsedMillisecondsFromTicks(aTicks[btpSynchronized]));
  aBuilder.Append(',"synchronizedElapsedTicks":');
  aBuilder.Append(aTicks[btpSynchronized]);
  aBuilder.Append(',"serializationElapsedMs":');
  aBuilder.Append(ElapsedMillisecondsFromTicks(aTicks[btpSerialization]));
  aBuilder.Append(',"serializationElapsedTicks":');
  aBuilder.Append(aTicks[btpSerialization]);
  aBuilder.Append(',"parseElapsedMs":');
  aBuilder.Append(ElapsedMillisecondsFromTicks(aTicks[btpParse]));
  aBuilder.Append(',"parseElapsedTicks":');
  aBuilder.Append(aTicks[btpParse]);
  aBuilder.Append(',"stopwatchFrequency":');
  aBuilder.Append(TStopwatch.Frequency);
  aBuilder.Append(',"parseThreadId":');
  aBuilder.Append(aThreadIds[btpParse]);
  aBuilder.Append(',"captureThreadId":');
  aBuilder.Append(aThreadIds[btpCapture]);
  aBuilder.Append(',"serializationThreadId":');
  aBuilder.Append(aThreadIds[btpSerialization]);
  aBuilder.Append('}');
end;

function AppendBridgeTiming(const aJson: string; aRequestElapsedTicks: Int64;
  const aTicks: TAgentBridgeTimingTicks; const aThreadIds: TAgentBridgeTimingThreadIds): string;
var
  lBuilder: TStringBuilder;
begin
  if (Length(aJson) < 2) or (aJson[Length(aJson)] <> '}') then
  begin
    Exit(FailureResponse('serialization_error', 'Agent bridge response was not a JSON object.'));
  end;

  lBuilder := TStringBuilder.Create(Length(aJson) + 384);
  try
    lBuilder.Append(aJson, 0, Pred(Length(aJson)));
    AppendBridgeTimingToBuilder(lBuilder, aJson <> '{}', aRequestElapsedTicks, aTicks, aThreadIds);
    Result := lBuilder.ToString;
  finally
    lBuilder.Free;
  end;
end;

function CaptureBridgeResponse(aRequest: TJSONObject; out aPrepared: TAgentBridgePreparedResponse;
  out aElapsedTicks: Int64; out aThreadId: Cardinal): TJSONObject;
var
  lStartedTicks: Int64;
begin
  aPrepared := nil;
  aThreadId := GetCurrentThreadId;
  lStartedTicks := TStopwatch.GetTimeStamp;
  try
    if aThreadId <> MainThreadID then
    begin
      Result := FailureJson('wrong_thread', 'Agent bridge commands must run on the VCL main thread.');
    end else begin
      try
        Result := BridgeState.Execute(aRequest, aPrepared);
      except
        on lException: Exception do
        begin
          FreeAndNil(aPrepared);
          Result := FailureJson('exception', 'Agent bridge command failed (' + lException.ClassName + ').');
        end;
      end;
    end;
  finally
    aElapsedTicks := TStopwatch.GetTimeStamp - lStartedTicks;
  end;

  if (Result = nil) and (aPrepared = nil) then
  begin
    Result := FailureJson('exception', 'Agent bridge command produced no response.');
  end;
end;

function SerializePreparedBridgeResponse(aPrepared: TAgentBridgePreparedResponse; aRequestStartedTicks: Int64;
  var aTicks: TAgentBridgeTimingTicks; var aThreadIds: TAgentBridgeTimingThreadIds): string;
var
  lBuilder: TStringBuilder;
  lStartedTicks: Int64;
begin
  aThreadIds[btpSerialization] := GetCurrentThreadId;
  lStartedTicks := TStopwatch.GetTimeStamp;
  lBuilder := TStringBuilder.Create(aPrepared.EstimatedCapacity + 384);
  try
    try
      lBuilder.Append('{');
      aPrepared.WriteBody(lBuilder);
      aTicks[btpSerialization] := TStopwatch.GetTimeStamp - lStartedTicks;
      AppendBridgeTimingToBuilder(lBuilder, True, TStopwatch.GetTimeStamp - aRequestStartedTicks, aTicks, aThreadIds);
      Result := lBuilder.ToString;
    except
      on lException: Exception do
      begin
        aTicks[btpSerialization] := TStopwatch.GetTimeStamp - lStartedTicks;
        Result := FailureResponse('serialization_error',
          'Agent bridge serialization failed (' + lException.ClassName + ').');
      end;
    end;
  finally
    lBuilder.Free;
  end;
end;

function SerializeBridgeResponse(aResponse: TJSONObject; out aElapsedTicks: Int64;
  out aThreadId: Cardinal): string;
var
  lStartedTicks: Int64;
begin
  aThreadId := GetCurrentThreadId;
  lStartedTicks := TStopwatch.GetTimeStamp;
  try
    try
      Result := aResponse.ToJSON;
    except
      on lException: Exception do
      begin
        Exit(FailureResponse('serialization_error', 'Agent bridge serialization failed (' + lException.ClassName + ').'));
      end;
    end;
  finally
    aElapsedTicks := TStopwatch.GetTimeStamp - lStartedTicks;
  end;
end;

function ParseBridgeRequest(const aRequestJson: string; out aRequest: TJSONObject;
  out aElapsedTicks: Int64; out aThreadId: Cardinal): TJSONObject;
var
  lStartedTicks: Int64;
  lValue: TJSONValue;
begin
  aRequest := nil;
  aThreadId := GetCurrentThreadId;
  lStartedTicks := TStopwatch.GetTimeStamp;
  lValue := nil;
  Result := nil;
  try
    try
      lValue := TJSONObject.ParseJSONValue(aRequestJson, True, True);
    except
      on lException: Exception do
      begin
        Result := FailureJson('invalid_json', lException.Message);
      end;
    end;

    if (Result = nil) and (lValue is TJSONObject) then
    begin
      aRequest := TJSONObject(lValue);
      lValue := nil;
    end else if Result = nil then
    begin
      Result := FailureJson('invalid_request', 'Agent bridge request must be a JSON object.');
    end;
  finally
    lValue.Free;
    aElapsedTicks := TStopwatch.GetTimeStamp - lStartedTicks;
  end;
end;

{$IFDEF DEBUG}
var
  gCaptureCompletionEventClass: TAgentBridgeCompletionEventClass;

class procedure TAccessibilityAgentBridgeInternals.SetCaptureCompletionEventClass(
  aEventClass: TAgentBridgeCompletionEventClass);
begin
  gCaptureCompletionEventClass := aEventClass;
end;
{$ENDIF}

type
  TAgentBridgeAdmissionResult = (abarAdmitted, abarBusy, abarDropped);

  IAgentBridgeCaptureAdmission = interface
    ['{C99D17B7-44EB-40EF-A7C8-B30AA6FA3EC0}']
    function Acquire(aStopHandle, aPipe: THandle; aWaitMs: DWORD): TAgentBridgeAdmissionResult;
    procedure Release;
  end;

  TAgentBridgeCaptureAdmission = class(TInterfacedObject, IAgentBridgeCaptureAdmission)
  private
    fOccupied: Boolean;
    fWaiters: TList<Pointer>;
  public
    constructor Create;
    destructor Destroy; override;
    function Acquire(aStopHandle, aPipe: THandle; aWaitMs: DWORD): TAgentBridgeAdmissionResult;
    procedure Release;
  end;

  TAgentBridgeCaptureState = (abcsPending, abcsRunning, abcsCancelled);

  IAgentBridgeCapture = interface
    ['{9BC9A23E-B7DC-4FEA-81A2-54AF2054E039}']
    function Admit(aStopHandle: THandle; aWaitMs: DWORD): TAgentBridgeAdmissionResult;
    function CancelPending: Boolean;
    procedure Run;
    function WaitForCompletion(aStopHandle: THandle): string;
    function TakeResponse(out aPrepared: TAgentBridgePreparedResponse; out aCaptureTicks, aSynchronizedTicks: Int64;
      out aThreadId: Cardinal): TJSONObject;
  end;

  TAgentBridgeCapture = class(TInterfacedObject, IAgentBridgeCapture)
  private
    fAdmission: IAgentBridgeCaptureAdmission;
    fCaptureException: TObject;
    fCaptureTicks: Int64;
    fCompleted: TEvent;
    fPipe: THandle;
    fPrepared: TAgentBridgePreparedResponse;
    fRequest: TJSONObject;
    fResponse: TJSONObject;
    fState: Integer;
    fSynchronizedTicks: Int64;
    fThreadId: Cardinal;
    function CaptureCompleted(aStopHandle: THandle): Boolean;
    function TryStart: Boolean;
    procedure ReleaseAdmission;
  public
    constructor Create(var aRequest: TJSONObject; aPipe: THandle);
    destructor Destroy; override;
    function Admit(aStopHandle: THandle; aWaitMs: DWORD): TAgentBridgeAdmissionResult;
    function CancelPending: Boolean;
    procedure Run;
    function WaitForCompletion(aStopHandle: THandle): string;
    function TakeResponse(out aPrepared: TAgentBridgePreparedResponse; out aCaptureTicks, aSynchronizedTicks: Int64;
      out aThreadId: Cardinal): TJSONObject;
  end;

var
  gCaptureAdmission: IAgentBridgeCaptureAdmission;
  gCaptureAdmissionLock: TObject;
{$IFDEF DEBUG}
  gCaptureAdmissionWaitHook: TAgentBridgeAdmissionWaitHook;
  gCaptureAdmissionElapsed: TAgentBridgeAdmissionElapsed;

class procedure TAccessibilityAgentBridgeInternals.SetCaptureAdmissionWaitHook(const aHook: TAgentBridgeAdmissionWaitHook);
begin
  gCaptureAdmissionWaitHook := aHook;
end;

class procedure TAccessibilityAgentBridgeInternals.SetCaptureAdmissionElapsed(
  const aElapsed: TAgentBridgeAdmissionElapsed);
begin
  gCaptureAdmissionElapsed := aElapsed;
end;
{$ENDIF}

class procedure TAccessibilityAgentBridgeInternals.ResetProcessState;
begin
  // Test hook: drop the lazily created bridge state (snapshot refs, rectangles, operation history), the capture
  // admission and the empty command and grid reader registries, so the next request starts from the state of a freshly
  // started process. Callers that still hold the admission keep their own reference. Production code never calls this.
  // The bridge state stays when it still tracks a control or holds a queued or running operation, so the leak monitor
  // reports entries that outlive their test (for example a destroyed control left in the snapshot maps).
  ClearBridgeClassMetaTable;
  if (gBridgeState <> nil) and gBridgeState.IsIdle then
  begin
    FreeAndNil(gBridgeState);
  end;
  System.TMonitor.Enter(gCaptureAdmissionLock);
  try
    gCaptureAdmission := nil;
  finally
    System.TMonitor.Exit(gCaptureAdmissionLock);
  end;
  System.TMonitor.Enter(gCommandsLock);
  try
    if (gRegisteredCommands <> nil) and (gRegisteredCommands.Count = 0) then
    begin
      FreeAndNil(gRegisteredCommands);
    end;
    if (gGridReaders <> nil) and (gGridReaders.Count = 0) then
    begin
      FreeAndNil(gGridReaders);
      gGridReaderCount := 0;
    end;
  finally
    System.TMonitor.Exit(gCommandsLock);
  end;
end;

type
  // Windows IO_STATUS_BLOCK and FILE_PIPE_LOCAL_INFORMATION layouts.
  TPipeIoStatusBlock = record
    fStatusOrPointer: NativeUInt;
    fInformation: NativeUInt;
  end;

  TPipeLocalInformation = record
    fNamedPipeType: ULONG;
    fNamedPipeConfiguration: ULONG;
    fMaximumInstances: ULONG;
    fCurrentInstances: ULONG;
    fInboundQuota: ULONG;
    fReadDataAvailable: ULONG;
    fOutboundQuota: ULONG;
    fWriteQuotaAvailable: ULONG;
    fNamedPipeState: ULONG;
    fNamedPipeEnd: ULONG;
  end;

function NtQueryInformationFile(aFile: THandle; out aIoStatus: TPipeIoStatusBlock;
  out aInformation: TPipeLocalInformation; aLength, aInformationClass: ULONG): LongInt; stdcall;
  external 'ntdll.dll';

function PipeClientConnected(aPipe: THandle): Boolean;
const
  cFilePipeLocalInformation = 24;
  cFilePipeConnectedState = 3;
var
  lInformation: TPipeLocalInformation;
  lIoStatus: TPipeIoStatusBlock;
begin
  if aPipe = 0 then
  begin
    Exit(True);
  end;
  // PeekNamedPipe can succeed in the closing state when unread bytes remain.
  Result := (NtQueryInformationFile(aPipe, lIoStatus, lInformation, SizeOf(lInformation),
    cFilePipeLocalInformation) = 0) and (lInformation.fNamedPipeState = cFilePipeConnectedState);
end;

function AdmissionElapsedMilliseconds(const aStopwatch: TStopwatch): Int64;
begin
{$IFDEF DEBUG}
  if Assigned(gCaptureAdmissionElapsed) then
  begin
    Exit(gCaptureAdmissionElapsed());
  end;
{$ENDIF}
  Result := aStopwatch.ElapsedMilliseconds;
end;

constructor TAgentBridgeCaptureAdmission.Create;
begin
  inherited Create;
  fWaiters := TList<Pointer>.Create;
end;

destructor TAgentBridgeCaptureAdmission.Destroy;
begin
  fWaiters.Free;
  inherited Destroy;
end;

function TAgentBridgeCaptureAdmission.Acquire(aStopHandle, aPipe: THandle;
  aWaitMs: DWORD): TAgentBridgeAdmissionResult;
var
  lElapsedMs: Int64;
  lStopWait: DWORD;
  lStopwatch: TStopwatch;
  lTimeout: DWORD;
  lWaiter: Byte; // Its address identifies this waiter until it leaves the queue.

  function ClientCanWait: Boolean;
  begin
    Result := False;
    if aStopHandle <> 0 then
    begin
      lStopWait := WaitForSingleObject(aStopHandle, 0);
      if lStopWait = WAIT_FAILED then
      begin
        RaiseLastOSError;
      end;
      if lStopWait <> WAIT_TIMEOUT then
      begin
        Exit;
      end;
    end;
    Result := PipeClientConnected(aPipe);
  end;

begin
  Result := abarDropped;
  if not ClientCanWait then
  begin
    Exit;
  end;
  lStopwatch := TStopwatch.StartNew;
  System.TMonitor.Enter(Self);
  try
    if not fOccupied and (fWaiters.Count = 0) then
    begin
      fOccupied := True;
      Exit(abarAdmitted);
    end;
    if aWaitMs = 0 then
    begin
      Exit(abarBusy);
    end;
    fWaiters.Add(@lWaiter);
  finally
    System.TMonitor.Exit(Self);
  end;

  try
{$IFDEF DEBUG}
    if Assigned(gCaptureAdmissionWaitHook) then
    begin
      gCaptureAdmissionWaitHook();
    end;
{$ENDIF}
    while ClientCanWait do
    begin
      System.TMonitor.Enter(Self);
      try
        lElapsedMs := AdmissionElapsedMilliseconds(lStopwatch);
        if lElapsedMs >= aWaitMs then
        begin
          Exit(abarBusy);
        end;
        if not fOccupied and (fWaiters[0] = @lWaiter) then
        begin
          fOccupied := True;
          Exit(abarAdmitted);
        end;
        lTimeout := aWaitMs - DWORD(lElapsedMs);
        if lTimeout > cAgentBridgePipeLivenessCheckMs then
        begin
          lTimeout := cAgentBridgePipeLivenessCheckMs;
        end;
        System.TMonitor.Wait(Self, lTimeout);
      finally
        System.TMonitor.Exit(Self);
      end;
    end;
  finally
    System.TMonitor.Enter(Self);
    try
      fWaiters.Remove(@lWaiter);
      if not fOccupied then
      begin
        System.TMonitor.PulseAll(Self);
      end;
    finally
      System.TMonitor.Exit(Self);
    end;
  end;
end;

procedure TAgentBridgeCaptureAdmission.Release;
begin
  System.TMonitor.Enter(Self);
  try
    fOccupied := False;
    System.TMonitor.PulseAll(Self);
  finally
    System.TMonitor.Exit(Self);
  end;
end;

function CaptureAdmission: IAgentBridgeCaptureAdmission;
begin
  System.TMonitor.Enter(gCaptureAdmissionLock);
  try
    if gCaptureAdmission = nil then
    begin
      gCaptureAdmission := TAgentBridgeCaptureAdmission.Create;
    end;
    Result := gCaptureAdmission;
  finally
    System.TMonitor.Exit(gCaptureAdmissionLock);
  end;
end;

constructor TAgentBridgeCapture.Create(var aRequest: TJSONObject; aPipe: THandle);
{$IFDEF DEBUG}
var
  lEventClass: TAgentBridgeCompletionEventClass;
{$ENDIF}
begin
  inherited Create;
{$IFDEF DEBUG}
  lEventClass := gCaptureCompletionEventClass;
  if lEventClass = nil then
  begin
    lEventClass := TEvent;
  end;
  fCompleted := lEventClass.Create(nil, True, False, '');
{$ELSE}
  fCompleted := TEvent.Create(nil, True, False, '');
{$ENDIF}
  fState := Ord(abcsPending);
  fPipe := aPipe;
  fRequest := aRequest;
  aRequest := nil;
end;

destructor TAgentBridgeCapture.Destroy;
begin
  // Covers a failure to queue Run. A queued Run holds its own reference and releases in its finally block.
  ReleaseAdmission;
  fCaptureException.Free;
  fPrepared.Free;
  fResponse.Free;
  fRequest.Free;
  fCompleted.Free;
  inherited Destroy;
end;

function TAgentBridgeCapture.Admit(aStopHandle: THandle; aWaitMs: DWORD): TAgentBridgeAdmissionResult;
var
  lAdmission: IAgentBridgeCaptureAdmission;
begin
  lAdmission := CaptureAdmission;
  Result := lAdmission.Acquire(aStopHandle, fPipe, aWaitMs);
  if Result = abarAdmitted then
  begin
    fAdmission := lAdmission;
  end;
end;

procedure TAgentBridgeCapture.ReleaseAdmission;
begin
  if fAdmission <> nil then
  begin
    fAdmission.Release;
    fAdmission := nil;
  end;
end;

function TAgentBridgeCapture.CancelPending: Boolean;
begin
  System.TMonitor.Enter(Self);
  try
    Result := fState <> Ord(abcsRunning);
    if Result then
    begin
      fState := Ord(abcsCancelled);
    end;
  finally
    System.TMonitor.Exit(Self);
  end;
end;

function TAgentBridgeCapture.TryStart: Boolean;
begin
  // Cancellation and the liveness check share this lock. Once the worker
  // cancels, it may close or reuse the pipe without racing a queued callback.
  System.TMonitor.Enter(Self);
  try
    Result := (fState = Ord(abcsPending)) and PipeClientConnected(fPipe);
    if Result then
    begin
      fState := Ord(abcsRunning);
    end else begin
      fState := Ord(abcsCancelled);
    end;
  finally
    System.TMonitor.Exit(Self);
  end;
end;

procedure TAgentBridgeCapture.Run;
var
  lStartedTicks: Int64;
begin
  try
    if not TryStart then
    begin
      Exit;
    end;
    try
      lStartedTicks := TStopwatch.GetTimeStamp;
      fResponse := CaptureBridgeResponse(fRequest, fPrepared, fCaptureTicks, fThreadId);
      fSynchronizedTicks := TStopwatch.GetTimeStamp - lStartedTicks; //PALOFF WARN52 same-width tick arithmetic
    except
      fCaptureException := AcquireExceptionObject;
    end;
  finally
    try
      // Return admission before publishing the response to a sequential client.
      ReleaseAdmission;
    finally
      fCompleted.SetEvent;
    end;
  end;
end;

function TAgentBridgeCapture.CaptureCompleted(aStopHandle: THandle): Boolean;
var
  lHandles: array[0..1] of THandle;
  lWait: DWORD;
begin
{$IFDEF DEBUG}
  // Keep the injected completion event's virtual wait available to the failure tests.
  if fCompleted.ClassType <> TEvent then
  begin
    Exit(fCompleted.WaitFor(INFINITE) = TWaitResult.wrSignaled);
  end;
{$ENDIF}
  if aStopHandle = 0 then
  begin
    Exit(fCompleted.WaitFor(INFINITE) = TWaitResult.wrSignaled);
  end;

  lHandles[0] := aStopHandle;
  lHandles[1] := fCompleted.Handle;
  if fPipe = 0 then
  begin
    Exit(WaitForMultipleObjects(Length(lHandles), @lHandles, False, INFINITE) = WAIT_OBJECT_0 + 1);
  end;
  repeat
    lWait := WaitForMultipleObjects(Length(lHandles), @lHandles, False, cAgentBridgePipeLivenessCheckMs);
    if lWait <> WAIT_TIMEOUT then
    begin
      Exit(lWait = WAIT_OBJECT_0 + 1);
    end;
  until not PipeClientConnected(fPipe);
  Result := False;
end;

function TAgentBridgeCapture.WaitForCompletion(aStopHandle: THandle): string;
begin
  if CaptureCompleted(aStopHandle) then
  begin
    Exit('');
  end;

  // Only a pending capture can be cancelled. A running capture keeps its inputs until Run returns.
  if CancelPending then
  begin
    Result := 'Agent bridge could not wait for VCL capture completion. The command was not run.';
  end else begin
    Result := 'Agent bridge could not wait for VCL capture completion. The command may have run.';
  end;
end;

function TAgentBridgeCapture.TakeResponse(out aPrepared: TAgentBridgePreparedResponse;
  out aCaptureTicks, aSynchronizedTicks: Int64; out aThreadId: Cardinal): TJSONObject;
var
  lException: TObject;
begin
  aPrepared := nil;
  if fCaptureException <> nil then
  begin
    lException := fCaptureException;
    fCaptureException := nil;
    raise lException;
  end;
  aCaptureTicks := fCaptureTicks;
  aSynchronizedTicks := fSynchronizedTicks;
  aThreadId := fThreadId;
  aPrepared := fPrepared;
  fPrepared := nil;
  Result := fResponse;
  fResponse := nil;
end;

function SynchronizeBridgeCapture(var aRequest: TJSONObject; aStopHandle, aPipe: THandle;
  out aPrepared: TAgentBridgePreparedResponse; out aCaptureTicks, aSynchronizedTicks: Int64;
  out aThreadId: Cardinal): TJSONObject;
var
  lCapture: IAgentBridgeCapture;
  lFailureMessage: string;
  lRun: TThreadProcedure;
  lValue: TJSONValue;
  lWaitMs: Int64;
begin
  aPrepared := nil;
  aCaptureTicks := 0;
  aSynchronizedTicks := 0;
  aThreadId := 0;
  lWaitMs := 0;
  lValue := aRequest.GetValue('admissionWaitMs');
  if lValue <> nil then
  begin
    if not (lValue is TJSONNumber) or not TryStrToInt64(lValue.Value, lWaitMs) or (lWaitMs < 0) then
    begin
      Exit(FailureJson('invalid_request', 'admissionWaitMs must be a non-negative integer.'));
    end;
    if lWaitMs > cAgentBridgeMaximumAdmissionWaitMs then
    begin
      lWaitMs := cAgentBridgeMaximumAdmissionWaitMs;
    end;
  end;

  // The queue and the pipe worker share ownership, including after a failed wait.
  lCapture := TAgentBridgeCapture.Create(aRequest, aPipe);
  case lCapture.Admit(aStopHandle, DWORD(lWaitMs)) of
    abarBusy:
      Exit(FailureJson('bridge_busy', 'Agent bridge is busy with another capture. The command was not run.'));
    abarDropped:
      Exit(nil);
  end;
  if not PipeClientConnected(aPipe) then
  begin
    Exit(nil);
  end;
  try
    lRun :=
      procedure
      begin
        lCapture.Run;
      end;
    TThread.ForceQueue(nil, lRun);

    // VCL's default wake posts to Application.Handle, which can be zero in a console host.
    // Post after enqueueing so an idle ShowModal loop wakes and finds the pending capture.
    if not PostThreadMessage(MainThreadID, WM_NULL, 0, 0) then
    begin
      OutputDebugString('MaxLogic agent bridge could not post the VCL thread wake message.');
    end;
    lFailureMessage := lCapture.WaitForCompletion(aStopHandle);
    if lFailureMessage <> '' then
    begin
      if not PipeClientConnected(aPipe) then
      begin
        Exit(nil);
      end;
      Exit(FailureJson('exception', lFailureMessage));
    end;
    Result := lCapture.TakeResponse(aPrepared, aCaptureTicks, aSynchronizedTicks, aThreadId);
  finally
    // Even an enqueue or wait exception must end use of the worker-owned handle.
    lCapture.CancelPending;
  end;
end;

function ExecuteBridgeRequest(const aRequestJson: string; aMarshalToMainThread: Boolean;
  aStopHandle, aPipe: THandle): string;
var
  lPhaseStartedTicks: Int64;
  lPrepared: TAgentBridgePreparedResponse;
  lRequest: TJSONObject;
  lRequestStartedTicks: Int64;
  lResponse: TJSONObject;
  lThreadIds: TAgentBridgeTimingThreadIds;
  lTicks: TAgentBridgeTimingTicks;
begin
  lThreadIds[btpSynchronized] := 0;
  lRequestStartedTicks := TStopwatch.GetTimeStamp;
  lPrepared := nil;
  lResponse := nil;
  try
    lResponse := ParseBridgeRequest(aRequestJson, lRequest, lTicks[btpParse], lThreadIds[btpParse]);

    if lResponse = nil then
    begin
      if aMarshalToMainThread and (GetCurrentThreadId <> MainThreadID) then
      begin
        lResponse := SynchronizeBridgeCapture(lRequest, aStopHandle, aPipe, lPrepared, lTicks[btpCapture],
          lTicks[btpSynchronized], lThreadIds[btpCapture]);
        if (lResponse = nil) and (lPrepared = nil) then
        begin
          Exit('');
        end;
      end else begin
        lPhaseStartedTicks := TStopwatch.GetTimeStamp;
        lResponse := CaptureBridgeResponse(lRequest, lPrepared, lTicks[btpCapture], lThreadIds[btpCapture]);
        lTicks[btpSynchronized] := TStopwatch.GetTimeStamp - lPhaseStartedTicks; //PALOFF WARN52 same-width tick arithmetic
      end;
    end else begin
      lThreadIds[btpCapture] := 0;
      lTicks[btpCapture] := 0;
      lTicks[btpSynchronized] := 0;
    end;

    if lPrepared <> nil then
    begin
      Result := SerializePreparedBridgeResponse(lPrepared, lRequestStartedTicks, lTicks, lThreadIds);
    end else begin
      Result := SerializeBridgeResponse(lResponse, lTicks[btpSerialization], lThreadIds[btpSerialization]);
      Result := AppendBridgeTiming(Result, TStopwatch.GetTimeStamp - lRequestStartedTicks, lTicks, lThreadIds);
    end;
  finally
    lPrepared.Free;
    lResponse.Free;
    lRequest.Free;
  end;
end;

class function TAccessibilityAgentBridge.Execute(const aRequestJson: string): string;
begin
  if GetCurrentThreadId <> MainThreadID then
  begin
    Exit(FailureResponse('wrong_thread', 'Agent bridge commands must run on the VCL main thread.'));
  end;

  Result := ExecuteBridgeRequest(aRequestJson, False, 0, 0);
end;

class function TAccessibilityAgentBridgeInternals.TransportErrorResponse(const aErrorCode, aMessage: string): string;
begin
  Result := FailureResponse(aErrorCode, aMessage);
end;

class function TAccessibilityAgentBridgeInternals.ExecuteTransportRequest(const aRequestJson: string): string;
begin
  Result := ExecuteTransportRequest(aRequestJson, 0);
end;

class function TAccessibilityAgentBridgeInternals.ExecuteTransportRequest(const aRequestJson: string;
  aStopHandle: THandle): string;
begin
  Result := ExecuteTransportRequest(aRequestJson, aStopHandle, 0);
end;

class function TAccessibilityAgentBridgeInternals.ExecuteTransportRequest(const aRequestJson: string;
  aStopHandle, aPipe: THandle): string;
begin
  Result := ExecuteBridgeRequest(aRequestJson, True, aStopHandle, aPipe);
end;

class function TAccessibilityAgentBridge.MutationEnabled: Boolean;
begin
  Result := gMutationEnabled;
end;

class procedure TAccessibilityAgentBridge.RegisterCommand(const aName: string; const aDescription: string;
  const aHandler: TAgentBridgeCommandHandler);
var
  lCommand: TAgentBridgeRegisteredCommand;
begin
  if aName = '' then
  begin
    raise EArgumentException.Create('Agent bridge command name must not be empty.');
  end;
  if not Assigned(aHandler) then
  begin
    raise EArgumentNilException.Create('Agent bridge command handler must not be nil.');
  end;

  lCommand.Description := aDescription;
  lCommand.Handler := aHandler;
  System.TMonitor.Enter(gCommandsLock);
  try
    if gRegisteredCommands = nil then
    begin
      gRegisteredCommands := TDictionary<string, TAgentBridgeRegisteredCommand>.Create(TStringComparer.Ordinal);
    end;
    gRegisteredCommands.AddOrSetValue(aName, lCommand);
  finally
    System.TMonitor.Exit(gCommandsLock);
  end;
end;

class procedure TAccessibilityAgentBridge.RegisterGridReader(aReader: TAgentBridgeGridReader);
begin
  if not Assigned(aReader) then
  begin
    raise EArgumentNilException.Create('Agent bridge grid reader must not be nil.');
  end;

  System.TMonitor.Enter(gCommandsLock);
  try
    if gGridReaders = nil then
    begin
      gGridReaders := TList<TAgentBridgeGridReader>.Create;
    end;
    if not gGridReaders.Contains(aReader) then
    begin
      gGridReaders.Add(aReader);
      gGridReaderCount := gGridReaders.Count;
    end;
  finally
    System.TMonitor.Exit(gCommandsLock);
  end;
end;

class procedure TAccessibilityAgentBridge.SetMutationEnabled(aValue: Boolean);
begin
  gMutationEnabled := aValue;
  if not aValue and (gBridgeState <> nil) then
  begin
    gBridgeState.CancelPendingOperations('mutation_disabled',
      'Mutation commands were disabled before the queued invoke ran.');
  end;
end;

class function TAccessibilityAgentBridge.UnregisterCommand(const aName: string): Boolean;
begin
  Result := False;
  if (aName = '') or (gCommandsLock = nil) then
  begin
    Exit;
  end;

  System.TMonitor.Enter(gCommandsLock);
  try
    if (gRegisteredCommands <> nil) and gRegisteredCommands.ContainsKey(aName) then
    begin
      gRegisteredCommands.Remove(aName);
      Result := True;
    end;
  finally
    System.TMonitor.Exit(gCommandsLock);
  end;
end;

class function TAccessibilityAgentBridge.UnregisterGridReader(aReader: TAgentBridgeGridReader): Boolean;
begin
  Result := False;
  if (not Assigned(aReader)) or (gCommandsLock = nil) then
  begin
    Exit;
  end;

  System.TMonitor.Enter(gCommandsLock);
  try
    if (gGridReaders <> nil) and gGridReaders.Contains(aReader) then
    begin
      gGridReaders.Remove(aReader);
      gGridReaderCount := gGridReaders.Count;
      Result := True;
    end;
  finally
    System.TMonitor.Exit(gCommandsLock);
  end;
end;

initialization
  gCaptureAdmissionLock := TObject.Create;
  gCommandsLock := TObject.Create;

finalization
  gCaptureAdmission := nil;
  gCaptureAdmissionLock.Free;
  ClearBridgeClassMetaTable;
  gGridReaderCount := 0;
  FreeAndNil(gGridReaders);
  FreeAndNil(gRegisteredCommands);
  FreeAndNil(gCommandsLock);
  FreeAndNil(gBridgeState);

end.
