unit MaxLogic.Accessibility.AgentBridge.Properties;

interface

uses
  System.Classes, System.JSON, System.Types, System.TypInfo,
  Winapi.Windows,
  Vcl.Controls, Vcl.Forms,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.UIAutomationCore;

const
  cAgentBridgeProtocolVersion = 2;

type
  TAccessibilityAgentBridgeMapDetail = (abmdFull, abmdGeometry);

  TAgentBridgeGridSnapshot = record
    Columns: TArray<string>;
    CurrentRow: Integer;
    HasMaskedCells: Boolean;
    Rows: TArray<TArray<string>>;
    TabText: string;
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
    HasCaptionProp: Boolean;
    HasTextProp: Boolean;
  end;

function AddBool(aObject: TJSONObject; const aName: string; aValue: Boolean): TJSONObject;
function AddInt(aObject: TJSONObject; const aName: string; aValue: Integer): TJSONObject;
function AddUInt(aObject: TJSONObject; const aName: string; aValue: UInt64): TJSONObject;
function JsonObjectToString(aObject: TJSONObject): string;
function FailureJson(const aErrorCode: string; const aMessage: string): TJSONObject;
function FailureResponse(const aErrorCode: string; const aMessage: string): string;
function SuccessCommandJson(const aCommand: string): TJSONObject;
function SuccessMutationJson(const aCommand: string; const aSemantics: string;
  aMayBlockSynchronously: Boolean = False): TJSONObject;
function PointJson(const aPoint: TPoint): TJSONObject;
function RectJson(const aRect: TRect): TJSONObject;
function RequestString(aRequest: TJSONObject; const aName: string): string;
function RequestArray(aRequest: TJSONObject; const aName: string): TJSONArray;
function RequestBool(aRequest: TJSONObject; const aName: string; aDefault: Boolean): Boolean;
function RequestIncludesMaskedText(aRequest: TJSONObject): Boolean;
function RequestInt(aRequest: TJSONObject; const aName: string; out aValue: Integer): Boolean;
function RequestUInt64(aRequest: TJSONObject; const aName: string; out aValue: UInt64): Boolean;
function RequestMapDetail(aRequest: TJSONObject): TAccessibilityAgentBridgeMapDetail;
function RequestBoundedInt(aRequest: TJSONObject; const aName: string; aDefault: Integer; aMin: Integer;
  aMax: Integer): Integer;
function MapDetailName(aDetail: TAccessibilityAgentBridgeMapDetail): string;
function ControlIsVisibleChildInActivePage(aControl: TControl): Boolean;
function PropertyHasKind(aPropInfo: PPropInfo; const aKinds: TTypeKinds): Boolean;
function WriteStringProperty(aObject: TObject; const aPropertyName: string; const aValue: string): Boolean;
function TryReadFormAgentGuide(aForm: TCustomForm; out aGuide: string): Boolean;
function CollectPublishedPropertyNames(aObject: TObject): TJSONArray;
function IsBooleanTypeInfo(aTypeInfo: PTypeInfo): Boolean;
function PropertyKindName(aPropInfo: PPropInfo): string;
function ResolvePublishedProperty(aRootObject: TObject; const aPath: string; out aTargetObject: TObject;
  out aPropInfo: PPropInfo; out aErrorCode: string; out aErrorMessage: string; out aAvailable: TJSONArray): Boolean;
function ReadPublishedPropertyJson(aRootControl: TControl; aTargetObject: TObject; aPropInfo: PPropInfo;
  aIncludeMaskedText: Boolean): TJSONValue;
function IsProtectedMaskingPropertyName(const aName: string): Boolean;
function TryValidateAndParsePropertyValue(aPropInfo: PPropInfo; aValue: TJSONValue; out aOrdValue: Int64;
  out aFloatValue: Extended; out aStringValue: string; out aErrorCode: string; out aErrorMessage: string): Boolean;
procedure ApplyParsedPropertyValue(aTargetObject: TObject; aPropInfo: PPropInfo; aOrdValue: Int64;
  aFloatValue: Extended; const aStringValue: string);
