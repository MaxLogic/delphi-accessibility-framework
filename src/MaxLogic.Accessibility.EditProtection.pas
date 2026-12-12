unit MaxLogic.Accessibility.EditProtection;

interface

uses
  System.Classes, System.Generics.Collections, System.Rtti, System.TypInfo,
  Winapi.Windows,
  Vcl.Controls, Vcl.Grids;

type
  TAccessibilityInplaceEditorTextState = (ietsOther, ietsUnavailable, ietsOrdinary, ietsMasked);
  TAccessibilityInplaceEditorTextPolicy = function(aEditor: TInplaceEdit;
    aCheckPassword: Boolean): TAccessibilityInplaceEditorTextState;
  TAccessibilityInplaceEditorLoadPolicy = function(aEditor: TInplaceEdit): TAccessibilityInplaceEditorTextState;

  TScannerClassFlag = (
    scfDirectCaption,
    scfDirectText,
    scfIsCustomEdit,
    scfIsCustomComboBox,
    scfIsCustomCombo,
    scfIsCustomLabel,
    scfIsLabelControl,
    scfIsTextInput,
    scfIsNativeCollectionTarget,
    scfIsWinControl,
    scfIsCustomGrid,
    scfIsCustomForm,
    scfIsInplaceEdit,
    scfIsExactEdit,
    scfIsExactMemo,
    scfIsLabeledEdit
  );
  TScannerClassFlags = set of TScannerClassFlag;

  TScannerPropSlot = (
    spsAccessibleName,
    spsCaption,
    spsEditLabel,
    spsFocusControl,
    spsTextHint,
    spsText
  );

  TMaskProperties = record
    PasswordChar: TRttiProperty;
    Password: TRttiProperty;
    IsPassword: TRttiProperty;
    PasswordMode: TRttiProperty;
    TextValue: TRttiProperty;
    HasMaskProperty: Boolean;
    SingleText: Boolean;
  end;

  PScannerClassInfo = ^TScannerClassInfo;
  TScannerClassInfo = record
    ControlClass: TClass;
    Flags: TScannerClassFlags;
    Props: array[TScannerPropSlot] of PPropInfo;
    PropLoadedMask: Byte;
    MaskProps: TMaskProperties;
    MaskPropsLoaded: Boolean;
    CanMaskStatic: Boolean;
  end;

  IScanEditNames = interface
    ['{D81A6B4E-247D-4BA1-B850-A301469DEF2D}']
    function HasCapacity: Boolean;
    function IsLive(aControl: TControl): Boolean;
    procedure Watch(aControl: TControl);
    function MayExposeName(aControl: TControl): Boolean;
    function SafeHelpText(aControl: TControl; const aHelpText: string): string;
  end;

  TScanEditNameNotifications = class(TComponent)
  private
    fControls: THashSet<Pointer>;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;
    function HasCapacity: Boolean;
    function IsLive(aControl: TControl): Boolean;
    procedure Watch(aControl: TControl);
    function MayExposeName(aControl: TControl): Boolean;
    function SafeHelpText(aControl: TControl; const aHelpText: string): string;
  end;

  TScanEditNames = class(TInterfacedObject, IScanEditNames)
  private
    fNotifications: TScanEditNameNotifications;
  public
    constructor Create;
    destructor Destroy; override;
    function HasCapacity: Boolean;
    function IsLive(aControl: TControl): Boolean;
    procedure Watch(aControl: TControl);
    function MayExposeName(aControl: TControl): Boolean;
    function SafeHelpText(aControl: TControl; const aHelpText: string): string;
  end;

  IScannedNameForMask = interface
    ['{107C7E90-39D0-48D6-996D-F2263A6E0A19}']
    function NameForMask(aMasked: Boolean): string;
  end;

  TAccessibilityEditProtectionCore = record
  public
    class function CanReadMaskedText(aAllowMasked: Boolean = False): Boolean; static;
    class function BoundaryMessageIsProtected(aControl: TControl): Boolean; static;
    class function CanMask(aControl: TControl): Boolean; static;
    class function IsMasked(aControl: TControl): Boolean; static;
    class function IsMaskedWithoutGridContext(aControl: TControl): Boolean; static;
    class function InplaceEditorTextIsUnavailable(aControl: TControl): Boolean; static;
    class function InplaceEditorLoadedText(aEditor: TInplaceEdit): TAccessibilityInplaceEditorTextState; static;
    class procedure RegisterInplaceEditorTextPolicy(aPolicy: TAccessibilityInplaceEditorTextPolicy); static;
    class procedure RegisterInplaceEditorLoadedText(aPolicy: TAccessibilityInplaceEditorLoadPolicy); static;
    class function MustCheckStoredName(aControl: TControl): Boolean; static;
    class function ProcessAllowsReadback: Boolean; static;
    class function ReadEditText(aControl: TControl): string; static;
    class function ReadMaskedEditText(aControl: TControl): string; static;
    class function SafeHint(aControl: TControl; const aHint: string): string; static;
    class function ProtectText(aControl: TControl; const aText: string; aRedact: Boolean;
      aAllowSafeText: Boolean = False): string; static;
  end;

