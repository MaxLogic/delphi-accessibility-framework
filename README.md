# MaxLogic Delphi Accessibility Framework

AI-agent application control and screen-reader accessibility for Delphi 12 VCL applications.

Homepage: [maxlogic.eu open source](https://www.maxlogic.eu/en/open-source/?utm_source=github&utm_medium=readme&utm_campaign=delphi-accessibility-framework)

## Overview

The framework gives Windows VCL applications two complementary capabilities.

### AI agent application control

For most development teams, this is the more immediate day-to-day benefit. An opt-in application bridge gives AI agents a structured remote-control interface with a process-local view of VCL forms, controls, actions, geometry, values, and state. With mutations explicitly enabled, an agent can populate fields, change checked and selected state, invoke controls or named `TCustomAction` and `TMenuItem` commands, navigate focus, operate bridge-visible modal dialogs, and verify the result through bridge readback.

Routine automation uses pseudo-headless **Background Command Mode**, which does not activate the application, move the pointer, or synthesize mouse and keyboard input. **Foreground Input Mode** is available under an announced, bounded lease when a test specifically needs real mouse, keyboard, accelerator, IME, drag/drop, capture, or screen-reader behavior. See [Agent Bridge](#agent-bridge) for the protocol, helper commands, and safety model.

### Screen-reader accessibility

The accessibility layer exposes normally invisible or weakly exposed VCL controls through Microsoft UI Automation provider fragments attached to forms and returned through `WM_GETOBJECT`. It supplies names, values, relationships, roles, patterns, navigation, hit testing, focus, and change events while preserving native HWND accessibility where Windows already provides the correct semantics.

The two capabilities complement each other but prove different things: bridge readback verifies process-local application behavior, while external UIA and live screen-reader passes verify the accessibility boundary and spoken experience.

## Screen-reader installation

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

`TAccessibilityManager.Install(Application)` scans all current `Screen.Forms`, installs each form once, observes VCL hint and balloon hint activity, and hooks `Screen.OnActiveFormChange` so future active forms are discovered and installed. Existing `OnActiveFormChange` handlers are chained. Both `TAccessibilityManager.Install` and `TAccessibilityManager.Uninstall` are idempotent when repeated with the same active adapter registry.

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

Installed VCL form providers automatically reconcile controls added, removed, or reparented at runtime. Lookup, navigation, and hit testing reflect the current hierarchy without reinstalling the form, retained providers for removed controls become unavailable, controls may be freed before the next idle reconciliation without stale-cache access violations, and retained form/control providers release destroyed UIA HWND mappings before following replacement HWNDs created by VCL window recreation.

Call `TAccessibilityManager.Uninstall` to remove the framework hooks, hint observers, and installed form providers. The complex demo exposes this as an `Accessibility enabled` checkbox so manual NVDA testing can compare the framework-on and framework-off behavior in the same process.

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
- `TEdit`, `TLabeledEdit`, and `TComboBox`: UIA input fragments with associated label/name, value text, help text, and native window handles where applicable. `UIA_LabeledByPropertyId` returns the exact visible label provider for explicit `TCustomLabel.FocusControl` and `TLabeledEdit.EditLabel` relationships, or for one unambiguous adjacent same-parent label above or beside the input. Installed providers refresh that relationship after runtime association, movement, addition, removal, or reparenting. Accessible Name fallback is available when no label relationship applies. Native MSAA and UIA clients also get explicit non-windowed label names on the input HWND, including the outer HWND of both editable and noneditable combo boxes.
- `TCheckBox`: UIA checkbox fragment with caption-derived name, hint-derived help text, native window handle, Toggle support, and MSAA checkbutton state when reached through the framework tree. The manager preserves the real checkbox HWND accessibility path. On hover it also raises a UIA focus event from the framework provider and emits native HWND focus/state WinEvents, so screen readers can query state without framework-injected English state text.
- `TRadioButton`: UIA radio-button fragment with caption-derived name, hint-derived help text, native window handle, SelectionItem support, and MSAA radio-button selected state when reached through the framework tree. The manager preserves the real standalone radio-button HWND accessibility path. On hover it also raises a UIA focus event from the framework provider and emits native HWND focus/state WinEvents. Radio buttons intentionally do not expose TogglePattern.
- `TGroupBox` and `TRadioGroup`: UIA group fragments for named option regions. `TRadioGroup` internal button hover is routed to the framework radio-item provider instead of treating the private child buttons as standalone radio controls.
- `TPanel`: UIA pane when the panel has useful text or accessible children; decorative empty panels are omitted.
- `TPageControl` and `TTabSheet`: UIA tab/tab-item fragments for page-control tab headers.
- `TToolBar` and `TToolButton`: UIA toolbar/button fragments for toolbar commands.
- VCL action bars and custom action popup menus: selected commands are exposed as focused MSAA menu items and also raise caption-based UIA notifications during keyboard and pointer navigation, covering action-menu windows whose native MSAA client object has no usable item tree. MSAA resolves the child IDs in VCL's original focus events to the corresponding items, so each selection uses a single focus event. MSAA clients can query action-menu item locations and default actions by child ID and activate visible, enabled items.
- Generic `TGraphicControl`: text fallback for caption/text/hint-style controls.
- VCL hints expose control `Hint` as UIA `HelpText`. After `Install(Application)`, tooltips on observed forms raise a UIA notification on the first show and when the text changes. Timer refreshes with the same text stay silent until the hint is cancelled.
- Runtime properties: installed providers expose current Name, HelpText, Value, enabled/offscreen state, and bounds for supported VCL forms and controls, and publish corresponding UIA property changes and MSAA notifications when those effective values change. This includes status-bar HelpText and `TStringGrid`/opt-in `TAdvStringGrid` root Name and HelpText.
- VCL balloon hints announce the title and description together once the popup appears on an observed form. For hover, assign a `TBalloonHint` to `CustomHint`, enable `ShowHint` and set `Hint` to `Title|Description`. Direct calls from application code to `TCustomHint.ShowHint` or `TBalloonHint.ShowHint` are not announced automatically. For an explicit action, call `TAccessibilityManager.ShowBalloonHint(Control, BalloonHint)` to show and announce the balloon.
- `TMemo`: UIA edit provider with per-line mouse hit testing while keyboard caret navigation remains with the native edit behavior.
- `TListBox`: UIA list/list-item providers are available in the framework form tree for mouse hit testing and selection queries, while the real listbox HWND uses the native accessibility path for fast arrow-key item focus speech.
- `TStatusBar`: UIA status-bar provider using the visible simple-panel or panel text.
- `TStringGrid`: UIA DataGrid/DataItem providers for visible cells, per-cell hit testing, current-cell focus, hidden-cell omission, and runtime cell-value and row/column reconciliation.

Framework button Invoke posts a click to the VCL main thread's window message queue. Success means the message was posted. The click handler runs later, when the main thread dispatches posted messages. Pending clicks are discarded on uninstall or framework finalization, or if their target disconnects or becomes unreachable. Exceptions in the click handler go to VCL's `Application.HandleException`, outside the automation call. MSAA button default actions routed through Invoke follow the same timing. Toggle and selection actions are synchronous.

If adapter or application code raises during a framework UIA or MSAA request, the provider logs the exception, clears any partial outputs and returns `E_UNEXPECTED`. A failed framework `WM_GETOBJECT` handout can fall back to the previous window procedure.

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
  MaxLogic.Accessibility.Scanner,
  MaxLogic.Accessibility.TmsAdvStringGridAdapters,
  MaxLogic.Accessibility.VclAdapters;

lProvider := TAccessibilityVclProviderBuilder.BuildForm(
  Form,
  TAccessibilityAdapterRegistry.Compose([
    TAccessibilityVclAdapters.RegisterDefaultAdapters,
    TAccessibilityTmsAdvStringGridAdapters.RegisterAdapters
  ]));
```

The opt-in TMS registrar adds only `TAdvStringGrid` DataGrid/DataItem support: stripped HTML text, wide text fallback, per-cell hit testing, current-cell focus, hidden column and hidden row remapping, visible representatives for merged ranges whose base row or column is hidden, merged-cell spans that count visible coordinates, fully hidden merge omission, scrolled-cell pruning, and runtime cell-value and row/column reconciliation. `TAccessibilityAdapterRegistry.Compose` registers exactly the explicitly listed registrar set; include `TAccessibilityVclAdapters.RegisterDefaultAdapters` when the explicit registry also needs the defaults.

When `TAdvStringGrid` synchronizes row or column selection through `SyncGrid`, or uses `MouseActions.DisjunctRowSelect`, one UIA cell selection can call `OnCellChanging` twice. If the application rejects a move, the adapter attempts to restore selection and scroll position for the source and each surviving grid in the synchronization chain. Restoring a VCL peer's current cell calls its usual `OnSelectCell` and `OnClick` handlers. `E_FAIL` reports a rejected request. `E_ABORT` reports that a restore failed. With diagnostics enabled, the framework logs failed restores and peers destroyed during rollback.

#### Declared grid headers

Declare headers on each grid that uses fixed cells as headings. Call the API on the VCL thread after setting `FixedRows` and `FixedCols`. Pass zero-based fixed row indices for column headers and zero-based fixed column indices for row headers.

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

MaxLogicFoundation is independent. The framework can be used without MaxLogicFoundation, and MaxLogicFoundation does not depend on this framework.

## Native Fallback

The manager only returns framework providers for controls that are part of the framework scan tree or for non-focusable containers needed to hit-test descendant providers. Focusable windowed controls without a framework adapter are left unhooked so their native `WM_GETOBJECT`/MSAA/UIA implementation answers screen readers. Standard VCL `TCheckBox`, standalone `TRadioButton`, `TListBox`, and `TCheckListBox` controls use their native HWND accessibility path alongside framework provider fragments for form-tree traversal; their child window hook observes hover/focus but does not answer `WM_GETOBJECT` for those native-HWND paths.

For controls such as `TVirtualStringTree` that already provide their own accessibility, do not register a framework adapter unless the framework is meant to replace that native tree. If a custom adapter is registered, it becomes the explicit accessibility surface for that control.

Negative hover caching is conservative for custom providers. Built-in form, panel, and group-box providers implement `IAccessibilityVclHoverGeometryPartition` only when their direct VCL child rectangles fully describe every possible hover target. A custom provider with virtual or non-VCL children should not implement this optional interface. A custom provider may opt in by implementing it and returning `True` only when the same direct-child geometry guarantee holds; otherwise the manager resolves every hover point so virtual targets cannot be hidden by a stale miss.

## Programmatic announcements

Call `TAccessibilityManager.TryAnnounce` on the VCL thread with an installed form and a status message supplied by the application.

```pascal
uses
  MaxLogic.Accessibility.Manager;

// In a form method, after installing accessibility.
if TAccessibilityManager.TryAnnounce(Self, 'Report saved.') then
begin
  // UI Automation accepted the event.
end;

TAccessibilityManager.TryAnnounce(Self, 'Connection lost.', apUrgent, 'connection');
```

The simple call uses `apNormal` and the activity ID `vcl-announcement`. The priority overload also defaults to that activity ID. Supply a stable ID to group updates that belong to the same activity. Normal priority asks UI Automation to process the most recent announcement. Urgent priority requests important processing. If the notification API is unavailable, the framework raises a polite or assertive live-region event from a sender backed by the form HWND. The announcement adds no child to the UIA or MSAA tree. The screen reader decides whether to speak or interrupt.

The Boolean result is true when a UI Automation event was raised. An unavailable form or listener, a call from another thread, and publication failure return false. Text containing only whitespace or NUL characters returns false, as does text longer than 4,096 UTF-16 code units. The framework sends accepted text unchanged and creates no hint. Diagnostics record the text length when publication raises an exception.

## Diagnostics

### Accessible-name audit

Call `TAccessibilityScanner.AuditFormNames(Form)` on the VCL thread to review the naming of a form's text inputs, tab stops, and speed buttons. Use `MaxLogic.Accessibility.Scanner` and read the returned `Issues` array. It contains component names, class names, and reason codes for missing names, fallback names, ambiguous labels, and protected controls. Review fallback and ambiguous names in context. The audit recognizes intentional captions and explicit names. For text inputs, it also recognizes unambiguous linked or adjacent labels with the same parent.

Each explicit call examines at most 512 child controls and can take a lower limit as its second argument. `ControlsExamined` and `Truncated` indicate how much of the form was checked. The audit includes hidden controls and inactive pages. It uses VCL naming properties and label relationships and creates no window handles. It does not verify native UIA or MSAA properties or use an editable value as a name. A truncated report can omit labels and controls. The report exports only component names, class names, and reason codes.

The `providerCallsOffMainThread` field in the provider metrics JSON is the cumulative number of off-main UI Automation provider calls for the lifetime of the process. It stays active with timing metrics disabled and survives timing metric resets, so a new measurement preserves earlier violations. Diagnostics logs the first violation observed while logging is enabled.

### Agent Bridge

`MaxLogic.Accessibility.AgentBridge` exposes a JSON command executor for diagnostic automation. It supports a protocol-v2 `hello` probe, visible form listing, `form.map` snapshots with generation-qualified refs such as `@s12a1`, VCL coordinate hit testing, atomic named targets, and gated semantic mutations including `control.invoke`, `action.invoke`, `control.setText`, `control.setChecked`, and `control.select`. For fast automation coordinate discovery, `form.map` also supports `detail:"geometry"` with `visibleOnly:true`, returning process-local VCL roles, handles, rectangles, and target points without UIA traversal or accessibility/text-state scanning.

The framework treats a control as masked when it uses a native password edit style or character, has a nonempty `PasswordChar`, or enables a Boolean `Password`, `IsPassword`, or `PasswordMode` property exposed through RTTI. A composite can inherit masking from an inner edit if it has a readable RTTI `Text`, `EditText`, `EditValue`, or `Value` property, already hosts a child window, and does not set `csAcceptsControls`. The framework checks up to two levels and 16 child controls or windows in total on the owning thread. The framework checks a control's own native and RTTI mask indicators regardless of `csAcceptsControls`. Containers with `csAcceptsControls` keep their own captions when a hosted edit alone is masked. Composites with `csAcceptsControls`, such as `TCurvyCombo` and `TTMSFNCEditButton`, must expose their own RTTI `PasswordChar` or `Password` to protect forwarded text. The same applies to composites with deeper, larger, or unusual child layouts. By default the framework hides masked values, names and hints that echo the masked text, and text in change-event payloads. For test processes, set `MAXLOGIC_A11Y_EXPOSE_MASKED_TEXT` to `1` or `true` before loading the framework to allow readback across its accessibility and bridge channels. A full bridge request can instead set `"includeMaskedText":true` to return the masked value in that response. Both options expose clear text to their recipients and any system that records the output. Use synthetic data. A live native password edit follows the same policy when used as an in-place grid editor. TMS password-cell protection requires linking `MaxLogic.Accessibility.TmsAdvStringGridAdapters`. The unit protects password cell names, values, and framework hints even when the application uses the default VCL provider. It checks published default and column editor settings, password display rules, `OnGetEditorType`, and embedded password controls. The framework cannot infer password editors selected solely by application overrides of `GetCellEditor` or by an `edCustom` editor that uses an `EditLink`. Set `OnIsPasswordCell` for these cells so they are protected before editing. Detection of a masked `EditLink` control while editing depends on what TMS exposes through `CellEditor` and has not been verified. Boundary diagnostics record the failed operation, exception class and message. A masked provider logs a fixed placeholder in place of its exception message unless process readback is enabled. Ordinary edit values preserve their text exactly, and `TextHint` appears in HelpText.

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

`MaxLogic.Accessibility.AgentBridge.PipeServer` provides the built-in local named pipe transport. `TAccessibilityAgentBridgePipeServer.Start` opens a process-specific pipe by default, accepts one or more sequential UTF-8 JSON request lines per connection, marshals each command onto the VCL main thread, and returns one UTF-8 JSON response line per request. `Start` and `Stop` are idempotent for the same pipe name.

Applications can expose the core executor through their own pipe, local HTTP endpoint, or debug window-message handler and call `TAccessibilityAgentBridge.Execute` on the VCL main thread. Mutations are disabled by default and require `TAccessibilityAgentBridge.SetMutationEnabled(True)`.

See `docs\agent-bridge.md` for the command contract.

Canonical commands:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run-uia-probe.ps1 -Scenario All
```

An unfiltered `scripts/test.ps1` run includes the grid compatibility executable, which links TMS VCL UI Pack and uses the framework's default adapters. A filtered run selects tests from the main DUnitX executable.

UIA probe scenarios:

- `BasicVclControls`: labels, buttons, speed buttons, checkboxes, panels, generic graphic controls, explicit/`TLabeledEdit`/inferred `LabeledBy` relationships, ambiguous and unlabeled rejection, and decorative-control omission.
- `Hints`: help text, visible hint notifications, duplicate throttling, and balloon hint notifications.
- `MemoListStatus`: manager-installed memo line hit testing, listbox item provider coverage through the framework tree, native-HWND listbox focus speech, and statusbar text hover.
- `TStringGridCells`: VCL `TStringGrid` DataGrid provider, visible cell providers, per-cell hit testing, current-cell focus, hidden-cell omission, and cell-only names.
- `TAdvStringGridCells`: opt-in TMS `TAdvStringGrid` DataGrid provider, stripped HTML text, wide text fallback, hidden-base merged-cell text and spans, GridItem coordinates, per-cell hit testing, focus, fully hidden merge omission, hidden row/column remapping, hidden-cell omission, and scrolled-cell pruning.

The complex demo's `Dynamic content` tab also provides a deterministic `Next runtime sync step` walkthrough for live NVDA correlation. Its isolated steps cover runtime form/control properties, control add/reparent/remove, explicit/inferred/`TLabeledEdit` relationship changes, `TStringGrid` and `TAdvStringGrid` value/shape changes, and control/form HWND recreation. See `docs\nvda-checklist.md` for the expected sequence.

See also:

- `docs\uia-probe.md`
- `docs\nvda-checklist.md`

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
- Native name annotation requires COM to be initialized on the VCL main thread. It uses a visible, nonempty `TLabel` with `FocusControl` pointing to the input, or the input's bound `TLabeledEdit.EditLabel`. The framework uses geometrically inferred relationships only on its own fragments. Windowed `TStaticText` labels use Windows naming rules. The framework provider supplies names for `TMemo` and `TRichEdit` without native annotation. If your application supplies its own native names, call `TAccessibilityManager.SetNativeLabelNames(False)` before installation. Uninstall restores Windows naming for the annotated inputs.
- On keyboard entry into the demo's initially unselected `Recent events` list, NVDA can speak the first row twice. Windows emits native focus events for both the list and the first item in both framework modes.
- Screen-reader speech varies by reader and settings. The UIA probe is automated proof of provider behavior; the NVDA checklist is the manual acceptance pass for spoken output.
- For HWND-backed controls whose native accessibility is intentionally preserved, an external `AutomationElement.FocusedElement` query can resolve the native Win32 proxy rather than the framework fragment. Validate framework-specific properties such as inferred `LabeledBy` through the framework provider tree or the external `AutomationFocusChanged` event sender; the native proxy's independent label heuristic is outside the framework's control.
