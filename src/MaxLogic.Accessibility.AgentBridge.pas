unit MaxLogic.Accessibility.AgentBridge;

interface

uses
  System.JSON,
{$IFDEF DEBUG}
  System.SyncObjs,
{$ENDIF}
  MaxLogic.Accessibility.AgentBridge.Properties, MaxLogic.Accessibility.UIAutomationCore;

type
  TAgentBridgeCommandHandler = reference to function(const aArgs: TJSONObject): TJSONValue;

  TAgentBridgeGridSnapshot = MaxLogic.Accessibility.AgentBridge.Properties.TAgentBridgeGridSnapshot;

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

  TAgentBridgePipeLivenessCheck = function(aPipe: THandle): Boolean;

  TAccessibilityAgentBridgeInternals = record
  public
    class function ExecuteTransportRequest(const aRequestJson: string): string; overload; static;
    class function TransportErrorResponse(const aErrorCode, aMessage: string): string; static;
    class function ExecuteTransportRequest(const aRequestJson: string; aStopHandle: THandle): string; overload; static;
    class function ExecuteTransportRequest(const aRequestJson: string; aStopHandle, aPipe: THandle;
      aPipeConnected: TAgentBridgePipeLivenessCheck = nil): string; overload; static;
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
  Winapi.ActiveX, Winapi.Messages, Winapi.Windows,
  Vcl.ActnList, Vcl.ActnMan, Vcl.ActnMenus, Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.Controls, Vcl.ExtCtrls,
  Vcl.Forms, Vcl.Grids, Vcl.Menus, Vcl.StdCtrls,
  MaxLogic.Accessibility.AgentBridge.Capture, MaxLogic.Accessibility.AgentBridge.LayoutCheck,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Framework, MaxLogic.Accessibility.Manager,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclAdapters;

const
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

type
  TAgentBridgeCheckBoxAccess = class(TCustomCheckBox);
  TAgentBridgeCheckListBoxAccess = class(TCustomCheckListBox);
  TAgentBridgeControlAccess = class(TControl);
  TAgentBridgeFormAccess = class(TCustomForm);
  TAgentBridgeWinControlAccess = class(TWinControl);

  TAgentBridgeRegisteredCommand = record
    Description: string;
    Handler: TAgentBridgeCommandHandler;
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

  TSnapshotControlEntry = record
    HasScreenRect: Boolean;
    Ref: string;
    ScreenRect: TRect;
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

  TAccessibilityAgentBridgeState = class(TComponent)
  private
    fControlsByRef: TDictionary<string, TControl>;
    fEntriesByControl: TDictionary<TControl, TSnapshotControlEntry>;
    fForm: TCustomForm;
    fNextRefIndex: Integer;
    fNextOperationSequence: UInt64;
    fOperations: TDictionary<string, TAgentBridgeOperation>;
    fSnapshotId: UInt64;
    fSnapshotRefPrefix: string;
    function BuildControlInfoPrepared(aControl: TControl; aIncludeAccessibility: Boolean;
      aDetail: TAccessibilityAgentBridgeMapDetail; aIncludeMaskedText: Boolean): TAgentBridgeControlInfoPayload;
    function BuildControlTarget(aControl: TControl): TJSONObject;
    function BuildControlAncestors(aControl: TControl): TJSONArray;
    function BuildControlsInfoPrepared(aRefs: TJSONArray; aIncludeAccessibility: Boolean;
      aDetail: TAccessibilityAgentBridgeMapDetail; aIncludeMaskedText: Boolean): TAgentBridgePreparedResponse;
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
    function ControlClientOriginForChildren(aControl: TControl; const aScreenRect: TRect): TPoint;
    function ControlScreenRect(aControl: TControl): TRect;
    function ControlScreenRectFromParentOrigin(aControl: TControl; const aParentClientOrigin: TPoint): TRect;
    function ControlScreenRectFromSnapshot(aControl: TControl): TRect;
    function ExecuteClick(aRequest: TJSONObject): TJSONObject;
    function ExecuteActionInvoke(aRequest: TJSONObject): TJSONObject;
    function ExecuteAppCall(aRequest: TJSONObject): TJSONObject;
    function ExecuteAppCommands: TJSONObject;
    function ExecuteControlInfoPrepared(aRequest: TJSONObject): TAgentBridgePreparedResponse;
    function ExecuteControlResolve(aRequest: TJSONObject): TJSONObject;
    function ExecuteControlsInfoPrepared(aRequest: TJSONObject): TAgentBridgePreparedResponse;
    function ExecuteFocus(aRequest: TJSONObject): TJSONObject;
    function ExecuteFormLayoutCheck(aRequest: TJSONObject): TJSONObject;
    function ExecuteFormMapPrepared(aRequest: TJSONObject): TAgentBridgePreparedResponse;
    function ExecuteFormsList: TJSONObject;
    function ExecuteGetProperty(aRequest: TJSONObject): TJSONObject;
    function ExecuteHello: TJSONObject;
    function ExecuteHitTest(aRequest: TJSONObject): TJSONObject;
    function ExecuteInvoke(aRequest: TJSONObject): TJSONObject;
    function ExecuteKeyboardTab(aRequest: TJSONObject): TJSONObject;
    function ExecuteOperationStatus(aRequest: TJSONObject): TJSONObject;
    function ExecuteProviderHotspots: TJSONObject;
    function ExecuteProviderMapPrepared(aRequest: TJSONObject): TAgentBridgePreparedResponse;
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
    procedure AddControlResolutionContext(aJson: TJSONObject; aControl: TControl);
    procedure ClearSnapshot;
    procedure InvalidateSnapshot;
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
    function RefForControl(aControl: TControl; out aRef: string): Boolean;
    function RegisterControl(aControl: TControl): string;
    procedure RememberControlScreenRect(aControl: TControl; const aScreenRect: TRect);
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
    function Execute(aRequest: TJSONObject): TAgentBridgePreparedResponse;
  end;