function AllocatedControlHandle(aControl: TControl): HWND;
function GetScannerClassInfoForClass(aClass: TClass): PScannerClassInfo;
function GetScannerClassInfo(aObject: TObject): PScannerClassInfo; inline;
procedure ClearScannerClassInfoTable;
function MaskRttiContext: TRttiContext;

implementation

uses
  System.StrUtils, System.SysUtils, System.Variants,
  Winapi.Messages,
  Vcl.Buttons, Vcl.CheckLst, Vcl.ComCtrls, Vcl.ExtCtrls, Vcl.Forms, Vcl.StdCtrls,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Text;

type
  TScannerControlAccess = class(TControl);
  TScannerEditAccess = class(TCustomEdit);
  TScannerWinControlAccess = class(TWinControl);

function AllocatedControlHandle(aControl: TControl): HWND;
begin
  Result := 0;
  if aControl is TWinControl then
  begin
    if TWinControl(aControl).HandleAllocated then
    begin
      Result := TWinControl(aControl).Handle;
    end;
  end;
end;

var
  gClassInfoBuckets: TArray<PScannerClassInfo>;
  gClassInfoCount: Integer;
  gClassInfoMask: NativeUInt;

function ComputeClassFlags(aClass: TClass): TScannerClassFlags;
begin
  Result := [];
  if aClass.InheritsFrom(TWinControl) then
  begin
    Include(Result, scfIsWinControl);
    if aClass = TEdit then
    begin
      Include(Result, scfIsExactEdit);
      Include(Result, scfIsCustomEdit);
      Include(Result, scfDirectText);
      Include(Result, scfIsTextInput);
      Exit;
    end;
    if aClass = TMemo then
    begin
      Include(Result, scfIsExactMemo);
      Include(Result, scfIsCustomEdit);
      Include(Result, scfDirectText);
      Include(Result, scfIsTextInput);
      Exit;
    end;
    if aClass.InheritsFrom(TCustomEdit) then
    begin
      Include(Result, scfIsCustomEdit);
      Include(Result, scfDirectText);
      Include(Result, scfIsTextInput);
      if aClass.InheritsFrom(TCustomLabeledEdit) then
      begin
        Include(Result, scfIsLabeledEdit);
      end;
      if aClass.InheritsFrom(TInplaceEdit) then
      begin
        Include(Result, scfIsInplaceEdit);
      end;
      Exit;
    end;
    if aClass.InheritsFrom(TCustomComboBox) then
    begin
      Include(Result, scfIsCustomComboBox);
      Include(Result, scfIsCustomCombo);
      Include(Result, scfDirectText);
      Include(Result, scfIsTextInput);
      Exit;
    end;
    if aClass.InheritsFrom(TCustomCombo) then
    begin
      Include(Result, scfIsCustomCombo);
    end;
    if aClass.InheritsFrom(TCustomForm) then
    begin
      Include(Result, scfIsCustomForm);
      Include(Result, scfDirectCaption);
    end else if aClass.InheritsFrom(TStaticText) then
    begin
      Include(Result, scfIsLabelControl);
      Include(Result, scfDirectCaption);
    end else if aClass.InheritsFrom(TCustomButton) or aClass.InheritsFrom(TCustomCheckBox) or
      aClass.InheritsFrom(TRadioButton) or aClass.InheritsFrom(TCustomGroupBox) or
      aClass.InheritsFrom(TCustomPanel) or aClass.InheritsFrom(TTabSheet) then
    begin
      Include(Result, scfDirectCaption);
    end else if aClass.InheritsFrom(TCustomGrid) then
    begin
      Include(Result, scfIsCustomGrid);
    end else if aClass.InheritsFrom(TListBox) or aClass.InheritsFrom(TCheckListBox) or
      aClass.InheritsFrom(TTreeView) or aClass.InheritsFrom(TListView) then
    begin
      Include(Result, scfIsNativeCollectionTarget);
    end;
  end else begin
    if aClass.InheritsFrom(TCustomLabel) then
    begin
      Include(Result, scfIsCustomLabel);
      Include(Result, scfIsLabelControl);
      Include(Result, scfDirectCaption);
    end else if aClass.InheritsFrom(TToolButton) or aClass.InheritsFrom(TSpeedButton) then
    begin
      Include(Result, scfDirectCaption);
    end;
  end;
end;

procedure ClearClassInfoTable;
var
  i: Integer;
begin
  for i := 0 to High(gClassInfoBuckets) do
  begin
    if gClassInfoBuckets[i] <> nil then
    begin
      Dispose(gClassInfoBuckets[i]);
      gClassInfoBuckets[i] := nil;
    end;
  end;
  gClassInfoBuckets := nil;
  gClassInfoCount := 0;
  gClassInfoMask := 0;
end;

procedure GrowClassInfoTable;
var
  i: Integer;
  lEntry: PScannerClassInfo;
  lNewBuckets: TArray<PScannerClassInfo>;
  lNewCapacity: Integer;
  lNewMask: NativeUInt;
  lSlot: NativeUInt;
