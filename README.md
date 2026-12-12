# MaxLogic Delphi Accessibility Framework

AI-agent application control and screen-reader accessibility for Delphi 12 VCL applications.

Homepage: [maxlogic.eu open source](https://www.maxlogic.eu/en/open-source/?utm_source=github&utm_medium=readme&utm_campaign=delphi-accessibility-framework)

## Overview

The framework gives Windows VCL applications two complementary capabilities.

### AI agent application control

For most development teams, this is the more immediate day-to-day benefit. An opt-in application bridge gives AI agents a structured remote-control interface with a process-local view of VCL forms, controls, actions, geometry, values, and state. With mutations explicitly enabled, an agent can populate fields, change checked and selected state, invoke controls or named `TCustomAction` and `TMenuItem` commands, navigate focus, operate bridge-visible modal dialogs, and verify the result through bridge readback.

Routine automation uses pseudo-headless **Background Command Mode**, which does not activate the application, move the pointer, or synthesize mouse and keyboard input. **Foreground Input Mode** is available under an announced, bounded lease when a test specifically needs real mouse, keyboard, accelerator, IME, drag/drop, capture, or screen-reader behavior. See [Agent Bridge](#agent-bridge) for the protocol, helper commands, and safety model.

### Screen-reader accessibility

The accessibility layer uses Microsoft UI Automation provider fragments attached to forms and returned through `WM_GETOBJECT` where the framework owns the window's accessibility. The form HWND exposes the framework's MSAA bridge. See [Native Fallback](#native-fallback) for the direct window routes and the differences between the framework tree and the Windows UI Automation tree.

The two capabilities complement each other but prove different things: bridge readback verifies process-local application behavior, while external UIA and live screen-reader passes verify the accessibility boundary and spoken experience.

## Screen-reader installation

In Delphi 12, add this repository's `src` directory to the VCL application's Delphi unit search path for each configuration and platform you build. The framework units need no separate include directory. Add `MaxLogic.Accessibility.Manager` to the project uses clause. For the optional TMS adapter, include `MaxLogic.Accessibility.TmsAdvStringGridAdapters` and make the installed TMS units, including `AdvGrid`, available to the same compiler target. For the optional Agent Bridge diagnostic automation units, also add `src\bridge` to the unit search path.

VCL initializes the main thread as a COM single-threaded apartment (STA) by default unless the application requests a multithreaded apartment (MTA). The framework's UI Automation providers require an STA so COM can deliver callbacks on the VCL thread.

For normal application-wide adoption, create the initial forms as usual and replace the VCL `Application.Run` line:

```delphi
uses
  Vcl.Forms,
  MaxLogic.Accessibility.Manager;

begin
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  TAccessibilityManager.Run(Application);
end.
```

`TAccessibilityManager.Run(Application)` installs the framework, runs the normal VCL message loop, and uninstalls the framework in a `finally` block when `Application.Run` returns.

If the application already owns the `Application.Run` block, for example because it has existing startup/shutdown code around it, use the explicit lifecycle instead:

```delphi
TAccessibilityManager.Install(Application);
try
  Application.Run;
finally
  TAccessibilityManager.Uninstall;
end;
```

`TAccessibilityManager.Install(Application)` scans all current `Screen.Forms`, installs each eligible form once, observes VCL hint and balloon hint activity, and hooks `Screen.OnActiveFormChange` so future active forms are discovered and installed. Existing `OnActiveFormChange` handlers are chained. Install is idempotent when repeated with the same active adapter registry. Uninstall is also idempotent.

For a scoped rollout, install one form only:

```delphi
uses
  MaxLogic.Accessibility.Manager;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  TAccessibilityManager.Install(Self);
end;
```

`TAccessibilityManager.Install(Form)` installs accessibility for that form and its controls without enabling app-wide form discovery.

Installed VCL form providers reconcile controls added, removed, or reparented at runtime. Lookup, navigation, and hit testing reflect the current hierarchy, and retained providers for removed controls become unavailable.

Installation leaves uncreated form and control HWNDs to VCL. The built-in diagnostic maps, point lookups, navigation, and property reads also leave them uncreated. A window-dependent query can return no item, no geometry, or no host provider until the HWND exists. When VCL creates it, the installed framework binds the applicable routing, names, and hooks. Windowless controls such as `TLabel` are represented by fragments under their parent.

Call `TAccessibilityManager.Uninstall` on the VCL thread during shutdown, or to disable accessibility for all installed forms and remove their hooks and hint observers. Pair both scoped and application-wide installs with this process-wide cleanup. The complex demo's `Accessibility enabled` checkbox lets you compare framework-on and framework-off behavior in the same process.

Applications that want to enable the framework only when assistive technology is likely active can use the screen-reader detector:

```delphi
uses
  Vcl.Forms,
  MaxLogic.Accessibility.Manager,
  MaxLogic.Accessibility.ScreenReaders;

begin
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  if TAccessibilityScreenReaderDetector.IsLikelyActive then
  begin
    TAccessibilityManager.Run(Application);
  end else begin
    Application.Run;
  end;
end.
```

`TAccessibilityScreenReaderDetector.Detect` reports both underlying signals. `SPI_GETSCREENREADER` is the Windows screen-reader system parameter, but not every reader sets it. `UiaClientsAreListening` means a UI Automation client subscribed to events; that is useful for enabling provider/event work, but it is not a guaranteed screen-reader identity.

## Current Coverage

The default VCL adapter registry covers:

- `TLabel`: UIA text fragment with caption-derived name and hint-derived help text.
- `TButton`: UIA button fragment with caption-derived name, hint-derived help text, native window handle, and Invoke support.
- `TSpeedButton`: UIA button fragment with Invoke and toggle support when the button has toggle semantics.
- `TEdit`, `TLabeledEdit`, and `TComboBox`: framework input fragments with names, values, and help text. On the framework fragment, `UIA_LabeledByPropertyId` can identify a visible label linked through `TCustomLabel.FocusControl` or `TLabeledEdit.EditLabel`, or one unambiguous adjacent same-parent label to the left of or above the input. Installed providers refresh these relationships when the relevant controls or associations change. Native MSAA and UIA clients also receive non-windowed label names on the input HWND (edits and memos support inferred labels; both combo box styles support explicit links on the outer HWND).
- `TCheckBox`: UIA checkbox fragment with caption-derived name, hint-derived help text, native window handle, Toggle support, and MSAA checkbutton state when reached through the framework tree. The manager preserves the real checkbox HWND accessibility path. On hover it also raises a UIA focus event from the framework provider and emits native HWND focus/state WinEvents, so screen readers can query state without framework-injected English state text.
- `TRadioButton`: UIA radio-button fragment with caption-derived name, hint-derived help text, native window handle, SelectionItem support, and MSAA radio-button selected state when reached through the framework tree. The manager preserves the real standalone radio-button HWND accessibility path. On hover it also raises a UIA focus event from the framework provider and emits native HWND focus/state WinEvents. Radio buttons intentionally do not expose TogglePattern.
- `TGroupBox` and `TRadioGroup`: UIA group fragments for named option regions. `TRadioGroup` internal button hover is routed to the framework radio-item provider instead of treating the private child buttons as standalone radio controls.
- `TPanel`: UIA pane when the panel has useful text or accessible children; decorative empty panels are omitted.
- `TPageControl` and `TTabSheet`: UIA tab/tab-item fragments for page-control tab headers.
- `TToolBar` and `TToolButton`: UIA toolbar/button fragments for toolbar commands.
- VCL action bars and custom action popup menus: selected commands are exposed as focused MSAA menu items and also raise caption-based UIA notifications during keyboard and pointer navigation, covering action-menu windows whose native MSAA client object has no usable item tree. MSAA resolves the child IDs in VCL's original focus events to the corresponding items, so each selection uses a single focus event. MSAA clients can query action-menu item locations and default actions by child ID and activate visible, enabled items.
- Generic `TGraphicControl`: text fallback for caption/text/hint-style controls.
- VCL hints expose control `Hint` as UIA `HelpText`. After `Install(Application)`, tooltips on observed forms raise a UIA notification on the first show and when the text changes. Timer refreshes with the same text stay silent until the hint is cancelled.
- Runtime properties: installed providers expose current Name, HelpText, Value, enabled/offscreen state, and bounds where supported. The manager publishes framework changes for properties it tracks. Windows owns native events such as the form HWND's caption change.
- VCL balloon hints announce the title and description together once the observed popup appears. For hover, assign a `TBalloonHint` to `CustomHint`, enable `ShowHint` and set `Hint` to `Title|Description`. Direct calls from application code to `TCustomHint.ShowHint` or `TBalloonHint.ShowHint` are not announced automatically; call `TAccessibilityManager.ShowBalloonHint(Control, BalloonHint)` to show and announce explicitly.
- `TMemo` and `TRichEdit`: native edit/rich-edit window for focus, value, and UIA point lookup; framework visible-line fragments support hover, form-level MSAA hit testing, and agent-bridge inspection. See [Native memo routing](#native-memo-routing).
- `TListBox` and `TCheckListBox`: framework list and item fragments support hit testing and selection queries. See [Lists and checklists](#lists-and-checklists) for the native keyboard path and check state.
- `TStatusBar`: UIA status-bar provider using the visible simple-panel or panel text.
- `TStringGrid`: UIA DataGrid/DataItem providers for visible cells, per-cell hit testing, current-cell focus, hidden-cell omission, and runtime cell-value and row/column reconciliation.

Framework button Invoke posts a click to the VCL main thread's window message queue. Success means the message was posted. The click handler runs later, when the main thread dispatches posted messages. Pending clicks are discarded on uninstall or framework finalization, or if their target disconnects or becomes unreachable. Exceptions in the click handler go to VCL's `Application.HandleException`, outside the automation call. MSAA button default actions routed through Invoke follow the same timing. Toggle and selection actions are synchronous.

## Adapters

The scanner reads names and help text before the provider builder creates fragments. For a custom control that takes the generic text path, expose a published string `AccessibleName` to supply its framework name, and use `Hint` for help text. An adapter can supply its own name, help text, or inclusion decision.

To add a custom control class, implement `IAccessibilityControlAdapter.CreateInfo` from `MaxLogic.Accessibility.Scanner`. Use the supplied fallback text where it fits the control. Return `TAccessibilityControlInfo.Include` with the control, name, and help text, or `Omit` to keep it out of the scan tree. If the control needs a custom provider, implement `IAccessibilityVclProviderAdapter.CreateProvider` from `MaxLogic.Accessibility.VclAdapters` on the same adapter. It receives the control, runtime ID, scan text, and UIA API.

Put `aRegistry.RegisterAdapter(TMyControl, TMyControlAdapter.Create)` in a registrar with the signature `procedure(const aRegistry: IAccessibilityAdapterRegistry)`, and pass that registrar to a manager install overload as shown below. The registry selects the closest registered class in the control's inheritance chain. A later registration for the same class replaces the earlier one. Registration adds scan behavior and, when supplied, provider behavior. Direct HWND ownership also depends on the provider publishing that HWND and the manager's native routing rules.

TMS `TAdvStringGrid` support is available in the opt-in unit `MaxLogic.Accessibility.TmsAdvStringGridAdapters`. It keeps ordinary applications from compiling TMS units unless they explicitly include the adapter.

For app-wide TMS support, pass the additional adapter registrars to the manager. The default VCL adapters are registered first, followed by the listed registrars from left to right. Add further adapter packages as additional entries in the same array.

```delphi
uses
  Vcl.Forms,
  MaxLogic.Accessibility.Manager,
  MaxLogic.Accessibility.TmsAdvStringGridAdapters;

begin
  TAccessibilityManager.Install(Application, [
    TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters
  ]);
  try
    Application.Run;
  finally
    TAccessibilityManager.Uninstall;
  end;
end;
```

For one form, use the scoped overload:

```delphi
uses
  MaxLogic.Accessibility.Manager,
  MaxLogic.Accessibility.TmsAdvStringGridAdapters;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  TAccessibilityManager.Install(Self, [
    TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters
  ]);
end;
```

Use the direct provider builder only for diagnostics or for applications that intentionally embed a custom provider root themselves:

```delphi
uses
  Vcl.Forms,
  MaxLogic.Accessibility.ProviderCore,
  MaxLogic.Accessibility.Scanner,
  MaxLogic.Accessibility.TmsAdvStringGridAdapters,
  MaxLogic.Accessibility.VclAdapters;

function BuildInspectionTree(Form: TCustomForm): IAccessibilityProviderNode;
begin
  Result := TAccessibilityVclProviderBuilder.BuildForm(
    Form,
    TAccessibilityAdapterRegistry.Compose([
      TAccessibilityVclAdapters.RegisterDefaultAdapters,
      TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters
    ]));
end;
```

## Grids

`TStringGrid` and the opt-in TMS grid have UI Automation fragment roots hosted on their own HWNDs. A cell reports its grid as its fragment root. The HWND host supplies the root's UIA runtime ID, parent, and siblings. The framework's semantic tree still keeps the grid under its VCL parent, which can be inspected through its direct child APIs or the MSAA bridge.

The adapters realize items as clients inspect the visible viewport and disconnect retained items when their cell or row leaves that viewport or is removed. VCL row-select grids expose row items. TMS cells use visible representatives for merged ranges, so a merge that crosses a hidden row or column can still have one visible item. Direct reads follow scroll changes and ordinary grid layout changes immediately; for VCL hidden runs longer than 512 rows or columns, TMS hidden rows or columns, filters, grouping, nodes, embedded cell controls, large merges, or views above 4,096 cells, a silent layout change becomes visible on the first accessibility read after the 100 ms refresh window.

When keyboard focus is on a hosted grid's HWND or one of its child HWNDs, the grid's UIA provider reports focus on the current available cell or row. If that item is unavailable, the grid root reports keyboard focus. Moving focus outside the grid clears its focus state. Keyboard entry, activation, and mouse entry publish one UIA focus event for the final item when available. Mouse entry waits for the click to finish so the event describes the new item. Hosted grids use focus and selection events for speech without a supplemental text notification.

In a focused hosted grid, including a TDrawGrid with a registered description callback, the mouse wheel follows the native VCL or TMS action. A wheel dispatch that changes the current row publishes one UIA focus event for the final focus target. Scrolling the viewport alone sends no focus event.

The TMS adapter strips HTML from cell names and can read wide cell text. It maps around hidden rows and columns, counts visible coordinates in merged spans, and omits fully hidden merges. `TAccessibilityAdapterRegistry.Compose` calls only the listed registrars. Include `TAccessibilityVclAdapters.RegisterDefaultAdapters` when the explicit registry also needs the defaults.

UIA SelectionItem `Select` and `AddToSelection` use the same move. VCL cells and rows and ordinary TMS cell selections move in one step. `RemoveFromSelection` returns `E_NOTIMPL` for an available item. A stale target returns `UIA_E_ELEMENTNOTAVAILABLE`. When the target still exists and the control rejects the move, the adapter returns `E_FAIL` if any required rollback succeeds.

When `TAdvStringGrid` synchronizes row or column selection through `SyncGrid`, or uses `MouseActions.DisjunctRowSelect`, one UIA cell selection can call `OnCellChanging` twice. If the application rejects a move, the adapter attempts to restore selection and scroll position for the source and each surviving grid in the synchronization chain. Restoring a VCL peer's current cell calls its usual `OnSelectCell` and `OnClick` handlers. `E_FAIL` reports a rejected request. `E_ABORT` reports that a restore failed. With diagnostics enabled, the framework logs failed restores and peers destroyed during rollback.

### Declared grid headers

Declare headers on each grid that uses fixed cells as headings. Call the API on the VCL thread after setting `FixedRows` and `FixedCols`. `SetGridHeaders` and `ClearGridHeaders` raise `EInvalidOperation` when called from another thread. Pass zero-based fixed row indices for column headers and zero-based fixed column indices for row headers.

```pascal
uses
  MaxLogic.Accessibility.VclAdapters;

// Row 0 labels the columns, and column 0 labels the rows.
TAccessibilityVclAdapters.SetGridHeaders(OrdersGrid, [0], [0]);

// Remove this grid's declaration.
TAccessibilityVclAdapters.ClearGridHeaders(OrdersGrid);
```

Use `SetGridHeaders` for explicit declarations on either grid type. Applications that already use `MaxLogic.Accessibility.TmsAdvStringGridAdapters` can call `TAccessibilityTmsAdvStringGridAdapters.SetGridHeadersFromNative(AdvOrdersGrid)`. It declares row 0 when the TMS `ColumnHeaders` list is populated and column 0 when `RowHeaders` is populated, provided that fixed row or column exists. Existing TMS grids keep their current UI Automation behavior until the application calls a declaration API. Pass an empty array for an unused axis or clear both axes. Calling the API again replaces the declaration. The TMS convenience call clears the declaration when neither native list applies.

Header lists are virtualized like the grid's items. The Table pattern lists the headers for realized rows and columns. TableItem supplies the realized headers for the data cell or its merged span as clients request them. Providers for headers that scroll out of view are disconnected along with the other scrolled-out cells. Changing or clearing a declaration on an installed grid raises one UI Automation ChildrenInvalidated event.

UI Automation exposes the declared headings through Table and TableItem. It keeps each data cell's Name and GridItem coordinates, including undeclared fixed cells. A merged TMS heading uses its visible representative and hidden headings are omitted. Header names use the grid's existing masked-text policy. When the TMS adapter unit is absent, the framework treats declared TMS headings as masked because it cannot resolve the vendor's password rules. Link the unit to expose ordinary headings while preserving redaction for password cells. Screen readers can announce the associated headings when the current cell changes.


### Experimental owner-drawn cell descriptions

A plain TDrawGrid keeps its native accessibility until the application supplies a cell description callback. The callback also works with owner-drawn TStringGrid descendants that use the framework's VCL or opt-in TMS provider.

```pascal
function TOrdersForm.DescribeCell(aGrid: TDrawGrid; aCol, aRow: Integer): string;
begin
  Result := OrderDescription(aCol, aRow);
end;

// On the VCL thread, before or after installing the accessibility manager.
TAccessibilityVclAdapters.SetGridCellDescription(OrdersGrid, DescribeCell);
TAccessibilityVclAdapters.ClearGridCellDescription(OrdersGrid);
```

The framework requests the name of a realized viewport cell on the VCL thread and passes zero-based grid coordinates. The opt-in TMS adapter passes display coordinates from the same coordinate space used by UI Automation GridItem. A merged cell passes the merge's visible representative. If your data uses real TMS indices, convert the column with `RealColIndex` and the row with `RealRowIndex`.

An empty result or a callback exception uses the ordinary cell text. In a row-select VCL TDrawGrid or TStringGrid, the row Name joins the non-empty descriptions of its visible, readable cells in column order. Each registration belongs to one grid, can be replaced or cleared on the VCL thread, and is released with the grid. Clear the registration before freeing a separate object that supplies the callback.

UI Automation, MSAA and full agent bridge provider maps read the same accessible Name. The framework collects the descriptions for that Name before it checks cell protection. Each read uses the protection in effect after the callbacks return. A callback that changes the grid's row or column count makes that read return an empty Name. Destroying the grid invalidates its provider. Text already returned to a client cannot be recalled. Protected cell descriptions require process-wide readback. The bridge's per-request opt-in applies to Value. While a callback is registered, the framework leaves descriptions on demand and suppresses ordinary-text Name change events for grid items. Open questions are whether the text should also appear as Value, whether any results should be cached, and which change notification an application should use when the description changes.

MaxLogicFoundation is independent. The framework can be used without MaxLogicFoundation, and MaxLogicFoundation does not depend on this framework.

## Lists and checklists

Arrow-key navigation in `TListBox` and `TCheckListBox` stays with the native window procedure. In the built-in adapters, that path makes zero framework provider queries and produces zero framework event batches during the key dispatch and its immediately following idle. Item focus speech on this route comes from Windows and the screen reader.

Through the framework tree, regular checklist items expose UIA Toggle and MSAA checkbutton state for unchecked, checked, and grayed items. Calling Toggle on an eligible item changes that item's check state without moving the selection as part of the action. If native Space handling changes an item's check state and UIA clients are listening, the framework can raise a ToggleState property change on the item fragment. A screen reader that follows the native checklist window still gets no check state through that route.

## Native Fallback

The table describes direct `WM_GETOBJECT` on each control's HWND with the manager installed and the relevant adapter enabled. A native route leaves the result to VCL and Windows. The direct message can return zero and still lead to a working Windows proxy. Many native controls also have framework fragments with their own properties and patterns.

| Control | `UiaRootObjectId` | `OBJID_CLIENT` |
| --- | --- | --- |
| `TForm` | Framework handout rejected by UIA Core. Windows uses its proxy view. | Framework MSAA bridge |
| `TButton`, `TBitBtn`, `TStaticText`, `TEdit`, `TLabeledEdit`, `TMaskEdit`, `TComboBox`, `TCheckBox`, standalone `TRadioButton` | Native | Native |
| `TListBox`, `TCheckListBox`, `TToolBar`, `TPageControl`, `TTabSheet`, `TPanel`, `TProgressBar` | Native | Native |
| Unadapted `TTreeView`, `TListView`, `TTrackBar` | Native | Native |
| `TRadioGroup`, `TGroupBox`, and radio buttons directly parented by either kind of group | Framework UIA | Framework MSAA |
| `TStatusBar`, `TStringGrid`, opt-in `TAdvStringGrid` | Framework UIA | Framework MSAA |
| Plain `TDrawGrid` with a cell-description callback | Framework UIA | Framework MSAA |
| `TActionToolBar` and `TActionMainMenuBar` with the action-menu hook active | Framework handout attempted. The direct query returned zero in the disconnected test session. | Framework MSAA |
| `TLabel`, `TSpeedButton`, `TToolButton`, and other windowless graphic controls | No HWND | No HWND |

A plain `TDrawGrid` without a description callback keeps its native route. Virtual children such as grid cells, grid rows, and list items are reached through their provider tree. They have no HWND of their own. Unadapted controls with their own providers, such as `TVirtualStringTree`, keep the existing window route.

The form root stays unregistered in UI Automation. A prototype registered a UIA root per window and caused NVDA to switch forms and panels from MSAA to UIA. In the comparison pass, NVDA repeated edit, button, and grid speech and read the radio items in a different order. The framework kept the MSAA route for forms. An external UIA walk can therefore see the form through the Windows MSAA proxy and see a windowed control both through the proxy and through the native HWND. Framework-owned child windows such as hosted grids answer direct UIA queries on their own HWNDs.

To inspect the framework's view, use the in-process provider builder or the bridge's `provider.map`. To check the actual window route, query that HWND through an external UIA or MSAA client. Use the [NVDA checklist](docs/nvda-checklist.md) to verify speech. A provider property and an event sender can come from a different accessibility object than an external focused-element query.

Negative hover caching is conservative for custom providers. Built-in form, panel, and group-box providers implement `IAccessibilityVclHoverGeometryPartition` only when their direct VCL child rectangles fully describe every possible hover target. A custom provider with virtual or non-VCL children should not implement this optional interface. A custom provider may opt in by implementing it and returning `True` only when the same direct-child geometry guarantee holds; otherwise the manager resolves every hover point so virtual targets cannot be hidden by a stale miss.

### MSAA navigation and shortcuts

The framework MSAA bridge supports `accNavigate` first child, last child, next, and previous in the same child order as `accChild` and `accChildCount`. The action-menu child-ID implementation has its own route.

Framework fragments expose applicable shortcuts through MSAA `accKeyboardShortcut` and UIA `AcceleratorKey` or `AccessKey`. Speed buttons, tool buttons, and framework-owned radio buttons can expose an enabled VCL action's shortcut when its action list is active. Speed buttons and framework-owned radio buttons can expose a mnemonic. A visible label with a working `FocusControl` can expose its focus mnemonic. For example, `&Save` can supply `Alt+S`, while a toolbar command's action can supply `Ctrl+O`. Ordinary native HWND providers retain their own shortcut behavior.

## Diagnostics

To enable file logging in your application, add `MaxLogic.Accessibility.Diagnostics` and call `TAccessibilityDiagnostics.Configure(LogPath)` on the VCL thread before installing the manager. Use a writable path. Configure starts a fresh UTF-8 file and replaces any previous file at that path. Call `TAccessibilityDiagnostics.Disable` after uninstall to drain queued records and close the file. The demo's `--a11y-diagnostics` switch writes `AccessibilityComplexDemo.a11y.log` beside its executable.

Each line has a timestamp, process ID, thread ID, and message. Look for form and child hook installation, `WM_GETOBJECT` handouts and fallbacks, UIA point-query coordinates and results, and failures such as a rejected grid selection rollback or a provider exception. A background writer drains a bounded queue. The file is capped at 8 MiB, with space reserved to summarize dropped records. Read the completed file with `Get-Content -LiteralPath $logPath`. An active file reader must allow shared read and write access.

UIA and MSAA provider boundaries catch Delphi exceptions, clear partial outputs, and return `E_UNEXPECTED`. Boundary records include the operation and exception class. A failing HRESULT can also be logged if the inner provider supplied no record. Records include the application exception message. When the provider is protected and process readback is disabled, the record uses a redaction placeholder. A failed `WM_GETOBJECT` handout can fall through to the previous window procedure. A failure while handling a balloon hint still lets the Windows hook chain run.

The `providerCallsOffMainThread` field in the provider metrics JSON is the cumulative number of off-main UI Automation provider calls for the lifetime of the process. It stays active with timing metrics disabled and survives timing metric resets, so a new measurement preserves earlier violations. Diagnostics logs the first violation observed while logging is enabled.

### Agent Bridge

`MaxLogic.Accessibility.AgentBridge` exposes a JSON command executor for diagnostic automation. It supports a protocol-v2 `hello` probe, visible form listing, `form.map` snapshots with generation-qualified refs such as `@s12a1`, high-DPI `form.layoutCheck` (`OUTSIDE`, `OVERLAP`, `TEXT_WIDE`, `TEXT_TALL`), VCL coordinate hit testing, atomic named targets, RTTI property inspection/assignment (`control.getProperty`, `control.setProperty`), host-registered commands (`app.commands`, `app.call`), optional `TDBGrid` visible-buffer row reading via `MaxLogic.Accessibility.AgentBridge.DBGrid`, and gated semantic mutations including `control.invoke`, `action.invoke`, `control.setText`, `control.setChecked` (including indexed `TCheckListBox` items), and `control.select`. For fast automation coordinate discovery, `form.map` also supports `detail:"geometry"` with `visibleOnly:true`, returning process-local VCL roles, handles, rectangles, and target points without UIA traversal or accessibility/text-state scanning.

See [Masked text protection and its two opt-ins](#masked-text-protection-and-its-two-opt-ins) and [TMS password cells](#tms-password-cells) for how the framework handles protected text. Ordinary edits preserve their text exactly, and `TextHint` appears in HelpText.

#### Two automation modes

| Mode | Use it for | Effect on the user's desktop |
| --- | --- | --- |
| **Background Command Mode** | Routine form filling, exact selection, action/menu invocation, state verification, and modal workflows | Pseudo-headless: the app stays visible, but the bridge does not activate it, move the pointer, or synthesize mouse/keyboard input |
| **Foreground Input Mode** | Tests of real pointer, keyboard, accelerator, menu navigation, IME, drag/drop, capture, or screen-reader behavior | Temporarily takes over real input under an announced, bounded `foreground-session` lease |

Background Command Mode is the default for routine testing when a compatible bridge is installed and mutations are enabled. The desktop-control helper provides typed `bridge-set-text`, `bridge-set-checked`, `bridge-select`, `bridge-focus`, `bridge-tab`, `bridge-invoke`, and `bridge-action-invoke` commands. Typed helpers fail closed when required protocol or capabilities are unavailable and never escalate to Foreground Input Mode.

`bridge-action-invoke` executes one uniquely named `TCustomAction` or `TMenuItem` under a selected form or data module, so a menu-only application command does not need a proxy button. `bridge-select` uses `--index` or exact-case `--text` for a combo or single-select list. On a multi-select VCL list box, `--indices` or `--texts` replaces the complete selected set and `--clear-selection` clears it; text must identify one exact-case item and validation completes before the state changes.

```powershell
python .\agent-skills\windows-desktop-control\scripts\windows_desktop_control.py bridge-action-invoke --pipe-name <name> --data-module-name MainDataModule --component-name actRefresh
python .\agent-skills\windows-desktop-control\scripts\windows_desktop_control.py bridge-select --pipe-name <name> --form-name MainForm --control-name lstOptions --indices 1 3
python .\agent-skills\windows-desktop-control\scripts\windows_desktop_control.py bridge-select --pipe-name <name> --form-name MainForm --control-name lstOptions --clear-selection
```

`bridge-invoke` and `bridge-action-invoke` wait for a terminal result by default. Modal openers use `--async`, separate bridge discovery/dismissal, and `bridge-operation-status`. `control.click` executes synchronously, while `keyboard.tab` performs low-level application-internal tab navigation. Use the typed queued helpers for modal workflows.

Use Foreground Input Mode only when real input or foreground-dependent behavior is what the test must prove. Bridge results prove process-local application behavior, not human-equivalent input, the external UIA boundary, or NVDA output. The full operator workflow is in [`agent-skills/windows-desktop-control/SKILL.md`](agent-skills/windows-desktop-control/SKILL.md), and the wire contract is in [`docs/agent-bridge.md`](docs/agent-bridge.md).

`MaxLogic.Accessibility.AgentBridge.PipeServer` provides the built-in local named pipe transport. `TAccessibilityAgentBridgePipeServer.Start` opens a process-specific pipe by default, accepts one or more sequential UTF-8 JSON request lines per connection, runs admitted captures on the VCL main thread, and returns one UTF-8 JSON response line per request. `Start` and `Stop` are idempotent for the same pipe name.

Applications can expose the core executor through their own pipe, local HTTP endpoint, or debug window-message handler and call `TAccessibilityAgentBridge.Execute` on the VCL main thread. Mutations are disabled by default and require `TAccessibilityAgentBridge.SetMutationEnabled(True)`.

Build and test the framework from the repository root.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run-uia-probe.ps1 -Scenario All
```

An unfiltered `scripts/test.ps1` run includes the grid compatibility executable, which links TMS VCL UI Pack and uses the framework's default adapters. A filtered run selects tests from the main DUnitX executable.

The [UIA probe](docs/uia-probe.md) provides these scenarios.

- `BasicVclControls`: labels, buttons, speed buttons, checkboxes, panels, generic graphic controls, explicit/`TLabeledEdit`/inferred `LabeledBy` relationships, ambiguous and unlabeled rejection, and decorative-control omission.
- `Hints`: help text, visible hint notifications, duplicate throttling, and balloon hint notifications.
- `MemoListStatus`: framework memo-line hit testing and hover notification publication, listbox item coverage through the framework tree, native listbox focus, and statusbar text hover.
- `TStringGridCells`: VCL `TStringGrid` DataGrid provider, visible cell providers, per-cell hit testing, current-cell focus, hidden-cell omission, and cell-only names.
- `TAdvStringGridCells`: opt-in TMS `TAdvStringGrid` DataGrid provider, stripped HTML text, wide text fallback, hidden-base merged-cell text and spans, GridItem coordinates, per-cell hit testing, focus, fully hidden merge omission, hidden row/column remapping, hidden-cell omission, and scrolled-cell pruning.

The complex demo's `Dynamic content` tab provides a `Next runtime sync step` walkthrough for runtime properties, hierarchy changes, label relationships in the framework tree, and grid value and shape changes. See the [NVDA checklist](docs/nvda-checklist.md) for the manual checks.

See also

- [UIA probe](docs/uia-probe.md)
- [NVDA checklist](docs/nvda-checklist.md)

## License

This project is available under the [MIT License](LICENSE).

## Known limits

- Windows VCL with Microsoft UI Automation is the supported target. The framework includes an MSAA bridge for supported provider fragments when screen readers enter through classic accessibility APIs. FMX and non-Windows platforms are out of scope.
- `TAccessibilityManager.Install(Application)` discovers future forms when `Screen.OnActiveFormChange` fires. Forms that are created and never become active should call `TAccessibilityManager.Install(Form)` explicitly after their controls exist. If the application replaces `Screen.OnActiveFormChange` after installation, it can forward to the saved handler for immediate discovery. When it does not forward, the framework discovers the current active form on the next idle callback it receives. `Uninstall` leaves the application's replacement in place. A form that becomes active while an install is still running is installed when that install finishes successfully. If the install raises, its pending activation is dropped.
- Changing the app-wide or form-scoped adapter registry after accessibility is installed requires `TAccessibilityManager.Uninstall` first. This avoids silently mixing default and custom provider trees.
- Registry compatibility is instance-based. Repeated custom installs should reuse the same registry instance, or call `TAccessibilityManager.Uninstall` before switching to another registry.
- Install and uninstall calls are serialized. Calling any `TAccessibilityManager.Install` overload while an install or uninstall is still running, for example from an adapter, a UI Automation callback or a message handled during that call, raises `EInvalidOperation` before anything changes. Call it again after the running call returns.
- `TAccessibilityManager.Uninstall` never raises because of such reentry. Inside a running uninstall it does nothing, because the running call removes everything. Inside a running install it is deferred: the full uninstall runs when the outermost install finishes, also if that install raised, and before that install call returns.
- After the framework units have finalized during application shutdown, `TAccessibilityManager.Install` and `TAccessibilityManager.Uninstall` do nothing, so a form `OnDestroy` handler that calls them is safe. The framework's `Screen.OnActiveFormChange` and `Application.OnIdle` callbacks keep forwarding to the handlers that existed before `Install`.
- If the application assigns its own `Application.OnIdle` after `Install`, the next form install puts the framework's idle handler back on top, so runtime property sync keeps running. The application's handlers then form one chain below the framework's handler, with the usual VCL rule: each handler is called once per idle event, a handler that forwards to the handler it replaced passes the event one step down, and a handler that does not forward ends the chain. The handlers it replaced, including the one that existed before `Install`, are not called again. `Uninstall` gives `Application.OnIdle` back to the newest handler of that chain.
- Native name annotation requires COM to be initialized on the VCL main thread. It prefers a visible, nonempty `TLabel` explicitly linked through `FocusControl` or the input's bound `TLabeledEdit.EditLabel`. Native edits, memos, rich edits, `TListBox`, `TCheckListBox`, `TTreeView`, and `TListView` with no `FocusControl` link can use one unambiguous unlinked same-parent `TLabel` to their left or above them. A hidden, empty, or cross-container linked label still blocks inference. An unusable or ambiguous association leaves naming to Windows. Combo boxes use explicit links. Windowed `TStaticText` labels use Windows naming rules. Call `TAccessibilityManager.SetNativeLabelNames(False)` before installation to leave native input names to Windows or your application. Uninstall restores Windows naming for annotated inputs.
- After native list activity, deferred maintenance and the next ordinary idle can each walk the installed forms. A quiet burst measured two walks when the maintenance timer ran first. The ordinary idle forwards the application's idle handler before reconciling, so it can pick up a change made by that handler after the timer already ran.
- On Win64, destroying a focused `TAdvStringGrid` can raise an access violation in TMS `TAdvStringGrid.WMKillFocus`. The crash was reproduced without the framework. Move focus to another control before freeing the grid.
- On keyboard entry into the demo's initially unselected `Recent events` list, NVDA can speak the first row twice. Windows emits native focus events for both the list and the first item in both framework modes.
- Screen-reader speech varies by reader and settings. The UIA probe is automated proof of provider behavior; the NVDA checklist is the manual acceptance pass for spoken output.
- For HWND-backed controls whose native accessibility is intentionally preserved, an external `AutomationElement.FocusedElement` query can resolve the native Win32 proxy rather than the framework fragment. Validate framework-specific properties such as inferred `LabeledBy` through the framework provider tree or the external `AutomationFocusChanged` event sender; the native proxy's independent label heuristic is outside the framework's control.

## Masked text, announcements, and diagnostics

### Masked text protection and its two opt-ins

A single-text candidate is a `TCustomEdit` descendant or a control with a readable string or variant RTTI property named `Text`, `EditText`, `EditValue`, or `Value`. The RTTI route excludes descendants of `TCustomGrid`, `TCustomListBox`, `TCustomTreeView`, `TCustomListView`, and the corresponding TMS controls that display multiple items. Combo boxes qualify. Accepting child controls does not affect eligibility.

The framework protects a single-text candidate when its character or string `PasswordChar` contains a nonzero character or one of its Boolean `Password`, `IsPassword`, or `PasswordMode` properties is true. An existing HWND on the owning thread also qualifies if the window is an edit with the native `ES_PASSWORD` style or the window returns a nonzero answer to `EM_GETPASSWORDCHAR`. Stock forms, panels, group boxes, tab sheets, and page controls lack the qualifying text property and receive no password-character query.

A windowed composite control that exposes text and does not accept arbitrary child controls (no `csAcceptsControls`) inherits protection whenever a child window inside it is masked. A text control that does accept child controls inherits protection only when its own text is nonempty and exactly matches the text of a protected child edit window; if a container caption happens to equal that password, it is protected too. Because matching requires equal text, a container that forwards the inner password after a delay or transforms it (for example, by trimming whitespace) can expose partial text while typing or stale text after clearing; such a container must expose its own `PasswordChar` or `Password` property so the framework detects masking directly.

Both searches use existing child windows on the owning thread and cover up to two levels and 16 child controls or HWNDs in total. Native edit and rich edit windows count. For a custom composite that forwards a masked edit deeper than two levels or beyond 16 children, publish `PasswordChar` or `Password` on the composite itself. Grid roots never inherit masking or qualify as single-text candidates. The [TMS grid adapter](#tms-password-cells) applies the vendor rules to individual cells and their editors.

The framework hides masked values and names that echo protected text by default. The same policy applies to framework UIA and MSAA reads, change-event text, framework hints, and agent bridge output. Safe labels and instructions can still identify a password field. Framework shortcuts and mnemonics follow the masking rules for their sources and linked targets. Native HWND providers have their own behavior.

- For process-wide readback, set `MAXLOGIC_A11Y_EXPOSE_MASKED_TEXT` to `1` or `true` before the framework initializes. This allows masked readback through framework accessibility and bridge channels.
- For one bridge response, send the JSON Boolean `"includeMaskedText":true` with a full `form.map`, `provider.map`, `control.info`, or `controls.info` request. It allows readback in that response's `value` fields. Other fields such as `state.selectedText` and framework UIA and MSAA reads still follow the process policy. Geometry responses omit masked text and its metadata.

Either opt-in can expose clear text to recipients that record their output. Use synthetic data for readback tests.

### TMS password cells

Add `MaxLogic.Accessibility.TmsAdvStringGridAdapters` to your application's uses list to register the TMS password-cell policy. Linking the unit enables the policy with either the default VCL grid provider or the opt-in TMS provider. It checks password display rules, the default and column editor settings, `OnGetEditorType`, embedded password controls, and the active cell editor where TMS exposes it.

Framework names, values, property-change text, and hint announcements follow the masked-text rules. An application cell-description callback cannot provide a masked cell's accessible name unless process-wide readback is enabled. The request opt-in can return the masked cell's value through the bridge. The request opt-in leaves protected descriptions out of Name.

Set `OnIsPasswordCell` when a password editor is chosen only by a `GetCellEditor` override or an `edCustom` editor using an `EditLink`. The framework cannot infer that policy before editing. Detection during editing depends on which control TMS exposes through `CellEditor`. Live detection for a custom `EditLink` has not been verified. Without the adapter unit the framework cannot apply the vendor password rules. It still detects an active native password editor and, under the default policy, suppresses declared TMS heading text and TMS cell descriptions supplied by an application callback.

### Agent pipe limits

The local named pipe supports eight concurrent connections. A connection uses one slot and can send multiple requests in sequence. An idle client leaves the other slots available. If all eight slots are occupied, a new connection attempt gets Win32 `ERROR_PIPE_BUSY`.

VCL capture runs one request at a time. When capture is busy or an older request is waiting, the server immediately returns `errorCode: "bridge_busy"` unless the request opts in to waiting. Set the top-level JSON field `"admissionWaitMs"` to a positive integer to wait for admission in arrival order. The server caps the wait at 5,000 ms and returns `bridge_busy` if it expires. This wait has its own deadline and begins after the request is read.

Each JSON request may use up to 1 MiB (1,048,576 UTF-8 bytes) before its LF delimiter. A CR in a CRLF delimiter counts toward the limit. An oversized line receives `ok: false` and `errorCode: "request_too_large"` with a message giving the byte limit. Close the connection after reading the error. The server discards further input while waiting up to five seconds for that client to close.

The server allows five seconds for a complete request line, including the first line and subsequent lines on the same connection. Partial writes by the client do not renew the deadline. A pending response write also has a five-second deadline. Either timeout disconnects the stalled client and frees its slot. These deadlines apply to pipe I/O. [Agent bridge protocol](docs/agent-bridge.md)

### Programmatic announcements

Add `MaxLogic.Accessibility.Manager` to your uses list. From a form method on the VCL thread, call `TryAnnounce` with application-supplied status text after installing the form and after VCL has created its HWND.

```pascal
TAccessibilityManager.TryAnnounce(Self, 'Report saved.');
TAccessibilityManager.TryAnnounce(Self, 'Connection lost.', apUrgent, 'connection');
```

The simple overload uses `apNormal` and the activity ID `vcl-announcement`. A stable activity ID groups updates for the same activity. Normal priority requests most-recent processing. Urgent priority requests important most-recent processing. If the UIA notification API is unavailable, the framework uses a polite or assertive live-region event backed by the existing HWND. The event adds no persistent child to the UIA or MSAA tree.

The call returns `True` when UI Automation accepts the event. It returns `False` for an uninstalled or unavailable form, a form without an HWND, a call from another thread, no listening client, or publication failure. Empty strings, strings containing only whitespace and NULs, and strings longer than 4,096 UTF-16 code units are rejected. Accepted text is passed unchanged, and the call never creates an HWND. The in-process UIA tests verify event delivery. Speech, timing, and interruption depend on the screen reader and require manual verification.

### Name audit

Call `TAccessibilityScanner.AuditFormNames(MyForm)` on the VCL thread using `MaxLogic.Accessibility.Scanner`. This explicit call reviews text inputs, tab stops, and speed buttons. It visits hidden controls and inactive pages within the same budget. Inside a grid, the audit skips its in-place editor and the unnamed TMS editor pool and supporting controls owned by the grid. The audit identifies them by vendor class and a component owner chain that reaches the grid. Where the vendor fields have RTTI, the audit compares the stock scrollbars against the actual instances created by TMS. Application controls still count toward the audit, including ownerless controls and VCL edits and scrollbars owned by the grid. The default is 512 child controls. Pass a limit from 1 to 512 as the second argument. Read `ControlsExamined` and `Truncated` to see how much the audit covered, and allow for missing label candidates if the audit was truncated.

Each entry in `Issues` contains `ControlName`, `ControlClass`, and a `Kind` of `nakMissingName`, `nakFallbackName`, `nakAmbiguousLabel`, or `nakProtected`. The audit checks declared naming sources and, for text inputs, looks for an unambiguous linked or adjacent label under the same parent. It records protected controls even when process-wide masked readback is enabled. The report contains identifiers and reason codes only. The audit creates no HWNDs and reads no editable value as a name. It cannot verify what a native UIA or MSAA client reads.

## Native routing and window lifecycle

### Label naming for native edits, memos, lists, and trees

Native `TCustomEdit`, `TCustomMemo` (including `TCustomRichEdit`), `TListBox`, `TCheckListBox`, `TTreeView`, and `TListView` controls keep their standard Windows HWND accessibility providers while the framework annotates their MSAA and UI Automation accessible name through COM Dynamic Annotation on the VCL main thread.

- Explicit links always take precedence: a visible, nonempty `TLabel` linked via `FocusControl` (or `TLabeledEdit.EditLabel`) supplies the name.
- When no `FocusControl` link points to an edit, memo, list, or tree, the framework falls back to one unambiguous, unlinked, visible same-parent `TLabel` positioned directly to the left of or above the control.
- An explicit `FocusControl` link blocks adjacent-label inference even if the linked label is hidden, empty, or in another container, and a label linked to another control is never borrowed. Ambiguous or unusable candidates leave naming to Windows.
- `TComboBox` controls use explicit links on the outer HWND; windowed `TStaticText` labels rely on native Windows naming.
- Annotations bind lazily when VCL first creates the HWND, refresh on runtime changes, and clear cleanly on `TAccessibilityManager.Uninstall`. Call `TAccessibilityManager.SetNativeLabelNames(False)` before installation to disable native name annotation.

### Native memo routing

`TCustomMemo` descendants (including `TCustomRichEdit`) keep native Win32 HWND routing for `WM_GETOBJECT` (`UiaRootObjectId` and `OBJID_CLIENT`), keyboard focus, text/value access, help text, and direct UIA point lookup. The framework annotates the memo or rich edit HWND name from its linked or adjacent `TLabel` and sends no supplemental focus event or notification when it receives focus. Framework virtual line fragments remain in the semantic tree for hover, form-level MSAA hit testing, and agent-bridge inspection.

### Window re-creation behavior

When VCL re-creates the window handle of a hosted `TStringGrid`, described `TDrawGrid`, or opt-in `TAdvStringGrid` — or re-creates an ancestor container or owner form — the grid provider retains its semantic child items across the transient gap between `DestroyWnd` and `CreateWnd` without allocating a replacement HWND prematurely.

- While no HWND exists, stale handles are rejected cleanly (`WM_GETOBJECT` returns `0`, `IOleWindow.GetWindow` fails with `0`), UIA and MSAA continue resolving the retained items, and cells report `IsOffscreen = True` and `HasKeyboardFocus = False`.
- Once VCL creates the replacement HWND, UIA and MSAA rebind to it automatically.
- If the grid's replacement HWND holds keyboard focus after re-creation completes, the manager publishes a single UIA focus event for the current cell or row. If keyboard focus moved elsewhere — or sits in the grid's native in-place editor, which publishes its own native focus event — the framework publishes no grid focus event.