var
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

class function TAccessibilityAgentBridgeInternals.SerializeProviderNode(const aProvider: IRawElementProviderSimple;
  aFullDetail: Boolean; aMaxDepth: Integer; aMaxChildren: Integer): string;
begin
  Result := SerializeProviderNodeJson(aProvider, aFullDetail, aMaxDepth, aMaxChildren);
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

function TAccessibilityAgentBridgeState.BuildControlsInfoPrepared(aRefs: TJSONArray; aIncludeAccessibility: Boolean;
  aDetail: TAccessibilityAgentBridgeMapDetail; aIncludeMaskedText: Boolean): TAgentBridgePreparedResponse;
var
  i: Integer;
  lControl: TControl;
  lForm: TCustomForm;
  lFocusedHandle: HWND;
  lGridReaders: TArray<TAgentBridgeGridReader>;
  lIncludeAccessibility: Boolean;
  lPayload: TAgentBridgeControlsInfoPayload;
  lRect: TRect;
  lRef: string;
  lResolvedControls: TList<TControl>;
  lTree: IAccessibilityScanTree;
begin
  if (aRefs = nil) or (aRefs.Count = 0) then
  begin
    Exit(TAgentBridgeJsonPayload.Create(Failure('invalid_request', 'controls.info requires at least one ref.')));
  end;

  lResolvedControls := TList<TControl>.Create;
  try
    for i := 0 to Pred(aRefs.Count) do
    begin
      lRef := aRefs.Items[i].Value;
      if (lRef = '') or (not fControlsByRef.TryGetValue(lRef, lControl)) or (lControl = nil) or
        (csDestroying in lControl.ComponentState) then
      begin
        Exit(TAgentBridgeJsonPayload.Create(
          Failure('stale_ref', 'Control ref is unknown or no longer alive: ' + lRef)));
      end;
      lResolvedControls.Add(lControl);
    end;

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
    if aDetail = abmdFull then
    begin
      lGridReaders := SnapshotRegisteredGridReaders;
    end;

    lPayload := TAgentBridgeControlsInfoPayload.Create;
    try
      lPayload.IncludeAccessibility := lIncludeAccessibility;
      lPayload.Detail := aDetail;
      lPayload.SnapshotId := fSnapshotId;
      SetLength(lPayload.Controls, lResolvedControls.Count);
      for i := 0 to Pred(lResolvedControls.Count) do
      begin
        lControl := lResolvedControls[i];
        lRect := ControlScreenRectFromSnapshot(lControl);
        CaptureControlRecord(lControl, '', 0, lRect, lTree, nil, aDetail, lFocusedHandle, lGridReaders,
          aIncludeMaskedText, lPayload.Controls[i]);
      end;
      Result := lPayload;
    except
      lPayload.Free;
      raise;
    end;
  finally
    lResolvedControls.Free;
  end;
