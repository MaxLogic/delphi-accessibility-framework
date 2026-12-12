unit MaxLogic.Accessibility.VclListMemoProviders;

interface

uses
  System.Classes, System.Generics.Collections,
  Winapi.ActiveX, Winapi.Windows,
  Vcl.CheckLst, Vcl.ComCtrls, Vcl.Controls, Vcl.StdCtrls,
  MaxLogic.Accessibility.ProviderCore, MaxLogic.Accessibility.UIAutomationCore,
  MaxLogic.Accessibility.VclControlProvider;

function CreateMemoProvider(aMemo: TCustomMemo; aRuntimeId: Integer; const aName: string; const aHelpText: string;
  const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
function CreateListBoxProvider(aListBox: TCustomListBox; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
function CreateStatusBarProvider(aStatusBar: TCustomStatusBar; const aRuntimeId: array of Integer;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
function StatusBarAccessibleText(aStatusBar: TCustomStatusBar): string;

implementation

uses
  System.Diagnostics, System.Math, System.SysUtils, System.Types, System.Variants,
  Winapi.CommCtrl, Winapi.Messages, Winapi.RichEdit,
  Vcl.Forms, Vcl.Graphics,
  MaxLogic.Accessibility.Diagnostics, MaxLogic.Accessibility.Scanner, MaxLogic.Accessibility.Text,
  MaxLogic.Accessibility.VclHelpers;

type
  TAccessibilityListBoxAccess = class(TCustomListBox);
  TAccessibilityVclCheckListAccess = class(TCustomCheckListBox);
  TAccessibilityVclControlAccess = class(TControl);
  TAccessibilityVclWinControlAccess = class(TWinControl);

  TAccessibilityMemoProvider = class;
  TAccessibilityListBoxProvider = class;

  TAccessibilityMemoLineProvider = class(TAccessibilityProviderNode)
  private
    fLine: Integer;
    fMemo: TCustomMemo;
  protected
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
  public
    constructor Create(aMemo: TCustomMemo; aLine: Integer; const aRuntimeId: array of Integer;
      const aApi: IAccessibilityUiaApi);
  end;

  IAccessibilityListBoxItemTextCache = interface
    ['{7B41092B-4819-4556-B41E-E5E6C40B6E4E}']
    procedure RefreshTextCache(const aRawText: string; const aCleanText: string);
  end;

  TAccessibilityMemoProvider = class(TAccessibilityVclControlProvider, IRawElementProviderFragmentRoot)
  private
    fLineIndexes: TList<Integer>;
    fLines: TDictionary<Integer, IAccessibilityProviderNode>;
    fLinesToRemove: TList<Integer>;
    fMemo: TCustomMemo;
    fPreparedClientHeight: Integer;
    fPreparedClientWidth: Integer;
    fPreparedFirstVisibleLine: Integer;
    fPreparedHandle: HWND;
    fPreparedLineCount: Integer;
    fPreparedValid: Boolean;
    fProviderRuntimeId: Integer;
    fUiaApi: IAccessibilityUiaApi;
    function ChildrenPreparationIsCurrent: Boolean;
    procedure AddLineProvider(aLine: Integer; const aProvider: IAccessibilityProviderNode);
    function EnsureLineProvider(aLine: Integer): IAccessibilityProviderNode;
    function EnsurePreparedLineProvider(aLine: Integer): IAccessibilityProviderNode;
    function LineProvider(aLine: Integer): IAccessibilityProviderNode;
    procedure MaterializeVisibleLines(aFirstVisibleLine: Integer; aLastVisibleLine: Integer; aMetricsEnabled: Boolean;
      out aLineProbeCount: Integer; out aCreatedCount: Integer);
    procedure PruneLineProviders(aFirstVisibleLine: Integer; aLastVisibleLine: Integer);
    procedure RemoveLineProvider(aLine: Integer; const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
    procedure RememberChildrenPreparation(aLineCount: Integer; aFirstVisibleLine: Integer);
    function TryGetVisibleLineRange(aLineCount: Integer; out aFirstVisibleLine: Integer;
      out aLastVisibleLine: Integer): Boolean;
  protected
    function CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean; override;
    procedure PrepareChildrenForNavigation; override;
  public
    constructor Create(aMemo: TCustomMemo; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    destructor Destroy; override;
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment):
      HResult; stdcall;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; stdcall;
  end;

  TAccessibilityListBoxItemProvider = class(TAccessibilityProviderNode, IAccessibilityListBoxItemTextCache,
    ISelectionItemProvider)
  private
    fCachedCleanText: string;
    fCachedRawText: string;
    fIndex: Integer;
    fListBox: TCustomListBox;
    fOwner: TAccessibilityListBoxProvider;
    fTextCacheValid: Boolean;
    function CurrentText: string;
    function IsVisibleItem: Boolean;
    function SelectCore: HResult;
  protected
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
  public
    constructor Create(aOwner: TAccessibilityListBoxProvider; aListBox: TCustomListBox; aIndex: Integer;
      const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi; const aRawText: string;
      const aCleanText: string);
    function AddToSelection: HResult; stdcall;
    function Get_IsSelected(out aRetVal: BOOL): HResult; stdcall;
    function Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult; stdcall;
    procedure RefreshTextCache(const aRawText: string; const aCleanText: string);
    function RemoveFromSelection: HResult; stdcall;
    function Select: HResult; stdcall;
  end;

  TAccessibilityCheckListItemProvider = class(TAccessibilityListBoxItemProvider, IToggleProvider)
  private
    fRevision: Integer;
    function CheckList: TCustomCheckListBox;
    function CanToggle(aList: TCustomCheckListBox): Boolean;
  protected
    function BoundaryMessageIsProtected: Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
  public
    constructor Create(aOwner: TAccessibilityListBoxProvider; aIndex: Integer; const aRawText, aCleanText: string);
    function Get_ToggleState(out aRetVal: ToggleState): HResult; stdcall;
    function IsDisconnected: Boolean; override;
    function Toggle: HResult; stdcall;
  end;

  TAccessibilityListBoxProvider = class(TAccessibilityVclControlProvider, IRawElementProviderFragmentRoot,
    ISelectionProvider, IAccessibilityListBoxSelectionTracker, IAccessibilityCheckListStatePublisher)
  private
    fCheckListMutationDepth: Integer;
    fCheckListRevision: Integer;
    fCheckListWindow: HWND;
    fItemIndexes: TList<Integer>;
    fItems: TDictionary<Integer, IAccessibilityProviderNode>;
    fItemRawTexts: TDictionary<Integer, string>;
    fListBox: TCustomListBox;
    fPreparedCheckListRevision: Integer;
    fPreparedClientHeight: Integer;
    fPreparedClientWidth: Integer;
    fPreparedFirstVisibleIndex: Integer;
    fPreparedFocusedIndex: Integer;
    fPreparedHandle: HWND;
    fPreparedItemCount: Integer;
    fPreparedItemHeight: Integer;
    fPreparedLastVisibleIndex: Integer;
    fPreparedTopIndex: Integer;
    fPreparedValid: Boolean;
    fProviderRuntimeId: Integer;
    fSelectionDirty: Boolean;
    fSelectionTracking: Boolean;
    fSelectedIndexes: THashSet<Integer>;
    fSelectedIndexesValid: Boolean;
    fUiaApi: IAccessibilityUiaApi;
    procedure AddItemProvider(aIndex: Integer; const aRawText: string;
      const aProvider: IAccessibilityProviderNode);
    function ChildrenPreparationIsCurrent: Boolean;
    function CreateMultiSelection(out aItemProbeCount: Integer; out aProviderCount: Integer): PSafeArray;
    function CreateSelectionArrayForSelectedIndexes(const aSelectedIndexes: TArray<Integer>;
      out aProviderCount: Integer): PSafeArray;
    function CreateSingleSelection(out aItemProbeCount: Integer; out aProviderCount: Integer): PSafeArray;
    procedure DetachCheckListWindow;
    function EnsureCheckListWindow: Boolean;
    function EnsureItemProvider(aIndex: Integer): IAccessibilityProviderNode;
    procedure ItemSelectionChanged(aIndex: Integer; aSelected: Boolean);
    function ItemProvider(aIndex: Integer): IAccessibilityProviderNode;
    function ListBoxOwnsFocus: Boolean;
    procedure PruneItemProviders(aFirstVisibleIndex: Integer; aLastVisibleIndex: Integer; aFocusedIndex: Integer);
    procedure ReconcilePreparedRetention(aFocusedIndex: Integer);
    function RefreshSelectedIndexes: Boolean;
    procedure RememberChildrenPreparation(aFirstVisibleIndex: Integer; aLastVisibleIndex: Integer);
    procedure RememberSelectedIndexes(const aSelectedIndexes: TArray<Integer>);
    procedure RemoveItemProvider(aIndex: Integer; const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
    procedure RemoveItemProviderChildren(const aRemovalFlags: TArray<Boolean>; aRemovedCount: Integer);
    procedure RemoveItemProviderAt(aItemPosition: Integer; aIndex: Integer;
      const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
    function ShouldRetainItemProvider(aIndex: Integer; const aProvider: IAccessibilityProviderNode;
      aItemCount: Integer; aFirstVisibleIndex: Integer; aLastVisibleIndex: Integer;
      aFocusedIndex: Integer): Boolean;
    function TryGetVisibleItemRange(out aFirstVisibleIndex: Integer; out aLastVisibleIndex: Integer): Boolean;
    function TryGetPreparedItemRect(aIndex: Integer; out aItemRect: TRect): Boolean;
  protected
    function CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean; override;
    function DoGetPatternProvider(aPatternId: PATTERNID): IUnknown; override;
    procedure PrepareChildrenForNavigation; override;
    procedure PrepareForOwnerDisconnect; override;
  public
    constructor Create(aListBox: TCustomListBox; aRuntimeId: Integer; const aName: string; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    destructor Destroy; override;
    function ElementProviderFromPoint(aX: Double; aY: Double; out aRetVal: IRawElementProviderFragment):
      HResult; stdcall;
    function GetFocus(out aRetVal: IRawElementProviderFragment): HResult; stdcall;
    function Get_CanSelectMultiple(out aRetVal: BOOL): HResult; stdcall;
    function Get_IsSelectionRequired(out aRetVal: BOOL): HResult; stdcall;
    function GetSelection(out aRetVal: PSafeArray): HResult; stdcall;
    procedure SelectionMayHaveChanged;
    procedure StartSelectionTracking;
    procedure PublishCheckStateChange(aIndex: Integer; aOldState, aNewState: ToggleState);
  end;

  TAccessibilityStatusBarProvider = class(TAccessibilityVclOwnedProvider, IAccessibilityVclControlProviderInfo)
  private
    fHelpText: string;
    fLiveHelpText: Boolean;
    fStatusBar: TCustomStatusBar;
  protected
    function DoGetBoundingRectangle(out aValue: UiaRect): Boolean; override;
    function DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant): Boolean; override;
    procedure PrepareForOwnerDisconnect; override;
  public
    constructor Create(aStatusBar: TCustomStatusBar; const aRuntimeId: array of Integer; const aHelpText: string;
      const aApi: IAccessibilityUiaApi);
    function Control: TControl;
  end;

function PointFromMessageResult(aValue: LRESULT): TPoint;
var
  lRawValue: Int64;
  lSignedValue: Int64;
  lX: Integer;
  lY: Integer;
begin
  lSignedValue := Int64(aValue); //PALOFF WARN63 explicit LPARAM sign normalization
  lRawValue := lSignedValue and $00000000FFFFFFFF;
  lX := Integer(lRawValue and $FFFF); //PALOFF explicit reviewed low-word extraction
  if lX > High(Smallint) then
  begin
    Dec(lX, $10000);
  end;

  lY := Integer((lRawValue shr 16) and $FFFF); //PALOFF explicit reviewed high-word extraction
  if lY > High(Smallint) then
  begin
    Dec(lY, $10000);
  end;

  Result := Point(lX, lY);
end;

function TextLineHeight(aControl: TCustomMemo): Integer;
var
  lDc: HDC;
  lFont: HFONT;
  lFontResult: LRESULT;
  lMetrics: TTextMetric;
  lOldFont: HGDIOBJ;
begin
  Result := 16;
  if aControl = nil then
  begin
    Exit;
  end;

  lDc := GetDC(aControl.Handle);
  lOldFont := 0;
  try
    lFontResult := SendMessage(aControl.Handle, WM_GETFONT, 0, 0);
    lFont := HFONT(lFontResult);
    if lFont <> 0 then
    begin
      lOldFont := SelectObject(lDc, lFont);
    end;
    if GetTextMetrics(lDc, lMetrics) then
    begin
      Result := Max(1, lMetrics.tmHeight + lMetrics.tmExternalLeading);
    end;
  finally
    if lOldFont <> 0 then
    begin
      SelectObject(lDc, lOldFont);
    end;
    ReleaseDC(aControl.Handle, lDc);
  end;
end;

function MemoLineExists(aMemo: TCustomMemo; aLine: Integer): Boolean;
begin
  Result := False;
  if (aMemo = nil) or not aMemo.HandleAllocated or (aLine < 0) then
  begin
    Exit;
  end;

  Result := aMemo.Perform(EM_LINEINDEX, aLine, 0) >= 0;
end;

function MemoLineCount(aMemo: TCustomMemo): Integer;
var
  lLineCountResult: LRESULT;
begin
  Result := 0;
  if (aMemo = nil) or not aMemo.HandleAllocated then
  begin
    Exit;
  end;

  lLineCountResult := aMemo.Perform(EM_GETLINECOUNT, 0, 0);
  if lLineCountResult > 0 then
  begin
    Result := Integer(lLineCountResult);
  end;
end;

function MemoLineText(aMemo: TCustomMemo; aLine: Integer): string;
const
  cMaxMemoGetLineLength = High(Word);
var
  lCharIndex: LRESULT;
  lCopiedLength: LRESULT;
  lLineBuffer: string;
  lLineLength: LRESULT;
begin
  Result := '';
  if (aMemo = nil) or not aMemo.HandleAllocated or (aLine < 0) then
  begin
    Exit;
  end;

  lCharIndex := aMemo.Perform(EM_LINEINDEX, aLine, 0);
  if lCharIndex < 0 then
  begin
    Exit;
  end;

  lLineLength := aMemo.Perform(EM_LINELENGTH, lCharIndex, 0);
  if lLineLength <= 0 then
  begin
    Exit;
  end;

  if lLineLength > cMaxMemoGetLineLength then
  begin
    Result := TAccessibilityText.Clean(Copy(aMemo.Text, Integer(lCharIndex) + 1, Integer(lLineLength)));
    Exit;
  end;

  SetLength(lLineBuffer, Integer(lLineLength));
  PWord(PChar(lLineBuffer))^ := Word(lLineLength); //PALOFF WARN52 Win32 edit-buffer contract
  lCopiedLength := aMemo.Perform(EM_GETLINE, aLine, LPARAM(PChar(lLineBuffer)));
  if lCopiedLength <= 0 then
  begin
    Exit;
  end;

  if lCopiedLength > lLineLength then
  begin
    lCopiedLength := lLineLength;
  end;
  if lCopiedLength < lLineLength then
  begin
    SetLength(lLineBuffer, Integer(lCopiedLength));
  end;
  Result := TAccessibilityText.Clean(lLineBuffer);
end;

function MemoHostsRichEdit(aMemo: TCustomMemo): Boolean;
const
  cRichEditClassNames: array[0..4] of string = (RICHEDIT_CLASS10A, RICHEDIT_CLASSA, RICHEDIT_CLASSW, MSFTEDIT_CLASS,
    'RichEdit60W');
  cSystemEditClassName = 'Edit';
var
  lClassBuffer: array[0..63] of Char;
  lClassInfo: TWndClass;
  lClassLength: UINT;
  lClassName: string;
  lDefWndProc: Pointer;
  lRichEditClassName: string;
begin
  if aMemo is TCustomRichEdit then
  begin
    Exit(True);
  end;
  if (aMemo = nil) or not aMemo.HandleAllocated then
  begin
    Exit(False);
  end;

  // A window created from a rich edit class reports that class. A VCL memo over the system edit reports Edit.
  lClassLength := RealGetWindowClass(aMemo.Handle, lClassBuffer, Length(lClassBuffer));
  SetString(lClassName, lClassBuffer, lClassLength);
  if SameText(lClassName, cSystemEditClassName) then
  begin
    Exit(False);
  end;
  for lRichEditClassName in cRichEditClassNames do
  begin
    if SameText(lClassName, lRichEditClassName) then
    begin
      Exit(True);
    end;
  end;

  // VCL registers its own class name over the subclassed one (CreateSubClass) and keeps that class's window
  // procedure as DefWndProc, so a rich edit base class shows as the procedure of a registered rich edit class.
  lDefWndProc := TAccessibilityVclWinControlAccess(aMemo).DefWndProc;
  if lDefWndProc <> nil then
  begin
    for lRichEditClassName in cRichEditClassNames do
    begin
      if GetClassInfo(HInstance, PChar(lRichEditClassName), lClassInfo) and (lClassInfo.lpfnWndProc = lDefWndProc) then
      begin
        Exit(True);
      end;
    end;
  end;
  Result := False;
end;

function MemoLineIndexAtPoint(aMemo: TCustomMemo; const aClientPoint: TPoint): Integer;
var
  lCharIndex: LRESULT;
  lCharIndexParam: WPARAM;
  lPoint: TPointL;
  lRawCharIndex: Int64;
  lSignedCharIndex: Int64;
begin
  Result := -1;
  if (aMemo = nil) or not PtInRect(Rect(0, 0, aMemo.ClientWidth, aMemo.ClientHeight), aClientPoint) then
  begin
    Exit;
  end;

  if MemoHostsRichEdit(aMemo) then
  begin
    // Rich edit reads lParam as a POINTL pointer and returns the whole character index, which
    // EM_EXLINEFROMCHAR takes in lParam (EM_LINEFROMCHAR stops at 64K characters on rich edit).
    lPoint.x := aClientPoint.X;
    lPoint.y := aClientPoint.Y;
    lCharIndex := aMemo.Perform(EM_CHARFROMPOS, 0, LPARAM(@lPoint));
    if lCharIndex < 0 then
    begin
      Exit;
    end;

    Result := aMemo.Perform(EM_EXLINEFROMCHAR, 0, lCharIndex);
  end else begin
    lCharIndex := aMemo.Perform(EM_CHARFROMPOS, 0, MakeLong(aClientPoint.X, aClientPoint.Y));
    if lCharIndex < 0 then
    begin
      Exit;
    end;

    lSignedCharIndex := Int64(lCharIndex); //PALOFF WARN63 explicit WPARAM sign normalization
    lRawCharIndex := lSignedCharIndex and $00000000FFFFFFFF;
    lCharIndexParam := WPARAM(lRawCharIndex and $FFFF); //PALOFF explicit reviewed Win32 word packing
    Result := aMemo.Perform(EM_LINEFROMCHAR, lCharIndexParam, 0);
  end;
  if Result < 0 then
  begin
    Result := -1;
  end;
end;

function MemoLineBounds(aMemo: TCustomMemo; aLine: Integer; out aRect: TRect): Boolean;
var
  lCharIndex: LRESULT;
  lLinePoint: TPoint;
  lRichEditPoint: TPointL;
begin
  aRect := TRect.Empty;
  Result := False;
  if (aMemo = nil) or (aLine < 0) or not ControlIsInActiveVisibleTree(aMemo) then
  begin
    Exit;
  end;

  lCharIndex := aMemo.Perform(EM_LINEINDEX, aLine, 0);
  if lCharIndex < 0 then
  begin
    Exit;
  end;

  if MemoHostsRichEdit(aMemo) then
  begin
    // Rich edit writes the position into the POINTL that wParam points to.
    lRichEditPoint := Default(TPointL);
    aMemo.Perform(EM_POSFROMCHAR, WPARAM(@lRichEditPoint), lCharIndex);
    lLinePoint := Point(lRichEditPoint.x, lRichEditPoint.y);
  end else begin
    lLinePoint := PointFromMessageResult(aMemo.Perform(EM_POSFROMCHAR, lCharIndex, 0));
  end;
  aRect := Rect(0, lLinePoint.Y, aMemo.ClientWidth, lLinePoint.Y + TextLineHeight(aMemo));
  Result := (aRect.Width > 0) and (aRect.Height > 0);
end;

function CleanListBoxItemText(const aRawText: string): string;
begin
  TAccessibilityDiagnostics.RecordListBoxItemTextProbe;
  Result := TAccessibilityText.Clean(aRawText);
end;

function ListBoxItemText(aListBox: TCustomListBox; aIndex: Integer): string;
begin
  Result := '';
  if (aListBox <> nil) and (aIndex >= 0) and (aIndex < aListBox.Items.Count) then
  begin
    Result := CleanListBoxItemText(aListBox.Items[aIndex]);
  end;
end;

function ListBoxRawItemText(aListBox: TCustomListBox; aIndex: Integer): string;
begin
  Result := '';
  if (aListBox <> nil) and (aIndex >= 0) and (aIndex < aListBox.Items.Count) then
  begin
    Result := aListBox.Items[aIndex];
  end;
end;

function ListBoxItemRectIsVisible(aListBox: TCustomListBox; const aItemRect: TRect): Boolean;
begin
  Result := (aListBox <> nil) and (aItemRect.Width > 0) and (aItemRect.Height > 0) and
    aItemRect.IntersectsWith(Rect(0, 0, aListBox.ClientWidth, aListBox.ClientHeight));
end;

function ListBoxItemIndexExists(aListBox: TCustomListBox; aIndex: Integer): Boolean;
begin
  Result := (aListBox <> nil) and (aIndex >= 0) and (aIndex < aListBox.Items.Count);
end;

function ListBoxWindowItemHeight(aListBox: TCustomListBox): Integer;
var
  lIndex: Integer;
  lListBox: TAccessibilityListBoxAccess;
begin
  Result := 0;
  if aListBox = nil then
  begin
    Exit;
  end;

  lListBox := TAccessibilityListBoxAccess(aListBox); //PALOFF STWA6 access class preserves runtime type
  if aListBox.HandleAllocated then
  begin
    lIndex := 0;
    if (lListBox.Style = lbOwnerDrawVariable) and (aListBox.Items.Count > 0) then
    begin
      lIndex := EnsureRange(aListBox.TopIndex, 0, Pred(aListBox.Items.Count));
    end;

    Result := Integer(aListBox.Perform(LB_GETITEMHEIGHT, lIndex, 0));
    if Result > 0 then
    begin
      Exit;
    end;

    if aListBox.Items.Count = 0 then
    begin
      Exit(0);
    end;
  end;

  Result := lListBox.ItemHeight;
end;

function ListBoxUsesUniformItemHeight(aListBox: TCustomListBox): Boolean;
begin
  Result := (aListBox <> nil) and (TAccessibilityListBoxAccess(aListBox).Style <> lbOwnerDrawVariable);
end;

function ListBoxVisibleItemRect(aListBox: TCustomListBox; aIndex: Integer; out aItemRect: TRect): Boolean;
var
  lItemHeight: Integer;
  lTop: Integer;
  lTopIndex: Integer;
begin
  aItemRect := TRect.Empty;
  Result := False;
  if (aListBox = nil) or not aListBox.HandleAllocated or not ListBoxItemIndexExists(aListBox, aIndex) then
  begin
    Exit;
  end;

  if not ControlIsInActiveVisibleTree(aListBox) then
  begin
    Exit;
  end;

  if ListBoxUsesUniformItemHeight(aListBox) then
  begin
    lItemHeight := ListBoxWindowItemHeight(aListBox);
    if (lItemHeight <= 0) or (aListBox.ClientWidth <= 0) then
    begin
      Exit;
    end;

    lTopIndex := EnsureRange(aListBox.TopIndex, 0, Pred(aListBox.Items.Count));
    lTop := (aIndex - lTopIndex) * lItemHeight;
    aItemRect := Rect(0, lTop, aListBox.ClientWidth, lTop + lItemHeight);
  end else begin
    aItemRect := aListBox.ItemRect(aIndex);
  end;

  Result := ListBoxItemRectIsVisible(aListBox, aItemRect);
end;

function ListBoxItemIsVisible(aListBox: TCustomListBox; aIndex: Integer): Boolean;
var
  lItemRect: TRect;
begin
  Result := ListBoxVisibleItemRect(aListBox, aIndex, lItemRect);
end;

function ListBoxOwnsKeyboardFocus(aListBox: TCustomListBox): Boolean;
var
  lActiveControl: TWinControl;
  lForm: TCustomForm;
begin
  Result := False;
  if aListBox = nil then
  begin
    Exit;
  end;

  if aListBox.Focused then
  begin
    Exit(True);
  end;

  lForm := GetParentForm(aListBox);
  if lForm = nil then
  begin
    Exit;
  end;

  lActiveControl := lForm.ActiveControl;
  Result := (lActiveControl = aListBox) or ((lActiveControl <> nil) and aListBox.ContainsControl(lActiveControl));
end;

function ListBoxSelectedIndexes(aListBox: TCustomListBox): TArray<Integer>;
var
  lCount: Integer;
  lReturnedCount: LRESULT;
begin
  Result := nil;
  if (aListBox = nil) or not aListBox.HandleAllocated then
  begin
    Exit;
  end;

  lCount := aListBox.SelCount;
  if lCount <= 0 then
  begin
    Exit;
  end;

  SetLength(Result, lCount);
  lReturnedCount := SendMessage(aListBox.Handle, LB_GETSELITEMS, WPARAM(lCount), LPARAM(@Result[0]));
  if lReturnedCount <= 0 then
  begin
    Result := nil;
    Exit;
  end;

  if lReturnedCount < lCount then
  begin
    SetLength(Result, Integer(lReturnedCount));
  end;
end;

function StatusBarAccessibleText(aStatusBar: TCustomStatusBar): string;
var
  i: Integer;
  lPanelText: string;
begin
  Result := '';
  if aStatusBar = nil then
  begin
    Exit;
  end;

  if aStatusBar.SimplePanel or (aStatusBar.Panels.Count = 0) then
  begin
    Exit(TAccessibilityText.Clean(aStatusBar.SimpleText));
  end;

  for i := 0 to Pred(aStatusBar.Panels.Count) do
  begin
    lPanelText := TAccessibilityText.Clean(aStatusBar.Panels[i].Text);
    if lPanelText <> '' then
    begin
      if Result <> '' then
      begin
        Result := Result + ' ';
      end;
      Result := Result + lPanelText;
    end;
  end;
end;


constructor TAccessibilityMemoLineProvider.Create(aMemo: TCustomMemo; aLine: Integer; const aRuntimeId: array of Integer;
  const aApi: IAccessibilityUiaApi);
begin
  inherited CreateNode(aRuntimeId, 0, aApi, aMemo);
  fMemo := aMemo;
  fLine := aLine;
  SetProperty(UIA_ControlTypePropertyId, UIA_TextControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, 'TMemoLine');
end;

function TAccessibilityMemoLineProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lLineRect: TRect;
  lPoint: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if IsDisconnected or not MemoLineBounds(fMemo, fLine, lLineRect) then
  begin
    Exit;
  end;

  lPoint := fMemo.ClientToScreen(lLineRect.TopLeft);
  aValue.Left := lPoint.X;
  aValue.Top := lPoint.Y;
  aValue.Width := lLineRect.Width;
  aValue.Height := lLineRect.Height;
  Result := True;
end;

function TAccessibilityMemoLineProvider.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
var
  lLineRect: TRect;
begin
  Result := True;
  case aPropertyId of
    UIA_NamePropertyId:
      if TAccessibilityEditProtection.ProcessAllowsReadback or not TAccessibilityEditProtection.IsMasked(fMemo) then
      begin
        aValue := MemoLineText(fMemo, fLine);
      end else begin
        aValue := '';
      end;
    UIA_IsOffscreenPropertyId:
      aValue := not MemoLineBounds(fMemo, fLine, lLineRect);
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

constructor TAccessibilityMemoProvider.Create(aMemo: TCustomMemo; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi);
begin
  inherited Create(aMemo, [aRuntimeId], UIA_EditControlTypeId, aName, aHelpText, aApi);
  SetMsaaChildrenAreVirtual;
  // Memos and rich edits retain their native HWND; their virtual lines stay in the semantic tree.
  fMemo := aMemo;
  fProviderRuntimeId := aRuntimeId;
  fUiaApi := aApi;
  fLineIndexes := TList<Integer>.Create;
  fLines := TDictionary<Integer, IAccessibilityProviderNode>.Create;
  fLinesToRemove := TList<Integer>.Create;
end;

destructor TAccessibilityMemoProvider.Destroy;
begin
  fLinesToRemove.Free;
  fLineIndexes.Free;
  fLines.Free;
  inherited Destroy;
end;

function TAccessibilityMemoProvider.CanUsePreparedSiblingNavigation(aChild: TAccessibilityProviderNode): Boolean;
begin
  Result := ChildrenPreparationIsCurrent and HasCurrentChildIndex(aChild);
end;

function TAccessibilityMemoProvider.ChildrenPreparationIsCurrent: Boolean;
var
  lFirstVisibleLineResult: LRESULT;
begin
  Result := False;
  if (fMemo = nil) or (not fPreparedValid) or IsDisconnected or not ControlIsInActiveVisibleTree(fMemo) then
  begin
    Exit;
  end;

  lFirstVisibleLineResult := fMemo.Perform(EM_GETFIRSTVISIBLELINE, 0, 0);
  Result := (fPreparedHandle = fMemo.Handle) and (fPreparedClientWidth = fMemo.ClientWidth) and
    (fPreparedClientHeight = fMemo.ClientHeight) and
    (fPreparedLineCount = MemoLineCount(fMemo)) and
    (fPreparedFirstVisibleLine = Integer(lFirstVisibleLineResult));
end;

procedure TAccessibilityMemoProvider.AddLineProvider(aLine: Integer;
  const aProvider: IAccessibilityProviderNode);
var
  lInsertIndex: Integer;
begin
  if fLineIndexes.BinarySearch(aLine, lInsertIndex) then
  begin
    raise EInvalidOperation.CreateFmt('Memo line provider %d already exists.', [aLine]);
  end;

  fLines.Add(aLine, aProvider);
  try
    fLineIndexes.Insert(lInsertIndex, aLine);
    try
      InsertChildNode(lInsertIndex, aProvider);
    except
      fLineIndexes.Delete(lInsertIndex);
      raise;
    end;
  except
    fLines.Remove(aLine);
    raise;
  end;
end;

function TAccessibilityMemoProvider.ElementProviderFromPoint(aX: Double; aY: Double;
  out aRetVal: IRawElementProviderFragment): HResult;
var
  lClientPoint: TPoint;
  lLine: Integer;
  lLineProvider: IAccessibilityProviderNode;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('ElementProviderFromPoint');
    aRetVal := nil;
    if IsDisconnected or (fMemo = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not fMemo.HandleAllocated or not ControlIsInActiveVisibleTree(fMemo) or
      not WindowUnderPointMatchesControl(fMemo, Point(Integer(Round(aX)), Integer(Round(aY)))) then
    begin
      Exit(S_OK);
    end;

    PrepareChildrenForNavigation;
    if IsDisconnected or not fMemo.HandleAllocated then
    begin
      Exit(S_OK);
    end;
    lClientPoint := fMemo.ScreenToClient(Point(Integer(Round(aX)), Integer(Round(aY))));
    lLine := MemoLineIndexAtPoint(fMemo, lClientPoint);
    lLineProvider := EnsureLineProvider(lLine);
    if lLineProvider <> nil then
    begin
      aRetVal := lLineProvider.FragmentProvider;
      TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA ElementProviderFromPoint', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMemoProvider.EnsureLineProvider(aLine: Integer): IAccessibilityProviderNode;
begin
  Result := nil;
  if (fMemo = nil) or (aLine < 0) or not MemoLineExists(fMemo, aLine) then
  begin
    Exit;
  end;

  Result := LineProvider(aLine);
  if Result = nil then
  begin
    Result := TAccessibilityMemoLineProvider.Create(fMemo, aLine, [fProviderRuntimeId, aLine], fUiaApi) as
      IAccessibilityProviderNode;
    AddLineProvider(aLine, Result);
  end;
end;

function TAccessibilityMemoProvider.EnsurePreparedLineProvider(aLine: Integer): IAccessibilityProviderNode;
begin
  Result := nil;
  if (fMemo = nil) or (aLine < 0) then
  begin
    Exit;
  end;

  Result := LineProvider(aLine);
  if Result = nil then
  begin
    Result := TAccessibilityMemoLineProvider.Create(fMemo, aLine, [fProviderRuntimeId, aLine], fUiaApi) as
      IAccessibilityProviderNode;
    AddLineProvider(aLine, Result);
  end;
end;

function TAccessibilityMemoProvider.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
begin
  aRetVal := nil;
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetFocus');
    if IsDisconnected or (fMemo = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetFocus', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityMemoProvider.LineProvider(aLine: Integer): IAccessibilityProviderNode;
begin
  if not fLines.TryGetValue(aLine, Result) then
  begin
    Result := nil;
  end else if Result.IsDisconnected then
  begin
    RemoveLineProvider(aLine, Result, False);
    Result := nil;
  end;
end;

procedure TAccessibilityMemoProvider.MaterializeVisibleLines(aFirstVisibleLine: Integer; aLastVisibleLine: Integer;
  aMetricsEnabled: Boolean; out aLineProbeCount: Integer; out aCreatedCount: Integer);
var
  lExistingProvider: IAccessibilityProviderNode;
  lLine: Integer;
begin
  aCreatedCount := 0;
  aLineProbeCount := 0;
  for lLine := aFirstVisibleLine to aLastVisibleLine do
  begin
    if aMetricsEnabled then
    begin
      Inc(aLineProbeCount);
      lExistingProvider := LineProvider(lLine);
      EnsurePreparedLineProvider(lLine);
      if (lExistingProvider = nil) and (LineProvider(lLine) <> nil) then
      begin
        Inc(aCreatedCount);
      end;
    end else begin
      EnsurePreparedLineProvider(lLine);
    end;
  end;
end;

procedure TAccessibilityMemoProvider.PruneLineProviders(aFirstVisibleLine: Integer; aLastVisibleLine: Integer);
var
  lLine: Integer;
  lLineProvider: IAccessibilityProviderNode;
  lPair: TPair<Integer, IAccessibilityProviderNode>;
begin
  fLinesToRemove.Clear;
  for lPair in fLines do
  begin
    if lPair.Value.IsDisconnected or (lPair.Key < aFirstVisibleLine) or (lPair.Key > aLastVisibleLine) then
    begin
      fLinesToRemove.Add(lPair.Key);
    end;
  end;

  for lLine in fLinesToRemove do
  begin
    if fLines.TryGetValue(lLine, lLineProvider) then
    begin
      RemoveLineProvider(lLine, lLineProvider, False);
    end;
  end;
end;

procedure TAccessibilityMemoProvider.RemoveLineProvider(aLine: Integer;
  const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
var
  lIndex: Integer;
begin
  if aProvider <> nil then
  begin
    RemoveChildNode(aProvider, aDisconnect);
  end;
  fLines.Remove(aLine);
  if fLineIndexes.BinarySearch(aLine, lIndex) then
  begin
    fLineIndexes.Delete(lIndex);
  end;
end;

procedure TAccessibilityMemoProvider.RememberChildrenPreparation(aLineCount: Integer; aFirstVisibleLine: Integer);
begin
  fPreparedValid := False;
  if (fMemo = nil) or IsDisconnected or not ControlIsInActiveVisibleTree(fMemo) then
  begin
    Exit;
  end;

  fPreparedHandle := fMemo.Handle;
  fPreparedClientWidth := fMemo.ClientWidth;
  fPreparedClientHeight := fMemo.ClientHeight;
  fPreparedFirstVisibleLine := aFirstVisibleLine;
  fPreparedLineCount := aLineCount;
  fPreparedValid := True;
end;

function TAccessibilityMemoProvider.TryGetVisibleLineRange(aLineCount: Integer; out aFirstVisibleLine: Integer;
  out aLastVisibleLine: Integer): Boolean;
var
  lFirstVisibleLineResult: LRESULT;
  lLastLine: Integer;
  lLineHeight: Integer;
begin
  aFirstVisibleLine := 0;
  aLastVisibleLine := -1;
  Result := aLineCount > 0;
  if not Result then
  begin
    Exit;
  end;

  lLastLine := Pred(aLineCount);
  lLineHeight := TextLineHeight(fMemo);
  lFirstVisibleLineResult := fMemo.Perform(EM_GETFIRSTVISIBLELINE, 0, 0);
  if lFirstVisibleLineResult > 0 then
  begin
    aFirstVisibleLine := Integer(lFirstVisibleLineResult);
  end;
  if aFirstVisibleLine > lLastLine then
  begin
    aFirstVisibleLine := lLastLine;
  end;
  aLastVisibleLine := Min(lLastLine, aFirstVisibleLine + Max(1, fMemo.ClientHeight div lLineHeight) + 1);
end;

procedure TAccessibilityMemoProvider.PrepareChildrenForNavigation;
var
  lCreatedCount: Integer;
  lFirstVisibleLine: Integer;
  lLineCount: Integer;
  lLineProbeCount: Integer;
  lLastVisibleLine: Integer;
  lMetricsEnabled: Boolean;
  lStopwatch: TStopwatch;
begin
  inherited PrepareChildrenForNavigation;
  if (fMemo = nil) or not fMemo.HandleAllocated or not ControlIsInActiveVisibleTree(fMemo) then
  begin
    Exit;
  end;

  if ChildrenPreparationIsCurrent then
  begin
    Exit;
  end;

  lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
  if lMetricsEnabled then
  begin
    lStopwatch := TStopwatch.StartNew;
  end;

  lLineCount := MemoLineCount(fMemo);
  if not TryGetVisibleLineRange(lLineCount, lFirstVisibleLine, lLastVisibleLine) then
  begin
    PruneLineProviders(0, -1);
    if lMetricsEnabled then
    begin
      TAccessibilityDiagnostics.RecordMemoPrepareChildren(0, 0, lStopwatch.ElapsedTicks);
    end;
    RememberChildrenPreparation(lLineCount, 0);
    Exit;
  end;

  PruneLineProviders(lFirstVisibleLine, lLastVisibleLine);
  MaterializeVisibleLines(lFirstVisibleLine, lLastVisibleLine, lMetricsEnabled, lLineProbeCount, lCreatedCount);

  if lMetricsEnabled then
  begin
    TAccessibilityDiagnostics.RecordMemoPrepareChildren(lLineProbeCount, lCreatedCount, lStopwatch.ElapsedTicks);
  end;
  RememberChildrenPreparation(lLineCount, lFirstVisibleLine);
end;

constructor TAccessibilityListBoxItemProvider.Create(aOwner: TAccessibilityListBoxProvider; aListBox: TCustomListBox;
  aIndex: Integer; const aRuntimeId: array of Integer; const aApi: IAccessibilityUiaApi; const aRawText: string;
  const aCleanText: string);
begin
  inherited CreateNode(aRuntimeId, 0, aApi, nil);
  fOwner := aOwner;
  fListBox := aListBox;
  fIndex := aIndex;
  SetProperty(UIA_ControlTypePropertyId, UIA_ListItemControlTypeId);
  SetProperty(UIA_ClassNamePropertyId, 'TListBoxItem');
  RefreshTextCache(aRawText, aCleanText);
end;

function TAccessibilityListBoxItemProvider.AddToSelection: HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('AddToSelection');
    Result := SelectCore;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA AddToSelection', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.CurrentText: string;
var
  lRawText: string;
begin
  Result := '';
  if (fListBox = nil) or not fListBox.HandleAllocated or BoundaryMessageIsProtected or
    not ListBoxItemIndexExists(fListBox, fIndex) then
  begin
    Exit;
  end;

  lRawText := ListBoxRawItemText(fListBox, fIndex);
  if fTextCacheValid and (fCachedRawText = lRawText) then
  begin
    Exit(fCachedCleanText);
  end;

  Result := CleanListBoxItemText(lRawText);
  RefreshTextCache(lRawText, Result);
end;

function TAccessibilityListBoxItemProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lItemRect: TRect;
  lPoint: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if IsDisconnected then
  begin
    Exit;
  end;

  if ((fOwner = nil) or not fOwner.TryGetPreparedItemRect(fIndex, lItemRect)) and
    not ListBoxVisibleItemRect(fListBox, fIndex, lItemRect) then
  begin
    Exit;
  end;

  lPoint := fListBox.ClientToScreen(lItemRect.TopLeft);
  aValue.Left := lPoint.X;
  aValue.Top := lPoint.Y;
  aValue.Width := lItemRect.Width;
  aValue.Height := lItemRect.Height;
  Result := True;
end;

function TAccessibilityListBoxItemProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Result := nil;
  if IsDisconnected then
  begin
    Exit;
  end;

  if aPatternId = UIA_SelectionItemPatternId then
  begin
    Exit(Self as ISelectionItemProvider);
  end;
end;

function TAccessibilityListBoxItemProvider.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
begin
  Result := True;
  case aPropertyId of
    UIA_NamePropertyId:
      aValue := CurrentText;
    UIA_HasKeyboardFocusPropertyId:
      aValue := (fListBox <> nil) and fListBox.HandleAllocated and (fListBox.ItemIndex = fIndex) and
        ListBoxOwnsKeyboardFocus(fListBox);
    UIA_IsOffscreenPropertyId:
      aValue := not IsVisibleItem;
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

constructor TAccessibilityCheckListItemProvider.Create(aOwner: TAccessibilityListBoxProvider;
  aIndex: Integer; const aRawText, aCleanText: string);
begin
  fRevision := aOwner.fCheckListRevision;
  inherited Create(aOwner, aOwner.fListBox, aIndex, [aOwner.fProviderRuntimeId, aIndex, fRevision],
    aOwner.fUiaApi, aRawText, aCleanText);
end;

function TAccessibilityCheckListItemProvider.BoundaryMessageIsProtected: Boolean;
begin
  Result := not TAccessibilityEditProtection.ProcessAllowsReadback and TAccessibilityEditProtection.IsMasked(fListBox);
end;

function TAccessibilityCheckListItemProvider.CanToggle(aList: TCustomCheckListBox): Boolean;
begin
  Result := aList.ItemEnabled[fIndex] and ControlActionIsReachable(aList);
end;

function TAccessibilityCheckListItemProvider.IsDisconnected: Boolean;
begin
  Result := inherited IsDisconnected or (fOwner.fCheckListWindow = 0) or
    (fOwner.fCheckListMutationDepth <> 0) or (fRevision <> fOwner.fCheckListRevision);
end;

function TAccessibilityCheckListItemProvider.CheckList: TCustomCheckListBox;
var
  lList: TCustomCheckListBox;
begin
  Result := nil;
  if IsDisconnected or not (fListBox is TCustomCheckListBox) or not fListBox.HandleAllocated or
    not ListBoxItemIndexExists(fListBox, fIndex) then
  begin
    Exit;
  end;

  lList := fListBox as TCustomCheckListBox;
  if not lList.Header[fIndex] then
  begin
    Result := lList;
  end;
end;

function TAccessibilityCheckListItemProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  if (aPatternId = UIA_TogglePatternId) and (CheckList <> nil) then
  begin
    Exit(Self as IToggleProvider);
  end;
  Result := inherited DoGetPatternProvider(aPatternId);
end;

function TAccessibilityCheckListItemProvider.DoGetPropertyValue(aPropertyId: PROPERTYID;
  out aValue: OleVariant): Boolean;
var
  lList: TCustomCheckListBox;
begin
  if (aPropertyId = UIA_ToggleToggleStatePropertyId) or (aPropertyId = UIA_IsEnabledPropertyId) then
  begin
    lList := CheckList;
    if lList <> nil then
    begin
      if aPropertyId = UIA_ToggleToggleStatePropertyId then
      begin
        aValue := Ord(lList.State[fIndex]);
      end else begin
        aValue := CanToggle(lList);
      end;
      Exit(True);
    end;
  end;
  Result := inherited DoGetPropertyValue(aPropertyId, aValue);
end;

function TAccessibilityCheckListItemProvider.Get_ToggleState(out aRetVal: ToggleState): HResult;
var
  lList: TCustomCheckListBox;
begin
  aRetVal := ToggleState_Off;
  try
    TAccessibilityDiagnostics.CheckProviderThread('CheckList Get_ToggleState');
    lList := CheckList;
    if lList = nil then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;
    aRetVal := ToggleState(Ord(lList.State[fIndex]));
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA CheckList Get_ToggleState', ExceptObject);
    aRetVal := ToggleState_Off;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityCheckListItemProvider.Toggle: HResult;
var
  lBefore, lAfter: TCheckBoxState;
  lList: TCustomCheckListBox;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('CheckList Toggle');
    lList := CheckList;
    if lList = nil then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;
    if not CanToggle(lList) then
    begin
      Exit(UIA_E_ELEMENTNOTENABLED);
    end;

    // VCL's private ToggleClickCheck uses this cycle before calling the virtual ClickCheck.
    // Its keyboard entry point uses ItemIndex, which would change the selection here.
    lBefore := lList.State[fIndex];
    case lBefore of
      cbChecked: lAfter := cbUnchecked;
      cbGrayed: lAfter := cbChecked;
    else
      if lList.AllowGrayed then
      begin
        lAfter := cbGrayed;
      end else begin
        lAfter := cbChecked;
      end;
    end;
    lList.State[fIndex] := lAfter;
    TAccessibilityVclCheckListAccess(lList).ClickCheck;

    // The application callback can mutate the list or undo the change.
    lList := CheckList;
    if lList <> nil then
    begin
      lAfter := lList.State[fIndex];
      if lAfter <> lBefore then
      begin
        TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(RawElementProvider, //PALOFF WARN44 notification result is non-actionable
          UIA_ToggleToggleStatePropertyId, Ord(lBefore), Ord(lAfter), fOwner.fUiaApi);
      end;
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA CheckList Toggle', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.Get_IsSelected(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelected');
    aRetVal := False;
    if IsDisconnected or (fListBox = nil) or not fListBox.HandleAllocated or
      not ListBoxItemIndexExists(fListBox, fIndex) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if fListBox.MultiSelect then
    begin
      aRetVal := fListBox.Selected[fIndex];
    end else begin
      aRetVal := fListBox.ItemIndex = fIndex;
    end;
    if fOwner <> nil then
    begin
      fOwner.ItemSelectionChanged(fIndex, aRetVal);
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_IsSelected', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.Get_SelectionContainer(out aRetVal: IRawElementProviderSimple): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_SelectionContainer');
    aRetVal := nil;
    if IsDisconnected or (fOwner = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fOwner.RawElementProvider;
    TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_SelectionContainer', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.IsVisibleItem: Boolean;
begin
  Result := ListBoxItemIsVisible(fListBox, fIndex);
end;

procedure TAccessibilityListBoxItemProvider.RefreshTextCache(const aRawText: string; const aCleanText: string);
begin
  fCachedRawText := aRawText;
  fCachedCleanText := aCleanText;
  fTextCacheValid := True;
end;

function TAccessibilityListBoxItemProvider.RemoveFromSelection: HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('RemoveFromSelection');
    if IsDisconnected or not ListBoxItemIndexExists(fListBox, fIndex) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if fListBox.MultiSelect then
    begin
      fListBox.Selected[fIndex] := False;
      if fOwner <> nil then
      begin
        fOwner.ItemSelectionChanged(fIndex, False);
      end;
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA RemoveFromSelection', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.Select: HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Select');
    Result := SelectCore;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Select', ExceptObject);
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxItemProvider.SelectCore: HResult;
begin
  if IsDisconnected or not ListBoxItemIndexExists(fListBox, fIndex) then
  begin
    Exit(UIA_E_ELEMENTNOTAVAILABLE);
  end;

  fListBox.ItemIndex := fIndex;
  if fListBox.MultiSelect then
  begin
    fListBox.Selected[fIndex] := True;
    if fOwner <> nil then
    begin
      fOwner.ItemSelectionChanged(fIndex, True);
    end;
  end;
  Result := S_OK;
end;

function CheckListWindowProc(aWindow: HWND; aMsg: UINT; aWParam: WPARAM; aLParam: LPARAM;
  aSubclassId: UINT_PTR; aRefData: DWORD_PTR): LRESULT; stdcall;
var
  lKeepAlive: IAccessibilityProviderNode;
  lOwner: TAccessibilityListBoxProvider;
begin
  case aMsg of
    WM_NCDESTROY:
      begin
        lOwner := TAccessibilityListBoxProvider(Pointer(aRefData));
        lOwner.fCheckListWindow := 0;
        Inc(lOwner.fCheckListRevision);
        RemoveWindowSubclass(aWindow, CheckListWindowProc, aSubclassId); //PALOFF WARN44 the window is being destroyed
      end;
    LB_ADDSTRING, LB_INSERTSTRING, LB_DELETESTRING, LB_RESETCONTENT, LB_SETCOUNT, LB_DIR, LB_ADDFILE:
      begin
        lOwner := TAccessibilityListBoxProvider(Pointer(aRefData));
        lKeepAlive := lOwner as IAccessibilityProviderNode;
        Inc(lOwner.fCheckListRevision);
        Inc(lOwner.fCheckListMutationDepth);
        try
          Exit(DefSubclassProc(aWindow, aMsg, aWParam, aLParam));
        finally
          Dec(lOwner.fCheckListMutationDepth);
          lKeepAlive := nil;
        end;
      end;
  end;
  Result := DefSubclassProc(aWindow, aMsg, aWParam, aLParam);
end;

procedure TAccessibilityListBoxProvider.DetachCheckListWindow;
begin
  if fCheckListWindow <> 0 then
  begin
    RemoveWindowSubclass(fCheckListWindow, CheckListWindowProc, UINT_PTR(Self)); //PALOFF WARN44 detach check-list subclass
    fCheckListWindow := 0;
  end;
end;

function TAccessibilityListBoxProvider.EnsureCheckListWindow: Boolean;
var
  lCommonControls: TInitCommonControlsEx;
  lWindow: HWND;
begin
  if not fListBox.HandleAllocated or (fCheckListMutationDepth <> 0) then
  begin
    Exit(False);
  end;

  // Install only when a checklist item fragment is requested. The subclass
  // observes structural messages and forwards native navigation untouched.
  lWindow := fListBox.Handle;
  if fCheckListWindow = lWindow then
  begin
    Exit(True);
  end;
  DetachCheckListWindow;
  lCommonControls.dwSize := SizeOf(lCommonControls);
  lCommonControls.dwICC := ICC_STANDARD_CLASSES;
  InitCommonControlsEx(lCommonControls); //PALOFF WARN44 initializes the VCL binding for window subclassing
  Result := SetWindowSubclass(lWindow, CheckListWindowProc, UINT_PTR(Self), DWORD_PTR(Self));
  if Result then
  begin
    fCheckListWindow := lWindow;
  end;
end;

constructor TAccessibilityListBoxProvider.Create(aListBox: TCustomListBox; aRuntimeId: Integer;
  const aName: string; const aHelpText: string; const aApi: IAccessibilityUiaApi);
begin
  inherited Create(aListBox, [aRuntimeId], UIA_ListControlTypeId, aName, aHelpText, aApi);
  SetMsaaChildrenAreVirtual;
  SetUseHostRawElementProvider(False);
  fItemIndexes := TList<Integer>.Create;
  fItems := TDictionary<Integer, IAccessibilityProviderNode>.Create;
  fItemRawTexts := TDictionary<Integer, string>.Create;
  fSelectedIndexes := THashSet<Integer>.Create;
  fListBox := aListBox;
  fProviderRuntimeId := aRuntimeId;
  fUiaApi := aApi;
end;

procedure TAccessibilityListBoxProvider.AddItemProvider(aIndex: Integer; const aRawText: string;
  const aProvider: IAccessibilityProviderNode);
var
  lInsertIndex: Integer;
begin
  if fItemIndexes.BinarySearch(aIndex, lInsertIndex) then
  begin
    raise EInvalidOperation.CreateFmt('Listbox item provider %d already exists.', [aIndex]);
  end;

  fItems.Add(aIndex, aProvider);
  try
    fItemRawTexts.Add(aIndex, aRawText);
    try
      fItemIndexes.Insert(lInsertIndex, aIndex);
      try
        InsertChildNode(lInsertIndex, aProvider);
      except
        fItemIndexes.Delete(lInsertIndex);
        raise;
      end;
    except
      fItemRawTexts.Remove(aIndex);
      raise;
    end;
  except
    fItems.Remove(aIndex);
    raise;
  end;
end;

function TAccessibilityListBoxProvider.CanUsePreparedSiblingNavigation(
  aChild: TAccessibilityProviderNode): Boolean;
begin
  Result := ChildrenPreparationIsCurrent;
  if not Result then
  begin
    Exit;
  end;

  if RefreshSelectedIndexes or (fPreparedFocusedIndex <> fListBox.ItemIndex) then
  begin
    ReconcilePreparedRetention(fListBox.ItemIndex);
  end;
  Result := HasCurrentChildIndex(aChild);
end;

function TAccessibilityListBoxProvider.ChildrenPreparationIsCurrent: Boolean;
begin
  Result := fPreparedValid and (fPreparedCheckListRevision = fCheckListRevision) and
    (fListBox <> nil) and fListBox.HandleAllocated and (fPreparedHandle = fListBox.Handle) and
    (fPreparedItemCount = fListBox.Items.Count) and (fPreparedTopIndex = fListBox.TopIndex) and
    (fPreparedClientWidth = fListBox.ClientWidth) and (fPreparedClientHeight = fListBox.ClientHeight);
  if Result and not ListBoxUsesUniformItemHeight(fListBox) then
  begin
    Result := fPreparedItemHeight = ListBoxWindowItemHeight(fListBox);
  end;
end;

function TAccessibilityListBoxProvider.CreateMultiSelection(out aItemProbeCount: Integer;
  out aProviderCount: Integer): PSafeArray;
var
  lFirstVisibleIndex: Integer;
  lLastVisibleIndex: Integer;
  lSelectedIndexes: TArray<Integer>;
begin
  lSelectedIndexes := ListBoxSelectedIndexes(fListBox);
  RememberSelectedIndexes(lSelectedIndexes);
  if TryGetVisibleItemRange(lFirstVisibleIndex, lLastVisibleIndex) then
  begin
    PruneItemProviders(lFirstVisibleIndex, lLastVisibleIndex, fListBox.ItemIndex);
  end else begin
    PruneItemProviders(0, -1, fListBox.ItemIndex);
  end;
  aItemProbeCount := Length(lSelectedIndexes);
  Result := CreateSelectionArrayForSelectedIndexes(lSelectedIndexes, aProviderCount);
end;

function TAccessibilityListBoxProvider.CreateSelectionArrayForSelectedIndexes(const aSelectedIndexes: TArray<Integer>;
  out aProviderCount: Integer): PSafeArray;
var
  i: Integer;
  lArray: PSafeArray;
  lData: Pointer;
  lItem: IAccessibilityProviderNode;
  lNewBounds: TSafeArrayBound;
  lUnknown: IUnknown;
begin
  aProviderCount := 0;
  if Length(aSelectedIndexes) = 0 then
  begin
    Exit(SafeArrayCreateVector(VT_UNKNOWN, 0, 0));
  end;

  Result := nil;
  lArray := SafeArrayCreateVector(VT_UNKNOWN, 0, Length(aSelectedIndexes));
  if lArray = nil then
  begin
    Exit;
  end;

  try
    lData := nil;
    if SafeArrayAccessData(lArray, lData) <> S_OK then
    begin
      Exit;
    end;
    try
      if lData = nil then
      begin
        Exit;
      end;
      for i := 0 to High(aSelectedIndexes) do
      begin
        lItem := EnsureItemProvider(aSelectedIndexes[i]);
        if lItem <> nil then
        begin
          TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(lItem);
          lUnknown := lItem.RawElementProvider as IUnknown;
          lUnknown._AddRef;
          PPointer(NativeUInt(lData) + NativeUInt(aProviderCount) * SizeOf(Pointer))^ := Pointer(lUnknown);
          Inc(aProviderCount);
        end;
      end;
    finally
      SafeArrayUnaccessData(lArray);
    end;

    if aProviderCount = 0 then
    begin
      Exit(SafeArrayCreateVector(VT_UNKNOWN, 0, 0));
    end;
    if aProviderCount < Length(aSelectedIndexes) then
    begin
      lNewBounds.lLbound := 0;
      lNewBounds.cElements := aProviderCount;
      if SafeArrayRedim(lArray, @lNewBounds) <> S_OK then
      begin
        Exit;
      end;
    end;
    Result := lArray;
    lArray := nil;
  finally
    // Release any item references already stored when provider creation fails partway through the selection.
    if lArray <> nil then
    begin
      SafeArrayDestroy(lArray);
    end;
  end;
end;

function TAccessibilityListBoxProvider.CreateSingleSelection(out aItemProbeCount: Integer;
  out aProviderCount: Integer): PSafeArray;
var
  lFirstVisibleIndex: Integer;
  lItem: IAccessibilityProviderNode;
  lLastVisibleIndex: Integer;
  lProvider: IRawElementProviderSimple;
begin
  aItemProbeCount := 1;
  aProviderCount := 0;
  lProvider := nil;
  if TryGetVisibleItemRange(lFirstVisibleIndex, lLastVisibleIndex) then
  begin
    PruneItemProviders(lFirstVisibleIndex, lLastVisibleIndex, fListBox.ItemIndex);
  end else begin
    PruneItemProviders(0, -1, fListBox.ItemIndex);
  end;
  lItem := EnsureItemProvider(fListBox.ItemIndex);
  if lItem <> nil then
  begin
    lProvider := lItem.RawElementProvider;
    aProviderCount := 1;
  end;
  Result := TAccessibilityProviderCoreInternals.CreateProviderSafeArray(lProvider);
end;

destructor TAccessibilityListBoxProvider.Destroy;
begin
  DetachCheckListWindow;
  fSelectedIndexes.Free;
  fItemIndexes.Free;
  fItems.Free;
  fItemRawTexts.Free;
  inherited Destroy;
end;

procedure TAccessibilityListBoxProvider.PrepareForOwnerDisconnect;
begin
  DetachCheckListWindow;
  inherited PrepareForOwnerDisconnect;
end;

function TAccessibilityListBoxProvider.DoGetPatternProvider(aPatternId: PATTERNID): IUnknown;
begin
  Result := inherited DoGetPatternProvider(aPatternId);
  if Result <> nil then
  begin
    Exit;
  end;

  if (aPatternId = UIA_SelectionPatternId) and not IsDisconnected then
  begin
    Exit(Self as ISelectionProvider);
  end;
end;

function TAccessibilityListBoxProvider.ElementProviderFromPoint(aX: Double; aY: Double;
  out aRetVal: IRawElementProviderFragment): HResult;
var
  lClientPoint: TPoint;
  lIndex: Integer;
  lItem: IAccessibilityProviderNode;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('ElementProviderFromPoint');
    aRetVal := nil;
    if IsDisconnected or (fListBox = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    if not ControlIsInActiveVisibleTree(fListBox) or
      not WindowUnderPointMatchesControl(fListBox, Point(Integer(Round(aX)), Integer(Round(aY)))) then
    begin
      Exit(S_OK);
    end;

    PrepareChildrenForNavigation;
    lClientPoint := fListBox.ScreenToClient(Point(Integer(Round(aX)), Integer(Round(aY))));
    lIndex := fListBox.ItemAtPos(lClientPoint, True);
    lItem := EnsureItemProvider(lIndex);
    if lItem <> nil then
    begin
      aRetVal := lItem.FragmentProvider;
      TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA ElementProviderFromPoint', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.EnsureItemProvider(aIndex: Integer): IAccessibilityProviderNode;
var
  lCachedRawText: string;
  lCache: IAccessibilityListBoxItemTextCache;
  lCleanText: string;
  lCreated: Boolean;
  lRawText: string;
begin
  Result := nil;
  if (fListBox = nil) or not fListBox.HandleAllocated or (aIndex < 0) or (aIndex >= fListBox.Items.Count) then
  begin
    Exit;
  end;

  if (fListBox is TCustomCheckListBox) and not EnsureCheckListWindow then
  begin
    Exit;
  end;
  if fItems.TryGetValue(aIndex, Result) and Result.IsDisconnected then
  begin
    RemoveItemProvider(aIndex, Result, True);
    Result := nil;
  end;

  lRawText := ListBoxRawItemText(fListBox, aIndex);
  lCreated := False;
  if Result <> nil then
  begin
    if fItemRawTexts.TryGetValue(aIndex, lCachedRawText) and (lCachedRawText = lRawText) then
    begin
      TAccessibilityDiagnostics.RecordListBoxEnsureItemProvider(False);
      Exit;
    end;

    lCleanText := CleanListBoxItemText(lRawText);
    if lCleanText = '' then
    begin
      RemoveItemProvider(aIndex, Result, True);
      Result := nil;
      Exit;
    end;

    if Supports(Result.RawElementProvider, IAccessibilityListBoxItemTextCache, lCache) then
    begin
      lCache.RefreshTextCache(lRawText, lCleanText);
    end;
    fItemRawTexts.AddOrSetValue(aIndex, lRawText);
    TAccessibilityDiagnostics.RecordListBoxEnsureItemProvider(False);
    Exit;
  end;

  lCleanText := CleanListBoxItemText(lRawText);
  if lCleanText = '' then
  begin
    Exit;
  end;

  if Result = nil then
  begin
    lCreated := True;
    if fListBox is TCustomCheckListBox then
    begin
      Result := TAccessibilityCheckListItemProvider.Create(Self, aIndex, lRawText, lCleanText) as
        IAccessibilityProviderNode;
    end else begin
      Result := TAccessibilityListBoxItemProvider.Create(Self, fListBox, aIndex, [fProviderRuntimeId, aIndex],
        fUiaApi, lRawText, lCleanText) as IAccessibilityProviderNode;
    end;
    AddItemProvider(aIndex, lRawText, Result);
  end;
  TAccessibilityDiagnostics.RecordListBoxEnsureItemProvider(lCreated);
end;

procedure TAccessibilityListBoxProvider.PublishCheckStateChange(aIndex: Integer; aOldState, aNewState: ToggleState);
var
  lItem: IAccessibilityProviderNode;
begin
  if IsDisconnected or not (fListBox is TCustomCheckListBox) or not fListBox.HandleAllocated then
  begin
    Exit;
  end;
  lItem := EnsureItemProvider(aIndex);
  if lItem <> nil then
  begin
    TAccessibilityProviderEvents.RaiseAutomationPropertyChanged(lItem.RawElementProvider, UIA_ToggleToggleStatePropertyId,
      Ord(aOldState), Ord(aNewState), fUiaApi); //PALOFF WARN44 notification result is non-actionable
  end;
end;

function TAccessibilityListBoxProvider.GetFocus(out aRetVal: IRawElementProviderFragment): HResult;
var
  lItem: IAccessibilityProviderNode;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetFocus');
    aRetVal := nil;
    if IsDisconnected or (fListBox = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    TAccessibilityDiagnostics.RecordListBoxGetFocus;
    if ListBoxOwnsFocus then
    begin
      if not ChildrenPreparationIsCurrent then
      begin
        PrepareChildrenForNavigation;
      end else if RefreshSelectedIndexes or (fPreparedFocusedIndex <> fListBox.ItemIndex) then
      begin
        ReconcilePreparedRetention(fListBox.ItemIndex);
      end;
      lItem := EnsureItemProvider(fListBox.ItemIndex);
      if lItem <> nil then
      begin
        aRetVal := lItem.FragmentProvider;
        TAccessibilityProviderCoreInternals.MarkProviderExposedToUia(aRetVal);
      end;
    end;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetFocus', ExceptObject);
    aRetVal := nil;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.Get_CanSelectMultiple(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_CanSelectMultiple');
    aRetVal := False;
    if IsDisconnected or (fListBox = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    aRetVal := fListBox.MultiSelect;
    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_CanSelectMultiple', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.Get_IsSelectionRequired(out aRetVal: BOOL): HResult;
begin
  try
    TAccessibilityDiagnostics.CheckProviderThread('Get_IsSelectionRequired');
    aRetVal := False;
    if IsDisconnected then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    Result := S_OK;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA Get_IsSelectionRequired', ExceptObject);
    aRetVal := False;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.GetSelection(out aRetVal: PSafeArray): HResult;
var
  lItemProbeCount: Integer;
  lMetricsEnabled: Boolean;
  lProviderCount: Integer;
  lStopwatch: TStopwatch;
begin
  aRetVal := nil;
  try
    TAccessibilityDiagnostics.CheckProviderThread('GetSelection');
    if IsDisconnected or (fListBox = nil) then
    begin
      Exit(UIA_E_ELEMENTNOTAVAILABLE);
    end;

    TAccessibilityDiagnostics.RecordListBoxGetSelection;
    lMetricsEnabled := TAccessibilityDiagnostics.ProviderHotspotMetricsEnabled;
    if lMetricsEnabled then
    begin
      lStopwatch := TStopwatch.StartNew;
    end;

    if not fListBox.HandleAllocated then
    begin
      lItemProbeCount := 0;
      lProviderCount := 0;
      aRetVal := SafeArrayCreateVector(VT_UNKNOWN, 0, 0);
    end else if fListBox.MultiSelect then
    begin
      aRetVal := CreateMultiSelection(lItemProbeCount, lProviderCount);
    end else begin
      aRetVal := CreateSingleSelection(lItemProbeCount, lProviderCount);
    end;

    if lMetricsEnabled then
    begin
      TAccessibilityDiagnostics.RecordProviderHotspotListBoxGetSelection(lItemProbeCount, lProviderCount,
        lStopwatch.ElapsedTicks);
    end;

    if aRetVal = nil then
    begin
      Result := E_UNEXPECTED;
    end else begin
      Result := S_OK;
    end;
  except
    // Translate Delphi exceptions before they cross the COM boundary.
    ReportBoundaryException('UIA GetSelection', ExceptObject);
    if aRetVal <> nil then
    begin
      SafeArrayDestroy(aRetVal); //PALOFF WARN44 release the unreturned array
      aRetVal := nil;
    end;
    Result := E_UNEXPECTED;
  end;
end;

function TAccessibilityListBoxProvider.ItemProvider(aIndex: Integer): IAccessibilityProviderNode;
begin
  if not fItems.TryGetValue(aIndex, Result) then
  begin
    Result := nil;
  end else if Result.IsDisconnected then
  begin
    RemoveItemProvider(aIndex, Result, False);
    Result := nil;
  end;
end;

procedure TAccessibilityListBoxProvider.ItemSelectionChanged(aIndex: Integer; aSelected: Boolean);
var
  lWasSelected: Boolean;
begin
  if not fSelectedIndexesValid then
  begin
    Exit;
  end;

  lWasSelected := fSelectedIndexes.Contains(aIndex);
  if lWasSelected = aSelected then
  begin
    Exit;
  end;

  if aSelected then
  begin
    fSelectedIndexes.Add(aIndex);
  end else begin
    fSelectedIndexes.Remove(aIndex);
  end;
  fPreparedValid := False;
end;

function TAccessibilityListBoxProvider.ListBoxOwnsFocus: Boolean;
begin
  Result := ListBoxOwnsKeyboardFocus(fListBox);
end;

procedure TAccessibilityListBoxProvider.PruneItemProviders(aFirstVisibleIndex: Integer; aLastVisibleIndex: Integer;
  aFocusedIndex: Integer);
var
  lIndex: Integer;
  lItemCount: Integer;
  lItemProvider: IAccessibilityProviderNode;
  lPosition: Integer;
  lRemovedIndexes: TList<Integer>;
  lRemovalFlags: TArray<Boolean>;
  lRetainedIndexes: TList<Integer>;
begin
  lRemovedIndexes := nil;
  lRetainedIndexes := nil;
  try
    lRemovedIndexes := TList<Integer>.Create;
    lRetainedIndexes := TList<Integer>.Create;
    lItemCount := fListBox.Items.Count;
    lRemovedIndexes.Capacity := fItemIndexes.Count;
    lRetainedIndexes.Capacity := fItemIndexes.Count;
    SetLength(lRemovalFlags, fItemIndexes.Count);
    for lPosition := 0 to Pred(fItemIndexes.Count) do
    begin
      lIndex := fItemIndexes[lPosition];
      lItemProvider := nil;
      if fItems.TryGetValue(lIndex, lItemProvider) and ShouldRetainItemProvider(lIndex, lItemProvider,
        lItemCount, aFirstVisibleIndex, aLastVisibleIndex, aFocusedIndex) then
      begin
        lRetainedIndexes.Add(lIndex);
      end else begin
        lRemovedIndexes.Add(lIndex);
        lRemovalFlags[lPosition] := True;
      end;
    end;

    if lRemovedIndexes.Count = 0 then
    begin
      Exit;
    end;
    RemoveItemProviderChildren(lRemovalFlags, lRemovedIndexes.Count);
    for lIndex in lRemovedIndexes do
    begin
      fItems.Remove(lIndex);
      fItemRawTexts.Remove(lIndex);
    end;
    fItemIndexes.Free;
    fItemIndexes := lRetainedIndexes;
    lRetainedIndexes := nil;
  finally
    lRetainedIndexes.Free;
    lRemovedIndexes.Free;
  end;
end;

procedure TAccessibilityListBoxProvider.RemoveItemProviderChildren(
  const aRemovalFlags: TArray<Boolean>; aRemovedCount: Integer);
var
  lItemProvider: IAccessibilityProviderNode;
  lPosition: Integer;
  lRemovedProviders: TList<IAccessibilityProviderNode>;
begin
  if RemoveChildNodesByIndexFlags(aRemovalFlags, aRemovedCount, False) then
  begin
    Exit;
  end;

  lRemovedProviders := TList<IAccessibilityProviderNode>.Create;
  try
    lRemovedProviders.Capacity := aRemovedCount;
    for lPosition := 0 to High(aRemovalFlags) do
    begin
      if aRemovalFlags[lPosition] and
        fItems.TryGetValue(fItemIndexes[lPosition], lItemProvider) then
      begin
        lRemovedProviders.Add(lItemProvider);
      end;
    end;
    if lRemovedProviders.Count > 0 then
    begin
      RemoveChildNodes(lRemovedProviders.ToArray, False);
    end;
  finally
    lRemovedProviders.Free;
  end;
end;

procedure TAccessibilityListBoxProvider.RemoveItemProvider(aIndex: Integer;
  const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
var
  lItemIndex: Integer;
begin
  lItemIndex := -1;
  fItemIndexes.BinarySearch(aIndex, lItemIndex);
  RemoveItemProviderAt(lItemIndex, aIndex, aProvider, aDisconnect);
end;

procedure TAccessibilityListBoxProvider.RemoveItemProviderAt(aItemPosition: Integer; aIndex: Integer;
  const aProvider: IAccessibilityProviderNode; aDisconnect: Boolean);
begin
  if aProvider <> nil then
  begin
    RemoveChildNode(aProvider, aDisconnect);
  end;
  fItems.Remove(aIndex);
  fItemRawTexts.Remove(aIndex);
  if (aItemPosition >= 0) and (aItemPosition < fItemIndexes.Count) and
    (fItemIndexes[aItemPosition] = aIndex) then
  begin
    fItemIndexes.Delete(aItemPosition);
  end;
end;

procedure TAccessibilityListBoxProvider.ReconcilePreparedRetention(aFocusedIndex: Integer);
begin
  if (fListBox = nil) or not fPreparedValid then
  begin
    Exit;
  end;

  PruneItemProviders(fPreparedFirstVisibleIndex, fPreparedLastVisibleIndex, aFocusedIndex);
  if ListBoxItemIndexExists(fListBox, aFocusedIndex) and (ItemProvider(aFocusedIndex) = nil) then
  begin
    EnsureItemProvider(aFocusedIndex);
  end;
  fPreparedFocusedIndex := aFocusedIndex;
end;

function TAccessibilityListBoxProvider.RefreshSelectedIndexes: Boolean;
var
  lIndex: Integer;
  lSelectedIndexes: TArray<Integer>;
begin
  if (fListBox = nil) or not fListBox.MultiSelect then
  begin
    Result := fSelectedIndexesValid or (fSelectedIndexes.Count > 0);
    fSelectedIndexes.Clear;
    fSelectedIndexesValid := False;
    fSelectionDirty := False;
    Exit;
  end;

  if fSelectionTracking and fSelectedIndexesValid and not fSelectionDirty then
  begin
    Exit(False);
  end;

  lSelectedIndexes := ListBoxSelectedIndexes(fListBox);
  Result := not fSelectedIndexesValid or (fSelectedIndexes.Count <> Length(lSelectedIndexes));
  if not Result then
  begin
    for lIndex in lSelectedIndexes do
    begin
      if not fSelectedIndexes.Contains(lIndex) then
      begin
        Result := True;
        Break;
      end;
    end;
  end;

  if Result then
  begin
    RememberSelectedIndexes(lSelectedIndexes);
  end else begin
    fSelectionDirty := False;
  end;
end;

function TAccessibilityListBoxProvider.ShouldRetainItemProvider(aIndex: Integer;
  const aProvider: IAccessibilityProviderNode; aItemCount: Integer; aFirstVisibleIndex: Integer;
  aLastVisibleIndex: Integer; aFocusedIndex: Integer): Boolean;
begin
  Result := not aProvider.IsDisconnected and (aIndex >= 0) and (aIndex < aItemCount);
  if not Result then
  begin
    Exit;
  end;

  Result := ((aIndex >= aFirstVisibleIndex) and (aIndex <= aLastVisibleIndex)) or
    (aIndex = aFocusedIndex);
  if not Result and fListBox.MultiSelect then
  begin
    Result := fSelectedIndexes.Contains(aIndex);
  end;
end;

procedure TAccessibilityListBoxProvider.RememberChildrenPreparation(aFirstVisibleIndex: Integer;
  aLastVisibleIndex: Integer);
begin
  fPreparedCheckListRevision := fCheckListRevision;
  if fListBox = nil then
  begin
    fPreparedValid := False;
    Exit;
  end;

  fPreparedHandle := fListBox.Handle;
  fPreparedFirstVisibleIndex := aFirstVisibleIndex;
  fPreparedFocusedIndex := fListBox.ItemIndex;
  fPreparedItemCount := fListBox.Items.Count;
  fPreparedTopIndex := fListBox.TopIndex;
  fPreparedClientWidth := fListBox.ClientWidth;
  fPreparedClientHeight := fListBox.ClientHeight;
  fPreparedItemHeight := ListBoxWindowItemHeight(fListBox);
  fPreparedLastVisibleIndex := aLastVisibleIndex;
  fPreparedValid := True;
end;

procedure TAccessibilityListBoxProvider.RememberSelectedIndexes(const aSelectedIndexes: TArray<Integer>);
var
  lIndex: Integer;
begin
  fSelectedIndexes.Clear;
  for lIndex in aSelectedIndexes do
  begin
    fSelectedIndexes.Add(lIndex);
  end;
  fSelectedIndexesValid := True;
  fSelectionDirty := False;
end;

procedure TAccessibilityListBoxProvider.SelectionMayHaveChanged;
begin
  if fSelectionTracking then
  begin
    fSelectionDirty := True;
  end;
end;

procedure TAccessibilityListBoxProvider.StartSelectionTracking;
begin
  fSelectionTracking := True;
  fSelectionDirty := True;
end;

function TAccessibilityListBoxProvider.TryGetVisibleItemRange(out aFirstVisibleIndex: Integer;
  out aLastVisibleIndex: Integer): Boolean;
var
  i: Integer;
  lItemHeight: Integer;
  lItemRect: TRect;
  lLastIndex: Integer;
  lVisibleCount: Integer;
begin
  aFirstVisibleIndex := 0;
  aLastVisibleIndex := -1;
  Result := False;
  if (fListBox = nil) or (fListBox.Items.Count = 0) then
  begin
    Exit;
  end;

  lLastIndex := Pred(fListBox.Items.Count);
  aFirstVisibleIndex := EnsureRange(fListBox.TopIndex, 0, lLastIndex);
  if ListBoxUsesUniformItemHeight(fListBox) then
  begin
    lItemHeight := ListBoxWindowItemHeight(fListBox);
    if lItemHeight <= 0 then
    begin
      Exit;
    end;

    lVisibleCount := (Max(0, fListBox.ClientHeight) + lItemHeight - 1) div lItemHeight;
    if lVisibleCount <= 0 then
    begin
      Exit;
    end;

    aLastVisibleIndex := Min(lLastIndex, aFirstVisibleIndex + lVisibleCount - 1);
    Exit(True);
  end;

  for i := aFirstVisibleIndex to lLastIndex do
  begin
    TAccessibilityDiagnostics.RecordListBoxVisibleItemProbe;
    lItemRect := fListBox.ItemRect(i);
    if (i > aFirstVisibleIndex) and (lItemRect.Top >= fListBox.ClientHeight) then
    begin
      Break;
    end;

    if ListBoxItemRectIsVisible(fListBox, lItemRect) then
    begin
      aLastVisibleIndex := i;
      Result := True;
    end;
  end;
end;

function TAccessibilityListBoxProvider.TryGetPreparedItemRect(aIndex: Integer; out aItemRect: TRect): Boolean;
var
  lTop: Integer;
begin
  aItemRect := TRect.Empty;
  Result := False;
  if (fListBox = nil) or not fPreparedValid or not ListBoxUsesUniformItemHeight(fListBox) or
    not ChildrenPreparationIsCurrent or not ControlIsInActiveVisibleTree(fListBox) then
  begin
    Exit;
  end;

  if (aIndex < fPreparedTopIndex) or (aIndex >= fPreparedItemCount) or (fPreparedItemHeight <= 0) or
    (fPreparedClientWidth <= 0) then
  begin
    Exit;
  end;

  lTop := (aIndex - fPreparedTopIndex) * fPreparedItemHeight;
  aItemRect := Rect(0, lTop, fPreparedClientWidth, lTop + fPreparedItemHeight);
  Result := ListBoxItemRectIsVisible(fListBox, aItemRect);
end;

procedure TAccessibilityListBoxProvider.PrepareChildrenForNavigation;
var
  i: Integer;
  lFirstVisibleIndex: Integer;
  lFocusedIndex: Integer;
  lHasVisibleItems: Boolean;
  lSelectionChanged: Boolean;
  lVisibleLastIndex: Integer;
begin
  inherited PrepareChildrenForNavigation;
  if (fListBox = nil) or not fListBox.HandleAllocated or not ControlIsInActiveVisibleTree(fListBox) then
  begin
    Exit;
  end;

  lSelectionChanged := RefreshSelectedIndexes;
  if ChildrenPreparationIsCurrent then
  begin
    if lSelectionChanged or (fPreparedFocusedIndex <> fListBox.ItemIndex) then
    begin
      ReconcilePreparedRetention(fListBox.ItemIndex);
    end;
    Exit;
  end;

  TAccessibilityDiagnostics.RecordListBoxPrepareChildren;
  lFocusedIndex := fListBox.ItemIndex;
  if fListBox.Items.Count = 0 then
  begin
    PruneItemProviders(0, -1, -1);
    RememberChildrenPreparation(0, -1);
    Exit;
  end;

  lHasVisibleItems := TryGetVisibleItemRange(lFirstVisibleIndex, lVisibleLastIndex);
  PruneItemProviders(lFirstVisibleIndex, lVisibleLastIndex, lFocusedIndex);
  if lHasVisibleItems then
  begin
    for i := lFirstVisibleIndex to lVisibleLastIndex do
    begin
      EnsureItemProvider(i);
    end;
  end;

  if ((lFocusedIndex < lFirstVisibleIndex) or (lFocusedIndex > lVisibleLastIndex)) and
    ListBoxItemIndexExists(fListBox, lFocusedIndex) then
  begin
    EnsureItemProvider(lFocusedIndex);
  end;
  RememberChildrenPreparation(lFirstVisibleIndex, lVisibleLastIndex);
end;

constructor TAccessibilityStatusBarProvider.Create(aStatusBar: TCustomStatusBar; const aRuntimeId: array of Integer;
  const aHelpText: string; const aApi: IAccessibilityUiaApi);
begin
  inherited CreateNode(aRuntimeId, TAccessibilityScanner.AllocatedControlHandle(aStatusBar), aApi, aStatusBar);
  NativeWindowOwner := aStatusBar;
  SetPublishNativeWindowHandle(True);
  fStatusBar := aStatusBar;
  fHelpText := aHelpText;
  fLiveHelpText := SameText(fHelpText, TAccessibilityTextExtractor.Extract(aStatusBar).HelpText);
end;

function TAccessibilityStatusBarProvider.Control: TControl;
begin
  Result := fStatusBar;
end;

function TAccessibilityStatusBarProvider.DoGetBoundingRectangle(out aValue: UiaRect): Boolean;
var
  lPoint: TPoint;
begin
  aValue := Default(UiaRect);
  Result := False;
  if IsDisconnected or (fStatusBar = nil) or not fStatusBar.HandleAllocated or
    not ControlIsInActiveVisibleTree(fStatusBar) then
  begin
    Exit;
  end;

  lPoint := fStatusBar.ClientToScreen(Point(0, 0));
  aValue.Left := lPoint.X;
  aValue.Top := lPoint.Y;
  aValue.Width := fStatusBar.Width;
  aValue.Height := fStatusBar.Height;
  Result := True;
end;

function TAccessibilityStatusBarProvider.DoGetPropertyValue(aPropertyId: PROPERTYID; out aValue: OleVariant):
  Boolean;
const
  cStatusBarControlTypeId = 50017;
begin
  Result := True;
  case aPropertyId of
    UIA_NamePropertyId:
      aValue := StatusBarAccessibleText(fStatusBar);
    UIA_ControlTypePropertyId:
      aValue := cStatusBarControlTypeId;
    UIA_ClassNamePropertyId:
      aValue := fStatusBar.ClassName;
    UIA_HelpTextPropertyId:
      if fLiveHelpText then
      begin
        aValue := TAccessibilityTextExtractor.Extract(fStatusBar).HelpText;
      end else begin
        aValue := fHelpText;
      end;
    UIA_IsEnabledPropertyId:
      aValue := (fStatusBar <> nil) and fStatusBar.Enabled;
    UIA_IsKeyboardFocusablePropertyId,
    UIA_HasKeyboardFocusPropertyId:
      aValue := False;
    UIA_IsOffscreenPropertyId:
      aValue := (fStatusBar = nil) or not ControlIsInActiveVisibleTree(fStatusBar);
  else
    Result := inherited DoGetPropertyValue(aPropertyId, aValue);
  end;
end;

procedure TAccessibilityStatusBarProvider.PrepareForOwnerDisconnect;
begin
  DetachReparentedChildren(fStatusBar);
  inherited PrepareForOwnerDisconnect;
end;

function CreateMemoProvider(aMemo: TCustomMemo; aRuntimeId: Integer; const aName: string; const aHelpText: string;
  const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityMemoProvider.Create(aMemo, aRuntimeId, aName, aHelpText, aApi) as IAccessibilityProviderNode;
end;

function CreateListBoxProvider(aListBox: TCustomListBox; aRuntimeId: Integer; const aName: string;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityListBoxProvider.Create(aListBox, aRuntimeId, aName, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

function CreateStatusBarProvider(aStatusBar: TCustomStatusBar; const aRuntimeId: array of Integer;
  const aHelpText: string; const aApi: IAccessibilityUiaApi): IAccessibilityProviderNode;
begin
  Result := TAccessibilityStatusBarProvider.Create(aStatusBar, aRuntimeId, aHelpText, aApi) as
    IAccessibilityProviderNode;
end;

end.