begin
  if Length(gClassInfoBuckets) = 0 then
  begin
    lNewCapacity := 64;
  end else begin
    lNewCapacity := Length(gClassInfoBuckets) * 2;
  end;
  SetLength(lNewBuckets, lNewCapacity);
  lNewMask := NativeUInt(lNewCapacity - 1);
  for i := 0 to High(gClassInfoBuckets) do
  begin
    lEntry := gClassInfoBuckets[i];
    if lEntry <> nil then
    begin
      lSlot := ((NativeUInt(lEntry.ControlClass) shr 4) xor
        (NativeUInt(lEntry.ControlClass) shr 12)) and lNewMask;
      while lNewBuckets[lSlot] <> nil do
      begin
        lSlot := (lSlot + 1) and lNewMask;
      end;
      lNewBuckets[lSlot] := lEntry;
    end;
  end;
  gClassInfoBuckets := lNewBuckets;
  gClassInfoMask := lNewMask;
end;

function GetScannerClassInfoForClass(aClass: TClass): PScannerClassInfo;
var
  lEntry: PScannerClassInfo;
  lSlot: NativeUInt;
begin
  if (Length(gClassInfoBuckets) = 0) or ((gClassInfoCount + 1) * 3 >= Length(gClassInfoBuckets) * 2) then
  begin
    GrowClassInfoTable;
  end;

  lSlot := ((NativeUInt(aClass) shr 4) xor (NativeUInt(aClass) shr 12)) and gClassInfoMask;
  while gClassInfoBuckets[lSlot] <> nil do
  begin
    if gClassInfoBuckets[lSlot].ControlClass = aClass then
    begin
      Exit(gClassInfoBuckets[lSlot]);
    end;
    lSlot := (lSlot + 1) and gClassInfoMask;
  end;

  New(lEntry);
  lEntry^ := Default(TScannerClassInfo);
  lEntry.ControlClass := aClass;
  lEntry.Flags := ComputeClassFlags(aClass);
  gClassInfoBuckets[lSlot] := lEntry;
  Inc(gClassInfoCount);
  Result := lEntry;
end;

function GetScannerClassInfo(aObject: TObject): PScannerClassInfo; inline;
begin
  Result := GetScannerClassInfoForClass(aObject.ClassType);
end;

var
  gExposeMaskedText: Boolean;
  gMaskRtti: TRttiContext;
  gStandardEditAtom: NativeUInt;
  gUser32Module: HMODULE;

function ReadMaskedTextOption: Boolean;
var
  lSetting: string;
begin
  lSetting := System.SysUtils.GetEnvironmentVariable('MAXLOGIC_A11Y_EXPOSE_MASKED_TEXT');
  Result := (lSetting = '1') or SameText(lSetting, 'true');
end;

function FindBooleanMaskProperty(aType: TRttiType; const aName: string): TRttiProperty;
begin
  Result := aType.GetProperty(aName);
  if (Result <> nil) and ((Result.PropertyType = nil) or (Result.PropertyType.Handle <> TypeInfo(Boolean))) then
  begin
    Result := nil;
  end;
end;

function FindTextProperty(aType: TRttiType): TRttiProperty;
const
  cNames: array[0..3] of string = ('Text', 'EditText', 'EditValue', 'Value');
var
  lName: string;
begin
  for lName in cNames do
  begin
    Result := aType.GetProperty(lName);
    if (Result <> nil) and Result.IsReadable and (Result.PropertyType <> nil) and
      (Result.PropertyType.TypeKind in [tkString, tkLString, tkWString, tkUString, tkVariant]) then
    begin
      Exit;
    end;
  end;
  Result := nil;
end;

function IsMultiItemControl(aControl: TControl): Boolean;
var
  lClass: TClass;
begin
  if (aControl is TCustomGrid) or (aControl is TCustomListBox) or
    (aControl is TCustomTreeView) or (aControl is TCustomListView) then
  begin
    Exit(True);
  end;

  // Keep vendor packages optional. Match the declaring unit and base class so
  // a text wrapper with an unrelated Items property can still be protected.
  lClass := aControl.ClassType;
  while lClass <> TControl do
  begin
    if MatchText(lClass.QualifiedClassName, [
      'AdvListBox.TAdvCustomListBox', 'AdvRatingGrid.TAdvCustomRatingGrid',
      'AdvSmoothImageListBox.TAdvSmoothImageListBox', 'AdvSmoothListBox.TAdvSmoothListBox',
      'AdvTreeViewBase.TAdvTreeViewBase', 'VCL.TMSFNCCustomGrid.TTMSFNCCustomGrid',
      'VCL.TMSFNCDataGridBase.TTMSFNCDataGridBase', 'VCL.TMSFNCListBox.TTMSFNCCustomListBox',
      'VCL.TMSFNCTreeViewBase.TTMSFNCTreeViewBase']) then
    begin
      Exit(True);
    end;
    lClass := lClass.ClassParent;
  end;
  Result := False;