end;

constructor TAccessibilityAgentBridgeState.Create;
begin
  inherited Create(nil);
  fControlsByRef := TDictionary<string, TControl>.Create;
  fEntriesByControl := TDictionary<TControl, TSnapshotControlEntry>.Create;
  fOperations := TDictionary<string, TAgentBridgeOperation>.Create;
  fOperations.OnValueNotify := OperationValueNotify;
  fSnapshotRefPrefix := '@s0a';
end;

destructor TAccessibilityAgentBridgeState.Destroy;
begin
  CancelPendingOperations('bridge_shutdown', 'The agent bridge stopped before the queued invoke ran.');
  fOperations.Free;
  ClearSnapshot;
  fEntriesByControl.Free;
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
  RememberControlScreenRect(aControl, aScreenRect);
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
      if not fEntriesByControl.ContainsKey(aControl) then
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
  lCapture: TAgentBridgeControlCapture;
  lFocusedHandle: HWND;
  lRect: TRect;
  lTargetPoints: TJSONObject;
begin
  lRect := ControlScreenRect(aControl);
  TAccessibilityDiagnostics.RecordAgentBridgeFocusProbe;
  lFocusedHandle := GetFocus;
  CaptureControlRecord(aControl, '', 0, lRect, nil, nil, abmdGeometry, lFocusedHandle, nil, False, lCapture);

  Result := TJSONObject.Create;
  try
    Result.AddPair('ref', lCapture.Ref);
    AddInt(Result, 'depth', lCapture.Depth);
    Result.AddPair('name', lCapture.Name);
    Result.AddPair('className', lCapture.ClassName);
    AddInt(Result, 'uiaControlTypeId', lCapture.ControlTypeId);
    Result.AddPair('uiaControlType', lCapture.ControlTypeName);
    AddBool(Result, 'visible', lCapture.Visible);
    AddBool(Result, 'enabled', lCapture.Enabled);
    AddBool(Result, 'focused', lCapture.Focused);
    AddBool(Result, 'tabStop', lCapture.TabStop);
    AddInt(Result, 'tabOrder', lCapture.TabOrder);
    AddUInt(Result, 'handle', lCapture.Handle);
    Result.AddPair('screenRect', RectJson(lCapture.ScreenRect));
    lTargetPoints := TJSONObject.Create;
    lTargetPoints.AddPair('center',
      PointJson(Point(lCapture.ScreenRect.Left + (lCapture.ScreenRect.Width div 2),
        lCapture.ScreenRect.Top + (lCapture.ScreenRect.Height div 2))));
    Result.AddPair('targetPoints', lTargetPoints);
    AddControlResolutionContext(Result, aControl);
  except
    Result.Free;
    raise;
  end;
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
  lControl: TControl;
begin
  for lControl in fEntriesByControl.Keys do
  begin
    lControl.RemoveFreeNotification(Self);
  end;

  fEntriesByControl.Clear;
  fControlsByRef.Clear;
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
var
  lEntry: TSnapshotControlEntry;
begin
  if (aControl <> nil) and fEntriesByControl.TryGetValue(aControl, lEntry) and lEntry.HasScreenRect then
  begin
    Exit(lEntry.ScreenRect);
  end;

  Result := ControlScreenRect(aControl);
end;

function TAccessibilityAgentBridgeState.Execute(aRequest: TJSONObject): TAgentBridgePreparedResponse;
var
  lCommand: string;
  lJson: TJSONObject;