function NativeUiaControlTypeId(aControl: TControl): Integer;
function NativeUiaControlTypeName(aControlTypeId: Integer): string;
function TryVariantToInteger(const aValue: OleVariant; out aInteger: Integer): Boolean;
function TryProviderStringProperty(const aProvider: IRawElementProviderSimple;
  const aDirectAccess: IAccessibilityProviderDirectAccess; aPropertyId: PROPERTYID; out aValue: string): Boolean;
function TryProviderIntegerProperty(const aProvider: IRawElementProviderSimple;
  const aDirectAccess: IAccessibilityProviderDirectAccess; aPropertyId: PROPERTYID; out aValue: Integer): Boolean;
function TryProviderNativeWindowHandle(const aDirectAccess: IAccessibilityProviderDirectAccess;
  out aValue: HWND): Boolean;
function TryProviderValueText(const aDirectAccess: IAccessibilityProviderDirectAccess; out aValue: string): Boolean;
function TryProviderBoundingRectangle(const aProvider: IRawElementProviderSimple;
  const aGeometryAccess: IAccessibilityProviderGeometryAccess; out aValue: UiaRect): Boolean;
function RedactBridgeControlText(aControl: TControl; const aText: string; aMasked: Boolean): string;
procedure AddBridgeControlText(aJson: TJSONObject; const aField, aText: string; aControl: TControl;
  aMasked: Boolean; aAllowSafeText: Boolean = False; aRequestAllowsValue: Boolean = False);
procedure ClearBridgeClassMetaTable;
function GetBridgeClassMeta(aControl: TControl): PBridgeClassMeta;
function ReadMetaCaption(aControl: TControl; aMeta: PBridgeClassMeta): string;
function ReadMetaText(aControl: TControl; aMeta: PBridgeClassMeta): string;
function CheckBoxStateName(aState: Integer; aChecked: Boolean): string;

implementation

uses
  System.Generics.Collections, System.Generics.Defaults, System.Math, System.StrUtils, System.SysUtils,
  System.Variants,
  Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.Graphics, Vcl.Grids, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclHelpers;

type
  TAgentBridgeControlAccess = class(TControl);

var
  gBridgeClassMetaBuckets: TArray<PBridgeClassMeta>;
  gBridgeClassMetaCount: Integer;
  gBridgeClassMetaMask: NativeUInt;

function ControlIsVisibleChildInActivePage(aControl: TControl): Boolean;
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

function SuccessCommandJson(const aCommand: string): TJSONObject;
var
  lResponse: TJSONObject;
begin
  lResponse := TJSONObject.Create;
  AddBool(lResponse, 'ok', True);
  lResponse.AddPair('cmd', aCommand);
  AddInt(lResponse, 'protocolVersion', cAgentBridgeProtocolVersion);
  Result := lResponse;
end;

function SuccessMutationJson(const aCommand: string; const aSemantics: string;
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
var
  lPropInfo: PPropInfo;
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
      lPropInfo := GetPropInfo(aControl.ClassInfo, 'Caption');
      if PropertyHasKind(lPropInfo, [tkString, tkLString, tkWString, tkUString]) then
      begin
        aMeta.CaptionProp := lPropInfo;
      end else begin
        aMeta.CaptionProp := nil;
      end;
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
var
  lPropInfo: PPropInfo;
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
      lPropInfo := GetPropInfo(aControl.ClassInfo, 'Text');
      if PropertyHasKind(lPropInfo, [tkString, tkLString, tkWString, tkUString]) then
      begin
        aMeta.TextProp := lPropInfo;
      end else begin
        aMeta.TextProp := nil;
      end;
      aMeta.HasTextProp := True;
    end;
    if aMeta.TextProp = nil then
    begin
      Exit('');
    end;
    Result := GetStrProp(aControl, aMeta.TextProp);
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

initialization

finalization
  ClearBridgeClassMetaTable;

end.