end;

procedure EnsureMaskPropertiesLoaded(aControl: TControl; aInfo: PScannerClassInfo);
var
  lClass: TClass;
  lProps: TMaskProperties;
  lType: TRttiType;
begin
  if aInfo.MaskPropsLoaded then
  begin
    Exit;
  end;

  lClass := aInfo.ControlClass;
  lProps := Default(TMaskProperties);
  lType := gMaskRtti.GetType(lClass);
  if lType <> nil then
  begin
    lProps.TextValue := FindTextProperty(lType);
    lProps.SingleText := (scfIsCustomEdit in aInfo.Flags) or ((lProps.TextValue <> nil) and not IsMultiItemControl(aControl));
    if lProps.SingleText and not (scfIsExactEdit in aInfo.Flags) and not (scfIsExactMemo in aInfo.Flags) then
    begin
      lProps.PasswordChar := lType.GetProperty('PasswordChar');
      if (lProps.PasswordChar <> nil) and ((lProps.PasswordChar.PropertyType = nil) or
        not (lProps.PasswordChar.PropertyType.TypeKind in [tkChar, tkWChar, tkString, tkLString, tkWString, tkUString])) then
      begin
        lProps.PasswordChar := nil;
      end;
      lProps.Password := FindBooleanMaskProperty(lType, 'Password');
      lProps.IsPassword := FindBooleanMaskProperty(lType, 'IsPassword');
      lProps.PasswordMode := FindBooleanMaskProperty(lType, 'PasswordMode');
      lProps.HasMaskProperty := (lProps.PasswordChar <> nil) or (lProps.Password <> nil) or
        (lProps.IsPassword <> nil) or (lProps.PasswordMode <> nil);
    end;
  end;

  aInfo.MaskProps := lProps;
  aInfo.CanMaskStatic := (scfIsCustomEdit in aInfo.Flags) or lProps.HasMaskProperty or
    ((scfIsWinControl in aInfo.Flags) and (lProps.SingleText or ((lProps.TextValue <> nil) and not (scfIsCustomGrid in aInfo.Flags))));
  aInfo.MaskPropsLoaded := True;
end;

function MaskProperties(aControl: TControl): TMaskProperties;
var
  lInfo: PScannerClassInfo;
begin
  lInfo := GetScannerClassInfo(aControl);
  EnsureMaskPropertiesLoaded(aControl, lInfo);
  Result := lInfo.MaskProps;
end;

function PasswordCharIsSet(aControl: TControl; aProperty: TRttiProperty): Boolean;
var
  lValue: TValue;
  lText: string;
  i: Integer;
begin
  if aProperty = nil then
  begin
    Exit(False);
  end;
  lValue := aProperty.GetValue(aControl);
  if lValue.Kind in [tkChar, tkWChar] then
  begin
    Exit(lValue.AsOrdinal <> 0);
  end;
  lText := lValue.AsString;
  for i := 1 to Length(lText) do
  begin
    if lText[i] <> #0 then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

function PasswordFlagIsSet(aControl: TControl; aProperty: TRttiProperty): Boolean;
begin
  Result := (aProperty <> nil) and aProperty.GetValue(aControl).AsBoolean;
end;

function HasMaskedProperty(aControl: TControl; const aProperties: TMaskProperties): Boolean;
begin
  try
    Result := PasswordCharIsSet(aControl, aProperties.PasswordChar) or
      PasswordFlagIsSet(aControl, aProperties.Password) or PasswordFlagIsSet(aControl, aProperties.IsPassword) or
      PasswordFlagIsSet(aControl, aProperties.PasswordMode);
  except
    // A failing mask getter provides no basis for disclosing the control's text.
    Result := True;
  end;
end;

function IsNativeEdit(aHwnd: HWND): Boolean;
var
  lAtom: NativeUInt;
  lClassName: array[0..31] of Char;
  lLength: UINT;
begin
  lAtom := GetClassLongPtr(aHwnd, GCW_ATOM);
  if (lAtom <> 0) and (lAtom = gStandardEditAtom) and
    (GetClassLongPtr(aHwnd, GCL_HMODULE) = gUser32Module) then
  begin
    Exit(True);
  end;

  lLength := RealGetWindowClass(aHwnd, lClassName, Length(lClassName));
  if lLength = 4 then
  begin
    Result := CompareStringOrdinal(lClassName, 4, 'Edit', 4, Ord(True)) = CSTR_EQUAL;
    // The system Edit class stays registered with User32. Custom and rich
    // edit classes can be unloaded, so check their class names each time.
    if Result and (lAtom <> 0) and (GetClassLongPtr(aHwnd, GCL_HMODULE) = gUser32Module) then
    begin
      gStandardEditAtom := lAtom;
    end;
    Exit;
  end;
  case lLength of
    8: Result := CompareStringOrdinal(lClassName, 8, 'RichEdit', 8, Ord(True)) = CSTR_EQUAL;
    11: Result := MatchText(lClassName, ['RichEdit20A', 'RichEdit20W', 'RichEdit50W', 'RichEdit60W']);
  else
    Result := False;
  end;