begin
  lCommand := RequestString(aRequest, 'cmd');
  if lCommand = 'form.map' then
  begin
    Exit(ExecuteFormMapPrepared(aRequest));
  end;
  if lCommand = 'provider.map' then
  begin
    Exit(ExecuteProviderMapPrepared(aRequest));
  end;
  if lCommand = 'control.info' then
  begin
    Exit(ExecuteControlInfoPrepared(aRequest));
  end;
  if lCommand = 'controls.info' then
  begin
    Exit(ExecuteControlsInfoPrepared(aRequest));
  end;

  if lCommand = 'hello' then
  begin
    lJson := ExecuteHello;
  end else if lCommand = 'forms.list' then
  begin
    lJson := ExecuteFormsList;
  end else if lCommand = 'window.info' then
  begin
    lJson := ExecuteWindowInfo(aRequest);
  end else if lCommand = 'form.layoutCheck' then
  begin
    lJson := ExecuteFormLayoutCheck(aRequest);
  end else if lCommand = 'control.resolve' then
  begin
    lJson := ExecuteControlResolve(aRequest);
  end else if lCommand = 'control.getProperty' then
  begin
    lJson := ExecuteGetProperty(aRequest);
  end else if lCommand = 'control.setProperty' then
  begin
    lJson := ExecuteSetProperty(aRequest);
  end else if lCommand = 'app.commands' then
  begin
    lJson := ExecuteAppCommands;
  end else if lCommand = 'app.call' then
  begin
    lJson := ExecuteAppCall(aRequest);
  end else if lCommand = 'hitTest' then
  begin
    lJson := ExecuteHitTest(aRequest);
  end else if lCommand = 'control.focus' then
  begin
    lJson := ExecuteFocus(aRequest);
  end else if lCommand = 'control.click' then
  begin
    lJson := ExecuteClick(aRequest);
  end else if lCommand = 'control.invoke' then
  begin
    lJson := ExecuteInvoke(aRequest);
  end else if lCommand = 'action.invoke' then
  begin
    lJson := ExecuteActionInvoke(aRequest);
  end else if lCommand = 'control.setChecked' then
  begin
    lJson := ExecuteSetChecked(aRequest);
  end else if lCommand = 'control.select' then
  begin
    lJson := ExecuteSelect(aRequest);
  end else if lCommand = 'operation.status' then
  begin
    lJson := ExecuteOperationStatus(aRequest);
  end else if lCommand = 'control.setText' then
  begin
    lJson := ExecuteSetText(aRequest, False);
  end else if lCommand = 'control.typeText' then
  begin
    lJson := ExecuteSetText(aRequest, True);
  end else if lCommand = 'keyboard.tab' then
  begin
    lJson := ExecuteKeyboardTab(aRequest);
  end else if lCommand = 'diagnostics.providerHotspots' then
  begin
    lJson := ExecuteProviderHotspots;
  end else if lCommand = 'diagnostics.providerHotspots.enable' then
  begin
    TAccessibilityDiagnostics.EnableProviderHotspotMetrics;
    lJson := SuccessCommand(lCommand);
  end else if lCommand = 'diagnostics.providerHotspots.reset' then
  begin
    TAccessibilityDiagnostics.ResetProviderHotspotMetrics;
    lJson := SuccessCommand(lCommand);
  end else if lCommand = 'diagnostics.providerHotspots.disable' then
  begin
    TAccessibilityDiagnostics.DisableProviderHotspotMetrics;
    lJson := SuccessCommand(lCommand);
  end else begin
    lJson := Failure('unknown_command', 'Unknown agent bridge command: ' + lCommand);
  end;

  Result := TAgentBridgeJsonPayload.Create(lJson);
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

function TAccessibilityAgentBridgeState.ExecuteControlInfoPrepared(aRequest: TJSONObject):
  TAgentBridgePreparedResponse;
var
  lControl: TControl;
begin
  if not ResolveControl(aRequest, lControl) then
  begin
    Exit(TAgentBridgeJsonPayload.Create(Failure('stale_ref', 'Control ref is unknown or no longer alive.')));
  end;

  Result := BuildControlInfoPrepared(lControl, RequestBool(aRequest, 'includeAccessibility', False),
    RequestMapDetail(aRequest), RequestIncludesMaskedText(aRequest));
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

