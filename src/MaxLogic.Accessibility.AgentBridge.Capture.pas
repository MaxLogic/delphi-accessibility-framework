unit MaxLogic.Accessibility.AgentBridge.Capture;

interface

uses
  System.JSON, System.SysUtils, System.Types,
  MaxLogic.Accessibility.AgentBridge.Properties, MaxLogic.Accessibility.UIAutomationCore;

type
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
    function HasBodyFields: Boolean; virtual;
    procedure WriteBody(aBuilder: TStringBuilder); virtual; abstract;
  end;

  TAgentBridgeJsonPayload = class(TAgentBridgePreparedResponse)
  private
    fJson: TJSONObject;
  public
    constructor Create(aJson: TJSONObject);
    destructor Destroy; override;
    function EstimatedCapacity: Integer; override;
    function HasBodyFields: Boolean; override;
    procedure WriteBody(aBuilder: TStringBuilder); override;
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

  TAgentBridgeControlsInfoPayload = class(TAgentBridgePreparedResponse)
  public
    Controls: TArray<TAgentBridgeControlCapture>;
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

  TAgentBridgeTimingPhase = (btpCapture, btpParse, btpSerialization, btpSynchronized);
  TAgentBridgeTimingThreadIds = array[TAgentBridgeTimingPhase] of Cardinal;
  TAgentBridgeTimingTicks = array[TAgentBridgeTimingPhase] of Int64;

function CaptureProviderNode(const aProvider: IRawElementProviderSimple; aDepth: Integer; aMaxDepth: Integer;
  aMaxChildren: Integer; aDetail: TAccessibilityAgentBridgeMapDetail; var aNodes: TArray<TAgentBridgeProviderNodeCapture>;
  var aNodeCount: Integer; aIncludeMaskedText: Boolean = False): Integer;
function SerializeProviderNodeJson(const aProvider: IRawElementProviderSimple; aFullDetail: Boolean;
  aMaxDepth: Integer; aMaxChildren: Integer): string;
function SerializePreparedBridgeResponse(aPrepared: TAgentBridgePreparedResponse; aRequestStartedTicks: Int64;
  var aTicks: TAgentBridgeTimingTicks; var aThreadIds: TAgentBridgeTimingThreadIds): string;
function ParseBridgeRequest(const aRequestJson: string; out aRequest: TJSONObject; out aElapsedTicks: Int64;
  out aThreadId: Cardinal): TJSONObject;

implementation

uses
  System.Classes, System.Diagnostics, System.Math,
  Winapi.ActiveX, Winapi.Windows,
  Vcl.Controls, Vcl.StdCtrls,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.VclAdapters;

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

function TAgentBridgePreparedResponse.HasBodyFields: Boolean;
begin
  Result := True;
end;

constructor TAgentBridgeJsonPayload.Create(aJson: TJSONObject);
begin
  inherited Create;
  fJson := aJson;
end;

destructor TAgentBridgeJsonPayload.Destroy;
begin
  fJson.Free;
  inherited Destroy;
end;

function TAgentBridgeJsonPayload.EstimatedCapacity: Integer;
begin
  Result := 512;
end;

function TAgentBridgeJsonPayload.HasBodyFields: Boolean;
begin
  Result := (fJson <> nil) and (fJson.Count > 0);
end;

procedure TAgentBridgeJsonPayload.WriteBody(aBuilder: TStringBuilder);
var
  lJson: string;
begin
  if fJson = nil then
  begin
    raise EInvalidOperation.Create('Agent bridge response was nil.');
  end;

  lJson := fJson.ToJSON;
  if (Length(lJson) < 2) or (lJson[1] <> '{') or (lJson[Length(lJson)] <> '}') then
  begin
    raise EInvalidOperation.Create('Agent bridge response was not a JSON object.');
  end;

  if Length(lJson) > 2 then
  begin
    aBuilder.Append(lJson, 1, Length(lJson) - 2);
  end;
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

function TAgentBridgeControlsInfoPayload.EstimatedCapacity: Integer;
begin
  if Detail = abmdFull then
  begin
    Result := 512 + Length(Controls) * 448;
  end else begin
    Result := 512 + Length(Controls) * 288;
  end;
end;

procedure TAgentBridgeControlsInfoPayload.WriteBody(aBuilder: TStringBuilder);
var
  i: Integer;
begin
  aBuilder.Append('"ok":true,"cmd":"controls.info","protocolVersion":');
  aBuilder.Append(cAgentBridgeProtocolVersion);
  aBuilder.Append(',"includeAccessibility":');
  AppendJsonBool(aBuilder, IncludeAccessibility);
  aBuilder.Append(',"detail":');
  AppendJsonString(aBuilder, MapDetailName(Detail));
  aBuilder.Append(',"snapshotId":');
  aBuilder.Append(SnapshotId);
  aBuilder.Append(',"controls":[');
  for i := 0 to High(Controls) do
  begin
    if i > 0 then
    begin
      aBuilder.Append(',');
    end;
    AppendControlCaptureJson(aBuilder, Controls[i]);
  end;
  aBuilder.Append(']');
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
      AppendBridgeTimingToBuilder(lBuilder, aPrepared.HasBodyFields,
        TStopwatch.GetTimeStamp - aRequestStartedTicks, aTicks, aThreadIds);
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

function SerializeProviderNodeJson(const aProvider: IRawElementProviderSimple; aFullDetail: Boolean;
  aMaxDepth: Integer; aMaxChildren: Integer): string;
var
  lBuilder: TStringBuilder;
  lDetail: TAccessibilityAgentBridgeMapDetail;
  lNodeCount: Integer;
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

end.