end;

function WindowReportsPasswordChar(aHwnd: HWND): Boolean;
var
  lWindowProc: Pointer;
begin
  // Dispatch on the owning thread. The character can remain set with ES_PASSWORD clear.
  lWindowProc := Pointer(GetWindowLongPtr(aHwnd, GWLP_WNDPROC));
  Result := (lWindowProc = nil) or (CallWindowProc(lWindowProc, aHwnd, EM_GETPASSWORDCHAR, 0, 0) <> 0);
end;

function ControlWindowIsMasked(aHwnd: HWND; aControl: TControl): Boolean;
begin
  Result := (GetWindowThreadProcessId(aHwnd, nil) = GetCurrentThreadId) and
    ((((GetWindowLongPtr(aHwnd, GWL_STYLE) and ES_PASSWORD) <> 0) and
      ((aControl is TCustomEdit) or IsNativeEdit(aHwnd))) or WindowReportsPasswordChar(aHwnd));
end;

function CanInspectComposite(aControl: TControl; const aProperties: TMaskProperties): Boolean;
begin
  Result := (aProperties.TextValue <> nil) and (aControl is TWinControl) and not (aControl is TCustomGrid) and
    (aProperties.SingleText or not (csAcceptsControls in aControl.ControlStyle));
end;

function ReadMaskTextProperty(aControl: TControl; aProperty: TRttiProperty): string;
var
  lValue: TValue;
  lVariant: Variant;
begin
  Result := '';
  if aProperty = nil then
  begin
    Exit;
  end;
  lValue := aProperty.GetValue(aControl);
  if lValue.Kind <> tkVariant then
  begin
    Exit(lValue.AsString);
  end;
  lVariant := lValue.AsVariant;
  if VarIsStr(lVariant) then
  begin
    Result := VarToStr(lVariant);
  end;
end;

function HasMaskedCompositeChild(aParent: TWinControl; aHandle: HWND; aTextProperty: TRttiProperty): Boolean;
const
  cMaxCompositeChildren = 16;
  cMaxCompositeDepth = 2;