function TAccessibilityAgentBridgeState.ExecuteControlsInfoPrepared(aRequest: TJSONObject):
  TAgentBridgePreparedResponse;
begin
  Result := BuildControlsInfoPrepared(RequestArray(aRequest, 'refs'),
    RequestBool(aRequest, 'includeAccessibility', False), RequestMapDetail(aRequest),
    RequestIncludesMaskedText(aRequest));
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

function TAccessibilityAgentBridgeState.ExecuteFormLayoutCheck(aRequest: TJSONObject): TJSONObject;
var
  i: Integer;
  lError: string;
  lForm: TCustomForm;
  lFormName: string;
  lFormParam: TJSONValue;
  lForms: TList<TCustomForm>;
  lMatchCount: Integer;
  lMutated: Boolean;
  lPpis: TArray<Integer>;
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

    Result := RunFormLayoutCheck(lForms, lPpis, gMutationEnabled, lMutated);
    if lMutated then
    begin
      InvalidateSnapshot;
    end;
  finally
    lForms.Free;
  end;
end;

function TAccessibilityAgentBridgeState.ExecuteFormMapPrepared(aRequest: TJSONObject):
  TAgentBridgePreparedResponse;
var
  lForm: TCustomForm;
begin
  lForm := ResolveForm(aRequest);
  if lForm = nil then
  begin
    Exit(TAgentBridgeJsonPayload.Create(Failure('form_not_found', 'Requested form was not found.')));
  end;

  Result := BuildFormMapPrepared(lForm, RequestBool(aRequest, 'includeAccessibility', True),
    RequestBool(aRequest, 'visibleOnly', False), RequestMapDetail(aRequest),
    RequestBoundedInt(aRequest, 'maxDepth', cFormMapDefaultMaxDepth, 0, cFormMapMaximumMaxDepth),
    RequestBoundedInt(aRequest, 'maxChildren', cFormMapDefaultMaxChildren, 1, cFormMapMaximumMaxChildren),
    RequestBoundedInt(aRequest, 'maxControls', cFormMapDefaultMaxControls, 1, cFormMapMaximumMaxControls),
    RequestIncludesMaskedText(aRequest));
end;

function TAccessibilityAgentBridgeState.ExecuteProviderMapPrepared(aRequest: TJSONObject):
  TAgentBridgePreparedResponse;
var
  lForm: TCustomForm;
begin
  lForm := ResolveForm(aRequest);
  if lForm = nil then
  begin
    Exit(TAgentBridgeJsonPayload.Create(Failure('form_not_found', 'Requested form was not found.')));
  end;

  Result := BuildProviderMapPrepared(lForm, RequestMapDetail(aRequest),
    RequestBoundedInt(aRequest, 'maxDepth', 3, 0, 16), RequestBoundedInt(aRequest, 'maxChildren', 200, 1, 2000),
    RequestIncludesMaskedText(aRequest));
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
    lCurrentText := ReadMetaText(lControl, GetBridgeClassMeta(lControl));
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
  Result := (fControlsByRef.Count = 0) and (fEntriesByControl.Count = 0);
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
  lEntry: TSnapshotControlEntry;
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation <> opRemove) or not (aComponent is TControl) then
  begin
    Exit;
  end;

  lControl := aComponent as TControl;
  if fEntriesByControl.TryGetValue(lControl, lEntry) then
  begin
    fEntriesByControl.Remove(lControl);
    fControlsByRef.Remove(lEntry.Ref);
  end;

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
var
  lEntry: TSnapshotControlEntry;
begin
  aRef := '';
  Result := (aControl <> nil) and fEntriesByControl.TryGetValue(aControl, lEntry);
  if Result then
  begin
    aRef := lEntry.Ref;
  end;
end;

function TAccessibilityAgentBridgeState.RegisterControl(aControl: TControl): string;
var
  lEntry: TSnapshotControlEntry;
begin
  if fEntriesByControl.TryGetValue(aControl, lEntry) then
  begin
    Exit(lEntry.Ref);
  end;

  Result := fSnapshotRefPrefix + IntToStr(fNextRefIndex);
  Inc(fNextRefIndex);
  lEntry := Default(TSnapshotControlEntry);
  lEntry.Ref := Result;
  fControlsByRef.Add(Result, aControl);
  fEntriesByControl.Add(aControl, lEntry);
  aControl.FreeNotification(Self);
end;

procedure TAccessibilityAgentBridgeState.RememberControlScreenRect(aControl: TControl; const aScreenRect: TRect);
var
  lEntry: TSnapshotControlEntry;
begin
  if (aControl <> nil) and fEntriesByControl.TryGetValue(aControl, lEntry) then
  begin
    lEntry.ScreenRect := aScreenRect;
    lEntry.HasScreenRect := True;
    fEntriesByControl.AddOrSetValue(aControl, lEntry);
  end;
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
begin
  Result := SuccessCommandJson(aCommand);
end;

function TAccessibilityAgentBridgeState.SuccessMutation(const aCommand: string; const aSemantics: string;
  aMayBlockSynchronously: Boolean): TJSONObject;
begin
  Result := SuccessMutationJson(aCommand, aSemantics, aMayBlockSynchronously);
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

function CaptureBridgeResponse(aRequest: TJSONObject; out aElapsedTicks: Int64;
  out aThreadId: Cardinal): TAgentBridgePreparedResponse;
var
  lStartedTicks: Int64;
begin
  Result := nil;
  aThreadId := GetCurrentThreadId;
  lStartedTicks := TStopwatch.GetTimeStamp;
  try
    if aThreadId <> MainThreadID then
    begin
      Result := TAgentBridgeJsonPayload.Create(
        FailureJson('wrong_thread', 'Agent bridge commands must run on the VCL main thread.'));
    end else begin
      try
        Result := BridgeState.Execute(aRequest);
      except
        on lException: Exception do
        begin
          FreeAndNil(Result);
          Result := TAgentBridgeJsonPayload.Create(
            FailureJson('exception', 'Agent bridge command failed (' + lException.ClassName + ').'));
        end;
      end;
    end;
  finally
    aElapsedTicks := TStopwatch.GetTimeStamp - lStartedTicks;
  end;

  if Result = nil then
  begin
    Result := TAgentBridgeJsonPayload.Create(
      FailureJson('exception', 'Agent bridge command produced no response.'));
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
    function Acquire(aStopHandle, aPipe: THandle; aPipeConnected: TAgentBridgePipeLivenessCheck;
      aWaitMs: DWORD): TAgentBridgeAdmissionResult;
    procedure Release;
  end;

  TAgentBridgeCaptureAdmission = class(TInterfacedObject, IAgentBridgeCaptureAdmission)
  private
    fOccupied: Boolean;
    fWaiters: TList<Pointer>;
  public
    constructor Create;
    destructor Destroy; override;
    function Acquire(aStopHandle, aPipe: THandle; aPipeConnected: TAgentBridgePipeLivenessCheck;
      aWaitMs: DWORD): TAgentBridgeAdmissionResult;
    procedure Release;
  end;

  TAgentBridgeCaptureState = (abcsPending, abcsRunning, abcsCancelled);

  IAgentBridgeCapture = interface
    ['{9BC9A23E-B7DC-4FEA-81A2-54AF2054E039}']
    function Admit(aStopHandle: THandle; aWaitMs: DWORD): TAgentBridgeAdmissionResult;
    function CancelPending: Boolean;
    procedure Run;
    function WaitForCompletion(aStopHandle: THandle): string;
    function TakeResponse(out aCaptureTicks, aSynchronizedTicks: Int64;
      out aThreadId: Cardinal): TAgentBridgePreparedResponse;
  end;

  TAgentBridgeCapture = class(TInterfacedObject, IAgentBridgeCapture)
  private
    fAdmission: IAgentBridgeCaptureAdmission;
    fCaptureException: TObject;
    fCaptureTicks: Int64;
    fCompleted: TEvent;
    fPipe: THandle;
    fPipeConnected: TAgentBridgePipeLivenessCheck;
    fPrepared: TAgentBridgePreparedResponse;
    fRequest: TJSONObject;
    fState: Integer;
    fSynchronizedTicks: Int64;
    fThreadId: Cardinal;
    function CaptureCompleted(aStopHandle: THandle): Boolean;
    function TryStart: Boolean;
    procedure ReleaseAdmission;
  public
    constructor Create(var aRequest: TJSONObject; aPipe: THandle; aPipeConnected: TAgentBridgePipeLivenessCheck);
    destructor Destroy; override;
    function Admit(aStopHandle: THandle; aWaitMs: DWORD): TAgentBridgeAdmissionResult;
    function CancelPending: Boolean;
    procedure Run;
    function WaitForCompletion(aStopHandle: THandle): string;
    function TakeResponse(out aCaptureTicks, aSynchronizedTicks: Int64;
      out aThreadId: Cardinal): TAgentBridgePreparedResponse;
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