var
  lCount: Integer;
  lMasked: Boolean;
  lThreadId: DWORD;
  lFirstChild: HWND;
  lCompareText: Boolean;
  lParentText: string;
  lParentLength: Integer;

  function MaskedChildMatchesText(aChildHandle: HWND): Boolean;
  var
    lChildText: string;
  begin
    if GetWindowTextLength(aChildHandle) <> lParentLength then
    begin
      Exit(False);
    end;
    // Keep room to reject a longer value if the text changes between messages.
    SetLength(lChildText, lParentLength + 1);
    if GetWindowText(aChildHandle, PChar(lChildText), lParentLength + 2) <> lParentLength then
    begin
      Exit(False);
    end;
    SetLength(lChildText, lParentLength);
    Result := lChildText = lParentText;
  end;

  function InspectChildren(aParentControl: TWinControl; aChildHandle: HWND; aDepth: Integer): Boolean;
  var
    i, j: Integer;
    lChild: TControl;
    lChildWinControl: TWinControl;
    lKnownCount: Integer;
    lFirstGrandchild: HWND;
    lKnownHandles: array[0..cMaxCompositeChildren - 1] of HWND;
    lKnownHandle: HWND;
    lProperties: TMaskProperties;
  begin
    lKnownCount := 0;
    if aParentControl <> nil then
    begin
      Inc(lCount, aParentControl.ControlCount);
      if lCount > cMaxCompositeChildren then
      begin
        Exit(False);
      end;
      for i := 0 to Pred(aParentControl.ControlCount) do
      begin
        lChild := aParentControl.Controls[i];
        lChildWinControl := nil;
        lKnownHandle := 0;
        if lChild is TWinControl then
        begin
          lChildWinControl := lChild as TWinControl;
          lKnownHandle := TScannerWinControlAccess(lChildWinControl).WindowHandle;
          if lKnownHandle <> 0 then
          begin
            lKnownHandles[lKnownCount] := lKnownHandle;
            Inc(lKnownCount);
            if GetWindowThreadProcessId(lKnownHandle, nil) <> lThreadId then
            begin
              Continue;
            end;
          end;
        end;
        // After the first match, only the combined child count still matters.
        if not lMasked and (not lCompareText or
          ((lKnownHandle <> 0) and ((lChild is TCustomEdit) or IsNativeEdit(lKnownHandle)))) then
        begin
          lProperties := MaskProperties(lChild);
          lMasked := ((lProperties.HasMaskProperty and HasMaskedProperty(lChild, lProperties)) or
            ((lChild is TCustomEdit) and (TScannerEditAccess(lChild).PasswordChar <> #0)) or
            ((lKnownHandle <> 0) and (lProperties.SingleText or lCompareText) and
              ControlWindowIsMasked(lKnownHandle, lChild))) and
            (not lCompareText or MaskedChildMatchesText(lKnownHandle));
        end;
        if (aDepth < cMaxCompositeDepth) and (lChildWinControl <> nil) then
        begin
          lFirstGrandchild := 0;
          if lKnownHandle <> 0 then
          begin
            lFirstGrandchild := GetWindow(lKnownHandle, GW_CHILD);
          end;
          if ((lFirstGrandchild <> 0) or (lChildWinControl.ControlCount <> 0)) and
            not InspectChildren(lChildWinControl, lFirstGrandchild, Succ(aDepth)) then
          begin
            Exit(False);
          end;
        end;
      end;
    end;

    while aChildHandle <> 0 do
    begin
      j := 0;
      while (j < lKnownCount) and (aChildHandle <> lKnownHandles[j]) do
      begin
        Inc(j);
      end;
      if j = lKnownCount then
      begin
        Inc(lCount);
        if lCount > cMaxCompositeChildren then
        begin
          Exit(False);
        end;
        if GetWindowThreadProcessId(aChildHandle, nil) = lThreadId then
        begin
          if not lMasked then
          begin
            lMasked := IsNativeEdit(aChildHandle) and
              (((GetWindowLongPtr(aChildHandle, GWL_STYLE) and ES_PASSWORD) <> 0) or
              WindowReportsPasswordChar(aChildHandle)) and
              (not lCompareText or MaskedChildMatchesText(aChildHandle));
          end;
          if aDepth < cMaxCompositeDepth then
          begin
            lFirstGrandchild := GetWindow(aChildHandle, GW_CHILD);
            if (lFirstGrandchild <> 0) and not InspectChildren(nil, lFirstGrandchild, Succ(aDepth)) then
            begin
              Exit(False);
            end;
          end;
        end;
      end;
      aChildHandle := GetWindow(aChildHandle, GW_HWNDNEXT);
    end;
    Result := True;
  end;

begin
  lThreadId := GetCurrentThreadId;
  if GetWindowThreadProcessId(aHandle, nil) <> lThreadId then
  begin
    Exit(False);
  end;
  lFirstChild := GetWindow(aHandle, GW_CHILD);
  if lFirstChild = 0 then
  begin
    Exit(False);
  end;
  lCompareText := csAcceptsControls in aParent.ControlStyle;
  lParentLength := 0;
  if lCompareText then
  begin
    try
      lParentText := ReadMaskTextProperty(aParent, aTextProperty);
    except
      // A failing getter cannot establish a match.
      Exit(False);
    end;
    lParentLength := Length(lParentText);
    if lParentLength = 0 then
    begin
      Exit(False);
    end;
  end;

  lCount := 0;
  lMasked := False;
  Result := InspectChildren(aParent, lFirstChild, 1) and lMasked;
end;

class function TAccessibilityEditProtectionCore.CanReadMaskedText(aAllowMasked: Boolean): Boolean;
begin
  Result := aAllowMasked or ProcessAllowsReadback;
end;

class function TAccessibilityEditProtectionCore.BoundaryMessageIsProtected(aControl: TControl): Boolean;
begin
  try
    Result := InplaceEditorTextIsUnavailable(aControl) or
      (not ProcessAllowsReadback and IsMasked(aControl));
  except
    // A mask getter can itself raise. Keep the original message private when the mask is unknown.
    Result := True;
  end;
end;

class function TAccessibilityEditProtectionCore.CanMask(aControl: TControl): Boolean;
var
  lInfo: PScannerClassInfo;
begin
  if aControl = nil then
  begin
    Exit(False);
  end;
  lInfo := GetScannerClassInfo(aControl);
  if scfIsCustomEdit in lInfo.Flags then
  begin
    Exit(True);
  end;
  EnsureMaskPropertiesLoaded(aControl, lInfo);
  if not lInfo.CanMaskStatic then
  begin
    Exit(False);
  end;
  Result := lInfo.MaskProps.HasMaskProperty or
    (lInfo.MaskProps.SingleText and (scfIsWinControl in lInfo.Flags)) or
    CanInspectComposite(aControl, lInfo.MaskProps);
end;

var
  gInplaceEditorTextPolicy: TAccessibilityInplaceEditorTextPolicy;
  gInplaceEditorLoadedText: TAccessibilityInplaceEditorLoadPolicy;

function InplaceEditorTextState(aControl: TControl; aCheckPassword: Boolean): TAccessibilityInplaceEditorTextState;
begin
  if Assigned(gInplaceEditorTextPolicy) and (aControl is TInplaceEdit) then
  begin
    Exit(gInplaceEditorTextPolicy(aControl as TInplaceEdit, aCheckPassword));
  end;
  Result := ietsOther;
end;

class procedure TAccessibilityEditProtectionCore.RegisterInplaceEditorTextPolicy(
  aPolicy: TAccessibilityInplaceEditorTextPolicy);
begin
  gInplaceEditorTextPolicy := aPolicy;
end;

class procedure TAccessibilityEditProtectionCore.RegisterInplaceEditorLoadedText(
  aPolicy: TAccessibilityInplaceEditorLoadPolicy);
begin
  gInplaceEditorLoadedText := aPolicy;
end;

class function TAccessibilityEditProtectionCore.InplaceEditorLoadedText(
  aEditor: TInplaceEdit): TAccessibilityInplaceEditorTextState;
begin
  if Assigned(gInplaceEditorLoadedText) then
  begin
    Exit(gInplaceEditorLoadedText(aEditor));
  end;
  Result := ietsUnavailable;
end;

class function TAccessibilityEditProtectionCore.InplaceEditorTextIsUnavailable(aControl: TControl): Boolean;
begin
  Result := InplaceEditorTextState(aControl, False) = ietsUnavailable;
end;

class function TAccessibilityEditProtectionCore.IsMasked(aControl: TControl): Boolean;
begin
  Result := (InplaceEditorTextState(aControl, True) in [ietsUnavailable, ietsMasked]) or
    IsMaskedWithoutGridContext(aControl);
end;

class function TAccessibilityEditProtectionCore.IsMaskedWithoutGridContext(aControl: TControl): Boolean;
var
  lHandle: HWND;
  lInfo: PScannerClassInfo;
begin
  if aControl = nil then
  begin
    Exit(False);
  end;
  lInfo := GetScannerClassInfo(aControl);
  if (scfIsExactEdit in lInfo.Flags) or (scfIsExactMemo in lInfo.Flags) then
  begin
    if TScannerEditAccess(aControl).PasswordChar <> #0 then
    begin
      Exit(True);
    end;
    lHandle := TScannerWinControlAccess(aControl).WindowHandle;
    if lHandle = 0 then
    begin
      Exit(False);
    end;
    if (GetWindowLongPtr(lHandle, GWL_STYLE) and ES_PASSWORD) <> 0 then
    begin
      Exit(True);
    end;
    if TScannerWinControlAccess(aControl).DefWndProc <> nil then
    begin
      Exit(CallWindowProc(TScannerWinControlAccess(aControl).DefWndProc, lHandle, EM_GETPASSWORDCHAR, 0, 0) <> 0);
    end;
    Exit(ControlWindowIsMasked(lHandle, aControl));
  end;
  EnsureMaskPropertiesLoaded(aControl, lInfo);
  if not lInfo.CanMaskStatic then
  begin
    Exit(False);
  end;
  if (lInfo.MaskProps.HasMaskProperty and HasMaskedProperty(aControl, lInfo.MaskProps)) or
    ((scfIsCustomEdit in lInfo.Flags) and (TScannerEditAccess(aControl).PasswordChar <> #0)) then
  begin
    Exit(True);
  end;
  if (not lInfo.MaskProps.SingleText) and (lInfo.MaskProps.TextValue = nil) then
  begin
    Exit(False);
  end;
  lHandle := AllocatedControlHandle(aControl);
  if lHandle = 0 then
  begin
    Exit(False);
  end;
  if (scfIsCustomCombo in lInfo.Flags) and CanInspectComposite(aControl, lInfo.MaskProps) then
  begin
    // Most masked combos carry the password state on their native edit.
    Exit(HasMaskedCompositeChild(TWinControl(aControl), lHandle, lInfo.MaskProps.TextValue) or
      (lInfo.MaskProps.SingleText and ControlWindowIsMasked(lHandle, aControl)));
  end;
  if lInfo.MaskProps.SingleText and ControlWindowIsMasked(lHandle, aControl) then
  begin
    Exit(True);
  end;
  Result := CanInspectComposite(aControl, lInfo.MaskProps) and
    HasMaskedCompositeChild(TWinControl(aControl), lHandle, lInfo.MaskProps.TextValue);
end;

class function TAccessibilityEditProtectionCore.MustCheckStoredName(aControl: TControl): Boolean;
begin
  Result := not gExposeMaskedText and CanMask(aControl);
end;

class function TAccessibilityEditProtectionCore.ReadEditText(aControl: TControl): string;
var
  lBuffer: array[0..63] of Char;
  lDefWndProc: Pointer;
  lHandle: HWND;
  lLength: Integer;
begin
  // Stock edits can return short text without a separate WM_GETTEXTLENGTH call or VCL hook traversal.
  if aControl.ClassType = TEdit then
  begin
    lHandle := TScannerWinControlAccess(aControl).WindowHandle;
    if lHandle <> 0 then
    begin
      lDefWndProc := TScannerWinControlAccess(aControl).DefWndProc;
      if lDefWndProc <> nil then
      begin
        lLength := Integer(CallWindowProc(lDefWndProc, lHandle, WM_GETTEXT, Length(lBuffer), LPARAM(@lBuffer[0])));
      end else begin
        lLength := aControl.GetTextBuf(lBuffer, Length(lBuffer));
      end;
      if (lLength >= 0) and (lLength < High(lBuffer) - 1) then
      begin
        SetString(Result, PChar(@lBuffer[0]), lLength);
        Exit;
      end;
    end;
  end;
  Result := TScannerControlAccess(aControl).Text;
end;

class function TAccessibilityEditProtectionCore.ReadMaskedEditText(aControl: TControl): string;
begin
  if (aControl = nil) or InplaceEditorTextIsUnavailable(aControl) then
  begin
    Exit('');
  end;
  if (aControl is TCustomEdit) or (aControl is TCustomComboBox) then
  begin
    Exit(ReadEditText(aControl));
  end;
  Result := ReadMaskTextProperty(aControl, MaskProperties(aControl).TextValue);
end;


class function TAccessibilityEditProtectionCore.ProcessAllowsReadback: Boolean;
begin
  Result := gExposeMaskedText;
end;

function RemoveHintTextAlias(aControl: TControl; const aHint: string): string;
var
  lValue: string;
begin
  if aHint = '' then
  begin
    Exit('');
  end;

  // Application instructions still belong in HelpText. A hint echoing the edit does not.
  try
    lValue := TAccessibilityText.Clean(TAccessibilityEditProtectionCore.ReadMaskedEditText(aControl));
  except
    // If the control cannot supply its protected value, the candidate text cannot be proven safe.
    Exit('');
  end;
  if (lValue <> '') and (Pos(lValue, aHint) > 0) then
  begin
    Exit('');
  end;
  Result := aHint;
end;

class function TAccessibilityEditProtectionCore.ProtectText(aControl: TControl; const aText: string;
  aRedact, aAllowSafeText: Boolean): string;
begin
  if (aText = '') or InplaceEditorTextIsUnavailable(aControl) then
  begin
    Exit('');
  end;
  if not aRedact then
  begin
    Exit(aText);
  end;
  Result := '';
  if aAllowSafeText then
  begin
    Result := RemoveHintTextAlias(aControl, aText);
  end;
end;

class function TAccessibilityEditProtectionCore.SafeHint(aControl: TControl; const aHint: string): string;
begin
  Result := ProtectText(aControl, aHint, (aHint <> '') and not gExposeMaskedText and IsMasked(aControl), True);
end;

constructor TScanEditNameNotifications.Create(aOwner: TComponent);
begin
  inherited Create(aOwner);
  fControls := THashSet<Pointer>.Create;
end;

destructor TScanEditNameNotifications.Destroy;
begin
  inherited Destroy;
  fControls.Free;
end;

procedure TScanEditNameNotifications.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent is TControl) then
  begin
    fControls.Remove(Pointer(aComponent));
  end;
end;

function TScanEditNameNotifications.HasCapacity: Boolean;
const
  cMaxWatchedControls = 32;
begin
  // VCL scans a component's notification list when it adds or removes an entry.
  Result := fControls.Count < cMaxWatchedControls;
end;

procedure TScanEditNameNotifications.Watch(aControl: TControl);
begin
  if not (csDestroying in aControl.ComponentState) and fControls.Add(Pointer(aControl)) then
  begin
    aControl.FreeNotification(Self);
  end;
end;

function TScanEditNameNotifications.IsLive(aControl: TControl): Boolean;
begin
  Result := fControls.Contains(Pointer(aControl)) and not (csDestroying in aControl.ComponentState);
end;

function TScanEditNameNotifications.MayExposeName(aControl: TControl): Boolean;
begin
  Result := IsLive(aControl) and not TAccessibilityEditProtectionCore.IsMasked(aControl);
end;

function TScanEditNameNotifications.SafeHelpText(aControl: TControl; const aHelpText: string): string;
begin
  Result := '';
  if fControls.Contains(Pointer(aControl)) and not (csDestroying in aControl.ComponentState) then
  begin
    Result := TAccessibilityEditProtectionCore.SafeHint(aControl, aHelpText);
  end;
end;

constructor TScanEditNames.Create;
begin
  inherited Create;
  fNotifications := TScanEditNameNotifications.Create(nil);
end;

destructor TScanEditNames.Destroy;
begin
  fNotifications.Free;
  inherited Destroy;
end;

function TScanEditNames.HasCapacity: Boolean;
begin
  Result := fNotifications.HasCapacity;
end;

function TScanEditNames.IsLive(aControl: TControl): Boolean;
begin
  Result := fNotifications.IsLive(aControl);
end;

procedure TScanEditNames.Watch(aControl: TControl);
begin
  fNotifications.Watch(aControl);
end;

function TScanEditNames.MayExposeName(aControl: TControl): Boolean;
begin
  Result := fNotifications.MayExposeName(aControl);
end;

function TScanEditNames.SafeHelpText(aControl: TControl; const aHelpText: string): string;
begin
  Result := fNotifications.SafeHelpText(aControl, aHelpText);
end;


procedure ClearScannerClassInfoTable;
begin
  ClearClassInfoTable;
end;

function MaskRttiContext: TRttiContext;
begin
  Result := gMaskRtti;
end;

initialization
  gExposeMaskedText := ReadMaskedTextOption;
  gUser32Module := GetModuleHandle('user32.dll');
  gMaskRtti := TRttiContext.Create;

finalization
  ClearClassInfoTable;
  gMaskRtti.Free;

end.