function IsPipeClientConnected(aPipe: THandle; aPipeConnected: TAgentBridgePipeLivenessCheck): Boolean;
begin
  if (aPipe = 0) or not Assigned(aPipeConnected) then
  begin
    Exit(True);
  end;
  Result := aPipeConnected(aPipe);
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
  aPipeConnected: TAgentBridgePipeLivenessCheck; aWaitMs: DWORD): TAgentBridgeAdmissionResult;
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
    Result := IsPipeClientConnected(aPipe, aPipeConnected);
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

constructor TAgentBridgeCapture.Create(var aRequest: TJSONObject; aPipe: THandle;
  aPipeConnected: TAgentBridgePipeLivenessCheck);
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
  fPipeConnected := aPipeConnected;
  fRequest := aRequest;
  aRequest := nil;
end;

destructor TAgentBridgeCapture.Destroy;
begin
  // Covers a failure to queue Run. A queued Run holds its own reference and releases in its finally block.
  ReleaseAdmission;
  fCaptureException.Free;
  fPrepared.Free;
  fRequest.Free;
  fCompleted.Free;
  inherited Destroy;
end;

function TAgentBridgeCapture.Admit(aStopHandle: THandle; aWaitMs: DWORD): TAgentBridgeAdmissionResult;
var
  lAdmission: IAgentBridgeCaptureAdmission;
begin
  lAdmission := CaptureAdmission;
  Result := lAdmission.Acquire(aStopHandle, fPipe, fPipeConnected, aWaitMs);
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
    Result := (fState = Ord(abcsPending)) and IsPipeClientConnected(fPipe, fPipeConnected);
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
      fPrepared := CaptureBridgeResponse(fRequest, fCaptureTicks, fThreadId);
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
  until not IsPipeClientConnected(fPipe, fPipeConnected);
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

function TAgentBridgeCapture.TakeResponse(out aCaptureTicks, aSynchronizedTicks: Int64;
  out aThreadId: Cardinal): TAgentBridgePreparedResponse;
var
  lException: TObject;
begin
  if fCaptureException <> nil then
  begin
    lException := fCaptureException;
    fCaptureException := nil;
    raise lException;
  end;
  aCaptureTicks := fCaptureTicks;
  aSynchronizedTicks := fSynchronizedTicks;
  aThreadId := fThreadId;
  Result := fPrepared;
  fPrepared := nil;
end;

function SynchronizeBridgeCapture(var aRequest: TJSONObject; aStopHandle, aPipe: THandle;
  aPipeConnected: TAgentBridgePipeLivenessCheck; out aDropped: Boolean; out aCaptureTicks, aSynchronizedTicks: Int64;
  out aThreadId: Cardinal): TAgentBridgePreparedResponse;
var
  lCapture: IAgentBridgeCapture;
  lFailureMessage: string;
  lRun: TThreadProcedure;
  lValue: TJSONValue;
  lWaitMs: Int64;
begin
  aDropped := False;
  aCaptureTicks := 0;
  aSynchronizedTicks := 0;
  aThreadId := 0;
  lWaitMs := 0;
  lValue := aRequest.GetValue('admissionWaitMs');
  if lValue <> nil then
  begin
    if not (lValue is TJSONNumber) or not TryStrToInt64(lValue.Value, lWaitMs) or (lWaitMs < 0) then
    begin
      Exit(TAgentBridgeJsonPayload.Create(
        FailureJson('invalid_request', 'admissionWaitMs must be a non-negative integer.')));
    end;
    if lWaitMs > cAgentBridgeMaximumAdmissionWaitMs then
    begin
      lWaitMs := cAgentBridgeMaximumAdmissionWaitMs;
    end;
  end;

  // The queue and the pipe worker share ownership, including after a failed wait.
  lCapture := TAgentBridgeCapture.Create(aRequest, aPipe, aPipeConnected);
  case lCapture.Admit(aStopHandle, DWORD(lWaitMs)) of
    abarBusy:
      Exit(TAgentBridgeJsonPayload.Create(
        FailureJson('bridge_busy', 'Agent bridge is busy with another capture. The command was not run.')));
    abarDropped:
      begin
        aDropped := True;
        Exit(nil);
      end;
  end;
  if not IsPipeClientConnected(aPipe, aPipeConnected) then
  begin
    aDropped := True;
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
      if not IsPipeClientConnected(aPipe, aPipeConnected) then
      begin
        aDropped := True;
        Exit(nil);
      end;
      Exit(TAgentBridgeJsonPayload.Create(FailureJson('exception', lFailureMessage)));
    end;
    Result := lCapture.TakeResponse(aCaptureTicks, aSynchronizedTicks, aThreadId);
    if Result = nil then
    begin
      aDropped := True;
    end;
  finally
    // Even an enqueue or wait exception must end use of the worker-owned handle.
    lCapture.CancelPending;
  end;
end;

function ExecuteBridgeRequest(const aRequestJson: string; aMarshalToMainThread: Boolean;
  aStopHandle, aPipe: THandle; aPipeConnected: TAgentBridgePipeLivenessCheck = nil): string;
var
  lDropped: Boolean;
  lParseFailure: TJSONObject;
  lPhaseStartedTicks: Int64;
  lPrepared: TAgentBridgePreparedResponse;
  lRequest: TJSONObject;
  lRequestStartedTicks: Int64;
  lThreadIds: TAgentBridgeTimingThreadIds;
  lTicks: TAgentBridgeTimingTicks;
begin
  lThreadIds[btpSynchronized] := 0;
  lRequestStartedTicks := TStopwatch.GetTimeStamp;
  lPrepared := nil;
  lRequest := nil;
  try
    lParseFailure := ParseBridgeRequest(aRequestJson, lRequest, lTicks[btpParse], lThreadIds[btpParse]);
    if lParseFailure <> nil then
    begin
      lPrepared := TAgentBridgeJsonPayload.Create(lParseFailure);
      lThreadIds[btpCapture] := 0;
      lTicks[btpCapture] := 0;
      lTicks[btpSynchronized] := 0;
    end else if aMarshalToMainThread and (GetCurrentThreadId <> MainThreadID) then
    begin
      lPrepared := SynchronizeBridgeCapture(lRequest, aStopHandle, aPipe, aPipeConnected, lDropped, lTicks[btpCapture],
        lTicks[btpSynchronized], lThreadIds[btpCapture]);
      if lDropped then
      begin
        Exit('');
      end;
    end else begin
      lPhaseStartedTicks := TStopwatch.GetTimeStamp;
      lPrepared := CaptureBridgeResponse(lRequest, lTicks[btpCapture], lThreadIds[btpCapture]);
      lTicks[btpSynchronized] := TStopwatch.GetTimeStamp - lPhaseStartedTicks; //PALOFF WARN52 same-width tick arithmetic
    end;

    Result := SerializePreparedBridgeResponse(lPrepared, lRequestStartedTicks, lTicks, lThreadIds);
  finally
    lPrepared.Free;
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
  aStopHandle, aPipe: THandle; aPipeConnected: TAgentBridgePipeLivenessCheck): string;
begin
  Result := ExecuteBridgeRequest(aRequestJson, True, aStopHandle, aPipe, aPipeConnected);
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
