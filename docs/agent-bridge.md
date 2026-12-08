# Agent Bridge

`MaxLogic.Accessibility.AgentBridge` exposes a small JSON command executor for diagnostic automation. When an application installs the bridge and enables mutations, Background Command Mode is the default for routine testing: the agent can inspect and drive VCL behavior without activating the application or taking the user's mouse and keyboard.

The core executor does not start a transport by itself. Applications can either call `TAccessibilityAgentBridge.Execute` from their own transport on the VCL main thread, or opt in to the built-in named pipe transport from `MaxLogic.Accessibility.AgentBridge.PipeServer`.

## Purpose Boundaries

This repository now serves three separate purposes:

- screen-reader accessibility for Delphi VCL applications, with NVDA as the primary practical target
- application control bridge support for Delphi VCL applications that opt in to framework diagnostics
- agent desktop-control skill guidance for driving Windows applications through UIA, Win32 messages, screenshots, OS input, and the MaxLogic bridge when available

Those purposes share code and evidence, but they should not be collapsed into one concept. Foreground and background are automation modes; they are not screen-reader modes.

| Mode | Normal use | Evidence boundary |
| --- | --- | --- |
| **Background Command Mode** | Default day-to-day bridge-enabled inspection, editing, selection, invocation, focus, tab navigation, and modal workflows | Process-local application/VCL behavior; not human-equivalent input, external UIA, or NVDA proof |
| **Foreground Input Mode** | Actual mouse, keyboard, accelerator, menu, IME, drag/drop, capture, and screen-reader behavior | Announced leased OS input; UIA and NVDA still require their own observations |

Screenshots belong to the desktop-control helper first, not to the Delphi accessibility framework. The bridge provides reliable process-local metadata such as form handles, screen rectangles, client geometry, DPI, and control target points so an agent does not need to depend on UIA for coordinates when UIA is the thing under test.

## Named Pipe Transport

For local diagnostic automation, add the pipe server unit and start it after the VCL application has initialized:

```delphi
uses
  MaxLogic.Accessibility.AgentBridge.PipeServer;

begin
  TAccessibilityAgentBridgePipeServer.Start;
  try
    Application.Run;
  finally
    TAccessibilityAgentBridgePipeServer.Stop;
  end;
end;
```

Calling `Start` again with the same name leaves a healthy pool running. Calling `Stop` again after shutdown has no effect. The server logs unexpected worker exits. A same-name `Start` after a worker exits rebuilds the pool and disconnects its remaining clients. `Stop` signals and joins the pipe workers. See [Threading](#threading) for how that affects pending captures, running captures, and accepted invoke operations. The default pipe name is process-specific and available through `TAccessibilityAgentBridgePipeServer.DefaultPipeName`; the active pipe path is `\\.\pipe\` plus `TAccessibilityAgentBridgePipeServer.PipeName`.

The local pipe keeps eight reusable instances open from startup to shutdown. Each instance uses one worker and serves one client at a time. An idle client occupies one slot, and another client can use a free slot without waiting for that connection to time out. While all eight slots are occupied, a ninth client gets `ERROR_PIPE_BUSY` from `CreateFile`. The server has no application-side connection queue. Use `WaitNamedPipe` with a bounded timeout and retry the open within that deadline. Availability can change between the wait and the open. The server rejects remote clients. If another server holds the name, `Start` raises `Could not start agent bridge pipe server: Pipe name already in use: "<name>".`

The pipe protocol is one UTF-8 JSON object per line in, one UTF-8 JSON object per line out. The connection worker parses the request, serializes the detached response tree, and writes one response line before reading the next request. VCL and provider capture and detached response-tree construction run on the VCL main thread. A client may send one request and close, or keep the connection open for a sequential request/response batch.

A request line may contain up to 1 MiB (1,048,576 UTF-8 bytes) before the LF delimiter. A CR in a CRLF delimiter counts toward that limit. The limit includes the JSON envelope and escaped text in a `control.setText` request. When the line exceeds the limit, the server sends a JSON response with `ok: false`, `protocolVersion`, `errorCode: "request_too_large"`, and `message`. Clients should close the connection after reading the error. The server waits up to five seconds for the client to close and discards further input during that time.

A connected client has five seconds to send a complete line once the server starts reading, including for the first line and between responses. Partial input does not reset the deadline. A pending response write also has a five-second deadline. On either I/O timeout the worker disconnects the client and accepts another connection on the same pipe name.

When a VCL capture holds admission or an older request is queued, a request that does not wait gets an immediate reply with `ok: false`, `protocolVersion`, `errorCode: "bridge_busy"`, and `message`. The command has not run. A request can include a top-level `"admissionWaitMs": 1000` to wait up to that many milliseconds for admission. Use a non-negative integer. Omit it or use zero for an immediate response when busy. The server admits queued requests in the order they entered the queue. It caps the wait at 5,000 ms and returns `bridge_busy` if it expires. The request-line read deadline ends when the line is read. An opted-in wait uses its own deadline.

Set a client-side read deadline. The admission wait only covers access to the capture slot. Once admitted, a request relies on the VCL thread to start and finish its capture. The bundled Python client's direct requests and batches use `--timeout-ms` across connection, writes, and reads. The automatic bridge probes for `fast-map` and `fast-semantic-map` fall back as soon as the bridge replies busy or the probe times out.

For legacy applications with their own existing shutdown flow, the longer explicit form is fine:

```delphi
TAccessibilityAgentBridgePipeServer.Start('MyApp.AccessibilityBridge');
try
  TAccessibilityManager.Install(Application);
  try
    Application.Run;
  finally
    TAccessibilityManager.Uninstall;
  end;
finally
  TAccessibilityAgentBridgePipeServer.Stop;
end;
```

Mutation commands still require `TAccessibilityAgentBridge.SetMutationEnabled(True)`.

## Demo Diagnostic Switch

The complex demo exposes the bridge only when started with an explicit diagnostic switch:

```powershell
.\bin\Win32\Debug\AccessibilityComplexDemo.exe --a11y-agent-bridge --a11y-agent-bridge-pipe=MaxLogicAccessibilityDemo
```

Add `--a11y-agent-bridge-mutations` only when the automation run should use bridge mutation commands. Without that switch, the demo still allows snapshots and hit testing, but mutation commands remain disabled. The demo stops the pipe server before uninstalling the accessibility framework when `Application.Run` exits.

Verbose file diagnostics are a separate opt-in and are not enabled merely because the bridge is active:

```powershell
.\bin\Win32\Debug\AccessibilityComplexDemo.exe --a11y-diagnostics
```

The switch creates a fresh `AccessibilityComplexDemo.a11y.log` beside the executable. Log calls enqueue to a bounded background writer instead of performing file I/O on the VCL or UIA caller thread. Each run is capped at 8 MiB, queue or size-limit drops are summarized in the log, and the active file permits readers that share read and write access. The demo drains and closes diagnostics during its normal shutdown path.

## Handshake

```json
{"cmd":"hello"}
```

The response includes `ok`, `protocolVersion`, `frameworkName`, `processId`, `mutationEnabled`, and `capabilities`. Protocol version 2 advertises `background-command-mode`, `snapshot-refs-v2`, `atomic-control-targets`, `action-invoke`, `control-properties`, `app-commands`, `checklist-set-checked`, and `form-layout-check`. Typed mutation helpers require version 2, enabled mutations, and `background-command-mode` before sending the mutation. Targeted control helpers additionally require `snapshot-refs-v2` for a ref target shape or `atomic-control-targets` for a form-name/form-handle target shape. `bridge-action-invoke` requires `action-invoke`; property helpers require `control-properties`; application command helpers require `app-commands`; indexed `TCheckListBox` state updates require `checklist-set-checked`; `bridge-layout-check` requires `form-layout-check`; tab and operation-status commands need no target capability.

Protocol version 2 introduces intentional protocol-version-2 compatibility breaks: snapshot refs are generation-qualified as `@s<snapshotId>a<index>`, every mutation invalidates the current snapshot, protocol-v2 refs, atomic targets, and operation-status Boolean fields use strict JSON types, and atomic named targets reject duplicate, hidden, disabled, destroyed, or ambiguous controls. There is no hidden v1 emulation mode. An older or incompatible bridge is a reported command-mode blocker; automation must not silently switch to Foreground Input Mode. Raw `bridge-request` remains the deliberate escape hatch for an operator who intentionally targets an older bridge. Read-only generic UIA/Win32 inspection may continue only when it independently satisfies the task.

For control mutations and `action.invoke`, `target.formHandle` must be a nonzero JSON integer. A quoted handle returns `invalid_request`. The bridge resolves it only against current forms with an allocated HWND. An unmatched number returns `form_not_found`.

The desktop-control helper exposes `bridge-invoke`, `bridge-action-invoke`, `bridge-operation-status`, `bridge-set-text`, `bridge-set-checked`, `bridge-select`, `bridge-focus`, and `bridge-tab`. Each typed mutation performs the handshake before mutation and validates `protocolVersion`, `driveMode`, and the response command.

## Snapshots

```json
{"cmd":"forms.list"}
{"cmd":"window.info","target":"focused"}
{"cmd":"window.info","target":"handle","handle":123456}
{"cmd":"window.info","target":"name","name":"MainForm"}
{"cmd":"form.map","target":"focused"}
{"cmd":"form.map","target":"focused","includeAccessibility":false}
{"cmd":"form.map","target":"focused","includeAccessibility":false,"visibleOnly":true}
{"cmd":"form.map","target":"focused","detail":"geometry","visibleOnly":true}
{"cmd":"form.map","target":"handle","handle":123456}
{"cmd":"form.map","target":"name","name":"MainForm"}
{"cmd":"form.layoutCheck","form":"MainForm","ppis":[144,192]}
{"cmd":"form.layoutCheck","form":"*","ppis":[]}
{"cmd":"provider.map","target":"focused","detail":"full","maxDepth":3,"maxChildren":200}
{"cmd":"control.info","ref":"@s12a2"}
{"cmd":"control.info","ref":"@s12a2","includeAccessibility":true}
{"cmd":"controls.info","refs":["@s12a1","@s12a2","@s12a3"]}
{"cmd":"control.resolve","target":{"formName":"MainForm","controlName":"SaveButton"},"detail":"target"}
{"cmd":"control.resolve","ref":"@s12a2","detail":"target"}
{"cmd":"control.getProperty","target":{"formName":"MainForm","controlName":"SaveButton"},"name":"Font.Size"}
{"cmd":"app.commands"}
{"cmd":"hitTest","x":500,"y":300}
```

`window.info` returns the selected form's name, class, caption, visibility, enabled and active state, native handle, `screenRect`, `clientRect`, `clientScreenRect`, `pixelsPerInch`, and `windowState`. Use this before taking screenshots or doing coordinate-sensitive automation because it reports process-local VCL geometry.

When a form publishes a string property named `AgentGuide`, `forms.list` and `form.map` (`form.guide`) include its value as `guide` (application-supplied data for the agent). Forms without a published `AgentGuide` string property omit `guide`.

`control.getProperty` reads one published RTTI property (`value`, `kind`) of a resolved control or form (omit `controlName` or pass `""` to address the form itself). Up to one dotted level (`Font.Size`) is supported. Event properties return `ClassName.MethodName` or `null`. Unknown property names fail with `property_not_found` and include `availableProperties`. String properties directly on a masked control follow the same masking policy and `includeMaskedText` opt-in as `control.info`.

`app.commands` lists application-registered commands (`name`, `description`) added via `TAccessibilityAgentBridge.RegisterCommand`.

`form.layoutCheck` checks one resolved form (`target`/`name`/`handle`, or `form:"MainForm"`) or all visible named forms (`form:"*"`) at their current PPI and at each requested PPI in `ppis` (default `[144, 192]`, allowed `96..480`). Checking only the current layout (`ppis:[]` or only the form's current `PixelsPerInch`) performs no mutation and works even when mutations are disabled. Checking any non-current PPI is mutation-gated (`mutation_disabled` when mutations are off), runs synchronously on the VCL main thread (`mayBlockSynchronously:true`), calls `ScaleForPPI` so `Align`, `Anchors`, `AutoSize`, and `OnResize` participate, restores the original PPI afterwards, invalidates the snapshot, and reports any post-restore bounds/PPI `drift` per form rather than hiding it. Findings report `OUTSIDE` (visible control extends beyond its parent's client area), `OVERLAP` (visible siblings intersect at a scaled PPI but not at the original layout), and `TEXT_WIDE` / `TEXT_TALL` (scaled-font text extent exceeds client width/height for fixed `TCustomLabel` without `WordWrap`/`AutoSize`, `TCustomButton`, `TSpeedButton`, `TCustomCheckBox`, `TRadioButton`, and `TCustomStaticText`), with form, control name/path, class, PPI, rects, and measured vs. available sizes.

`form.map` returns opaque generation-qualified refs such as `@s12a0`, `@s12a1`, and `@s12a2`. Refs are scoped to one snapshot and become stale after a new map or any mutation, like browser automation element refs. Controls include VCL name, class, UIA-equivalent control type, caption, value, hint, accessible name/help text, enabled/visible/focus state, tab metadata, native handle, role-specific native state such as checkbox toggle state or selected list item, screen rectangle, and a center target point. `handle` is `0` when a control has not allocated a HWND yet; the bridge does not create hidden or lazy control windows just to report a snapshot.

Full `form.map`, `provider.map`, `control.info`, and `controls.info` requests accept the JSON boolean `"includeMaskedText":true`. This returns the masked control’s actual text in `value` for that response. Other fields, including `state.selectedText`, retain the process-wide masking policy. Full entries for VCL edits, detected masked wrappers and password grid cells report `isPassword`. In `form.map` and control information, a string grid reports its current cell in `value`. For a protected cell, the entry carries `isPassword:true` and `value` follows the readback policy. TMS grids require the TMS adapter unit for this field. In `provider.map`, each cell has its own entry and the grid itself has no password flag. Geometry requests omit these fields. The process option `MAXLOGIC_A11Y_EXPOSE_MASKED_TEXT=1` or `true` also enables masked readback, including through the named pipe. Successful opt-in responses contain clear text and can be recorded by the client. Use synthetic data.

See [Masked text protection and its two opt-ins](../README.md#masked-text-protection-and-its-two-opt-ins).

`includeAccessibility` defaults to `true`. Set it to `false` for high-speed native VCL coordinate/state discovery: the bridge skips the accessibility scanner and returns process-local VCL fields only, with `accessibleName` and `helpText` blank. Use the default full snapshot when validating accessible naming, label association, or screen-reader-facing metadata.

`visibleOnly` defaults to `false`. Set it to `true` when an automation run only needs controls in the currently visible active form state. The bridge skips hidden controls and inactive tab-sheet descendants, reducing snapshot size and JSON work on large tabbed legacy forms.

`detail` defaults to `full`. Set it to `geometry` for the cheapest control-targeting map: the bridge returns refs, names, classes, UIA-equivalent role IDs/names, enabled/visible/focus state, tab metadata, native handles, screen rectangles, and center target points. Geometry detail forces `includeAccessibility:false` and skips caption/value/hint reads, accessible-name/help-text scanning, and role-specific native state. Use it when automation only needs coordinates or control identity. Use `full` when the run needs captions, hints, values, checkbox/list state, or screen-reader-facing metadata.

`form.map` is bounded by default to depth 16, 500 children per parent, and 2,000 returned controls. Requests may lower those limits or raise them only up to depth 64, 2,000 children per parent, and 10,000 controls. The response reports `maxDepth`, `maxChildren`, `maxControls`, `controlCount`, `depthTruncated`, `childrenTruncated`, and `controlsTruncated`. These bounds cap bridge traversal and response construction. A full map with `includeAccessibility:true` still performs the accessibility scan before applying output bounds; use `detail:"geometry"` or `includeAccessibility:false` when an automation request does not need scanner metadata.

For framework-enabled VCL applications, prefer `form.map` with `detail:"geometry"` over an external UIA tree walk when the task is target discovery, coordinates, or background control. The bridge reads process-local VCL state through normal RTL/VCL APIs such as `ControlCount`, `Controls[]`, `HandleAllocated`, `ClientToScreen`, and direct control properties. It deliberately avoids RTTI on the fast geometry path; RTTI is only a fallback for less common properties where no cheap typed VCL access exists.

`provider.map` returns a capped in-process snapshot of the framework provider tree. Use it when automation or diagnostics need UIA-like semantic nodes, including virtual provider children such as visible listbox items, memo lines, radio-group items, and grid cells, but do not need to validate the external UIA client/provider boundary. It walks `IAccessibilityProviderChildAccess` directly and reads common properties from provider direct-access interfaces, so it avoids PowerShell/.NET UIAutomation startup, COM marshaling, TreeWalker `Navigate` calls, and per-property external UIA round trips. For forms already installed through `TAccessibilityManager`, it reuses the live provider tree and reports `providerTreeSource:"installed"`; otherwise it builds a temporary tree and reports `providerTreeSource:"transient"`. The response includes `source:"maxlogic-provider"`, `nodeCount`, timing fields, `screenRect`, UIA-equivalent control type fields, and VCL metadata such as `vclName`/`vclClassName` when a provider maps to a VCL control. `maxDepth` defaults to 3 and is capped at 16; `maxChildren` defaults to 200 and is capped at 2,000.

The desktop-control helper's `fast-semantic-map` command automatically tries the framework default pipe name and asks `provider.map` for a semantic provider-tree snapshot before falling back to cached external UIA. Its automatic probe uses up to 75 ms across connection, request, and reply. Use it when an agent needs UIA-like semantic discovery across arbitrary Windows applications: bridge-enabled VCL apps stay on process-local provider/RTL reads, while generic applications still get the normal UIA snapshot. Bridge responses include `mapSource:"maxlogic-provider"` and `semanticBypass:true`. Cached UIA fallback responses include `fallbackAttempts`, so diagnostics can show which bridge pipe was tried and why the process-local semantic bypass was not used.

The desktop-control helper's `fast-map` command automatically tries the framework default pipe name `MaxLogicAccessibilityAgentBridge.<processId>` before falling back to the generic Win32 map. It can derive the process id from `--pid`, a `--target handle` HWND, the focused window, or a `--title-contains` match. For PID and title-based discovery, it resolves the visible top-level HWND with native Win32 enumeration and sends that handle to `form.map`, so background automation can target the intended form without depending on foreground focus. The automatic probe allows up to 5 ms to connect, then defaults to 250 ms to send the request and read the reply. Set `--bridge-response-timeout-ms` to change the latter budget. `--timeout-ms` caps each budget. With an explicit `--pipe-name`, the normal command timeout covers connection, request, and reply. The default `fast-map` detail is `geometry`; use `fast-map --detail full` when a bridge-enabled VCL app needs visible captions, values, hints, roles, and native checked/selected/list state without walking UIA. Helper wall time is reported as `elapsedMs`; when the bridge is used, the original in-process bridge timing is preserved as `bridgeElapsedMs` and `bridgeElapsedTicks`. Use that command when the agent knows the process or window target but has not separately discovered the pipe name.

Use `control.info` after a geometry map when automation needs details for only one or a few controls. It resolves a current snapshot `ref` and returns the same process-local targeting fields plus caption, value, hint, and native role-specific state for that control only. `includeAccessibility` defaults to `false` for this command, so the common enrichment path uses direct VCL/RTL reads and RTTI fallbacks without scanning the whole form. Set `includeAccessibility:true` only when validating accessible names or help text.

For `TCustomDBGrid` / `TDBGrid` controls, link the optional adapter unit `MaxLogic.Accessibility.AgentBridge.DBGrid` (applications without database units do not need to link `Data.DB` or `Vcl.DBGrids`). Its initialization registers a grid reader with `TAccessibilityAgentBridge.RegisterGridReader` that reads only the grid's current record buffer (`DataLink.ActiveRecord` / `RecordCount` / `BufferCount`) and restores `ActiveRecord` without scrolling the dataset or triggering extra database I/O. In `control.info`, `controls.info`, and full `form.map`, `value` contains the visible column titles and buffered rows as tab-separated lines, and `state` includes `columns`, `rows`, and `currentRow` (`-1` with empty `rows` and empty `value` when the dataset is closed or empty). A column is treated as masked when the grid control itself is masked, when its `TField.EditMask` is non-empty, or when a host callback registered via `TAccessibilityDBGridBridge.RegisterFieldMaskPolicy` returns `True`; masked cells follow the standard masked-text policy and `includeMaskedText` opt-in.

Use `controls.info` after a geometry map when automation needs details for several known refs. It returns a `controls` array in request order and shares one focused-HWND read, one RTTI cache, and, when `includeAccessibility:true` is requested, one accessibility scan for the batch. The default remains `includeAccessibility:false`, so the fast path enriches selected controls through process-local VCL/RTL reads without UIA traversal.

Use `control.resolve` when automation already knows a VCL form and control name and does not need a complete form map. An identity lookup replaces the current snapshot and returns one fresh ref; a current-ref lookup retains the snapshot. The target response includes form/control identity, HWND and root HWND, DPI, current screen rectangle and center point, direct visibility/enabled state, effective `canFocus`, active-form state, MDI-child state, and validity. Re-resolve after activation, movement, modal transitions, or any mutation before using coordinates.

A UIA `TreeWalker` sample is still useful when validating what UIA exposes, but the node count is not the real cost. Even a small visible tree can trigger hundreds or thousands of client/provider boundary calls (`Navigate`, `GetPropertyValue`, `GetProviderOptions`, `GetRuntimeId`, and host-provider queries), plus helper process startup when the probe is launched from a one-shot script. Provider-hotspot elapsed ticks measure only our in-process callback work; if those ticks are tiny while the external sample is slow, the correct optimization is to bypass the UIA tree walk with `form.map`, `fast-semantic-map`, `provider.map`, or `win32-map --detail geometry`, not to micro-optimize Delphi property reads. If `fast-semantic-map` returns a slow cached UIA result, inspect `fallbackAttempts` before treating the result as the preferred path. When a UIA tree really must be sampled, start from the target HWND, cap branch breadth, and use the desktop-control helper's default cached `uia-map` path so .NET UIAutomation passes a `CacheRequest` into the TreeWalker child/sibling calls and reads common descendant properties from cache instead of reading `Current.Name`, `Current.ClassName`, and similar properties one by one in the traversal loop. Use `uia-map --plain` only when comparing or debugging the slower Python `uiautomation` traversal.

`hitTest` uses VCL control geometry from the current process, not UIA, and returns the matching snapshot ref. This is useful when UIA is the thing being tested and should not be the only coordinate source.

## Diagnostics

Provider-hotspot diagnostics can be enabled while an external UIA or Win32 probe drives the application:

```json
{"cmd":"diagnostics.providerHotspots.enable"}
{"cmd":"diagnostics.providerHotspots.reset"}
{"cmd":"diagnostics.providerHotspots"}
{"cmd":"diagnostics.providerHotspots.disable"}
```

`diagnostics.providerHotspots` returns the current metrics as JSON, including provider boundary call counts such as `providerNavigateCount`, `providerGetPropertyValueCount`, `providerGetRuntimeIdCount`, `providerGetBoundingRectangleCount`, and `providerGetHostRawElementProviderCount`, plus matching `...TotalElapsedTicks` fields. It also exposes focused provider hotspots such as `stringGridCellProbeCount`, `stringGridRowProbeCount`, `tmsAdvStringGridCellProbeCount`, `memoLineProbeCount`, `listBoxSelectionItemProbeCount`, `agentBridgeChildClientOriginProbeCount`, `agentBridgeFocusProbeCount`, `providerFocusAnnouncementTextLastElapsedTicks`, `providerNotificationLastElapsedTicks`, `managerRetainedHookPassivateCount`, `managerRetainedHookLinearScanCount`, `providerRuntimeIdBlockCopyCount`, `providerRuntimeIdBlockCopyElementCount`, and `providerRuntimeIdElementCopyCount`. Use this to separate expensive UIA client/provider round trips from cheap process-local VCL reads, and to distinguish speech text construction from UIA notification dispatch when focus or hover speech feels delayed.

Supplemental event fanout is available through these counters:

- `supplementalUiaEventCount`, split into automation, property-changed, notification, and structure-changed totals
- UIA automation splits for focus, selection, and other events
- UIA property splits for toggle state, selection state, and other properties
- `supplementalMsaaEventCount`, split into focus, state-change, selection, and other WinEvents

UIA counters record successful calls made through the framework event helpers. MSAA counters record framework attempts made through the central `NotifyWinEvent` wrapper because Win32 does not report delivery success. Native events emitted directly by VCL or Windows are outside these supplemental counters. Enable the metrics only for a measurement run, reset immediately before each interaction, read the snapshot after the interaction, and disable the metrics when finished. The disabled path performs no synchronous I/O; enabled collection uses the existing in-memory diagnostics lock.

## Mutations

Mutations are disabled by default:

```delphi
TAccessibilityAgentBridge.SetMutationEnabled(True);
```

Supported mutation commands:

```json
{"cmd":"control.focus","ref":"@s12a1"}
{"cmd":"control.setText","target":{"formName":"MainForm","controlName":"Edit1"},"text":"exact text"}
{"cmd":"control.setChecked","target":{"formName":"MainForm","controlName":"CheckBox1"},"checked":true}
{"cmd":"control.setChecked","target":{"formName":"MainForm","controlName":"CheckList1"},"index":1,"checked":true}
{"cmd":"control.setProperty","target":{"formName":"MainForm","controlName":"Edit1"},"name":"MaxLength","value":10}
{"cmd":"app.call","name":"demo.status","args":{}}
{"cmd":"control.select","target":{"formName":"MainForm","controlName":"ComboBox1"},"text":"Ready"}
{"cmd":"control.select","target":{"formName":"MainForm","controlName":"OptionsList"},"indices":[1,3]}
{"cmd":"control.invoke","target":{"formName":"MainForm","controlName":"ApplyButton"}}
{"cmd":"action.invoke","target":{"dataModuleName":"MainDataModule","componentName":"SaveAction"}}
{"cmd":"operation.status","operationId":"op1"}
{"cmd":"keyboard.tab"}
{"cmd":"control.click","ref":"@s12a2"}
{"cmd":"control.typeText","ref":"@s12a1","text":" appended text"}
```

Mutation responses include `snapshotInvalidated: true`, `mutationSemantics`, `humanEquivalent`, `userInputEventsGenerated`, and `mayBlockSynchronously`. Automation should resolve again after a mutation before making coordinate-sensitive decisions.

`control.invoke` queues one exact button-like control instance and immediately returns `operationId` with `status:"queued"`. Before clicking, the bridge checks that the same control is still attached to a current form and that it and its parents remain visible and enabled. An ineligible target fails with the corresponding eligibility error. Poll `operation.status` for `queued`, `running`, `succeeded`, or `failed`; a terminal read consumes the record by default. The typed `bridge-invoke` helper waits for and prints the consumed terminal result by default. Use `bridge-invoke --async` for a modal opener, discover the bridge-visible modal by form handle, invoke its dismiss button through the bridge, then read the opener with `bridge-operation-status`.

`action.invoke` queues one uniquely named `TCustomAction` or `TMenuItem` under exactly one owner selected by `formName`, `formHandle`, or `dataModuleName`. It calls the native VCL `Execute` or `Click` path without activating the application or synthesizing input. The exact component instance is observed until dispatch; destruction or loss of visibility/enabled state fails the operation without invoking a replacement. `bridge-action-invoke` uses the same default-wait and `--async` lifecycle as `bridge-invoke`.

`control.setChecked` supports stock VCL checkbox/radio semantics and indexed `TCustomCheckListBox` items (`index`, with `checked` or optional `state` of `"checked"`, `"unchecked"`, or `"grayed"` when `AllowGrayed` is enabled). Changing a checklist item fires `OnClickCheck` once and notifies the framework's MSAA/UIA state-change path; an idempotent request fires no event.

`control.setProperty` writes one writable published RTTI property (`string`, `char`, `integer`, `int64`, `boolean`, `enumeration` by name, `set` as `"[a,b]"`, `float`, or `TColor` by name or integer) up to one dotted level, returning `oldValue` and `newValue` and invalidating the snapshot. Read-only, object, event/method, and unsupported property kinds, as well as mismatched JSON value types, are refused before mutation. While a control is masked, writes to masking properties (`PasswordChar`, `Password`, `IsPassword`, `PasswordMode`) are refused with `masked_property_protected`.

`app.call` invokes a command registered with `TAccessibilityAgentBridge.RegisterCommand(aName, aDescription, aHandler)` synchronously on the VCL main thread with JSON `args`, reports `mayBlockSynchronously:true`, and returns its JSON `result`. Handlers must not open modal windows (a blocking handler holds capture admission across all connections, like `control.click`). The bridge takes ownership of the returned `TJSONValue`; a handler must return a newly owned value or `nil` and must never return `aArgs` or a value nested inside `aArgs`. Re-registering an existing name replaces the previous handler; `UnregisterCommand` removes it. Handler exceptions are caught and returned as `command_failed` with `exceptionClass` and `exceptionMessage` without reaching `Application.OnException`.

`control.select` supports a single-select list or combo by zero-based `index` or exact-case `text`. For a `TCustomListBox` with `MultiSelect=True`, use an `indices` or `texts` array to replace the complete selected set; an empty array clears it. Every array entry is validated before state changes, and text must resolve to exactly one item. Changed state runs the native VCL application event path once; an idempotent request runs no event. Unsupported or non-actionable controls fail before mutation.

`control.setText` and the historically named `control.typeText` both report `mutationSemantics:"raw-property-assignment"`. The latter appends to the original VCL `Text`, including ampersands, whitespace, and line breaks. Both commands report `userInputEventsGenerated:false`. Use guarded operating-system input when normal key processing is part of the proof.

The legacy `control.click` invokes VCL behavior synchronously and reports `mayBlockSynchronously:true`. A long capture or a synchronous click that opens a modal holds capture admission across all connections. Other requests receive `bridge_busy` or wait within their opted-in budget. Inspecting the modal through a second connection still requires admission. Use queued `control.invoke` for Background Command Mode or guarded operating-system input when the real foreground click is under test. `keyboard.tab` performs keyboard-equivalent VCL navigation but does not synthesize a Tab key.

A failed `control.focus` returns `focus_failed` with a fresh narrow `control` target, relevant `ancestors`, and a `recommendedFallback`. Treat it as a refusal: inspect disabled/hidden parent or form state, activate the reported root HWND, resolve again, and use a guarded OS click only when the refreshed target is actionable.

Framework mutations are application-control helpers. They are the preferred non-interfering path for routine bridge-enabled tests, but they do not replace Foreground Input Mode when real input behavior is the acceptance criterion.

## Agent-control safety boundary

Bridge evidence is not NVDA evidence. The bridge can prove native VCL state and help an agent control an application, but it does not observe or certify screen-reader speech. Audible desktop-control takeover and release announcements protect the human operator; they are not application accessibility output.

For foreground input, use the desktop-control helper's bounded `foreground-session` lease. Every activation, pointer, keyboard, and semantic OS-input command requires it; PID/HWND assertions alone are not authorization. Keep one session for one short logical interaction, pass its session ID to every real-input command, and renew it only around a bounded condition wait. The detached watchdog announces release if the lease expires or its controller exits.

After activation, movement, DPI changes, page changes, mutations, form creation, or modal transitions, refs and geometry expire. A capture on another connection can invalidate an element ref between two requests, including requests in a sequential batch. Resolve the target again and verify current root PID/HWND, visibility, enabled state, ownership, and foreground state immediately before input.

Use a queued modal opener when any bridge connection must inspect the resulting dialog. In Background Command Mode queue `control.invoke`, then discover and dismiss the modal through separate bridge requests. The default-wait dismiss invocation already consumes its terminal operation; consume only the asynchronous opener operation with `bridge-operation-status`. In Foreground Input Mode use guarded OS input when the click itself is under test. Raw `control.setText` and `control.typeText` remain property assignment; use guarded keyboard input when key processing is under test.

## Threading

`TAccessibilityAgentBridge.Execute` must be called on the VCL main thread. It returns `wrong_thread` for a worker-thread call. Custom transports must marshal the call to the VCL thread and keep VCL controls, provider interfaces, and scanner objects on that thread.

A worker acquires one shared admission token before queuing a VCL capture. At most one pipe capture can be queued or running across all connections. `SynchronizeBridgeCapture` calls `TThread.ForceQueue` and posts a `WM_NULL` wake message to the main thread. The queued callback owns admission through the end of capture work, including when it pumps messages or finishes after the worker stops waiting. Requests rejected during JSON parsing need no VCL capture.

The host must keep the VCL main thread servicing Delphi's `CheckSynchronize`. The normal VCL application loop and `TCustomForm.ShowModal` call `TApplication.HandleMessage`, which reaches `CheckSynchronize` through `TApplication.Idle` when the message queue is empty. VCL's `TApplication.WakeMainThread` also posts a `WM_NULL` to the application window, where `TApplication.WndProc` handles it. The bridge's additional thread wake helps the loop reach idle even if there is no application window. A custom loop must arrange equivalent processing. A host that does not service the synchronization queue can leave an admitted request waiting for dispatch until its client disconnects or the server stops.

`ExecuteInvoke` and `ExecuteActionInvoke` each use `TThread.ForceQueue` to schedule a separate `RunQueuedOperation` callback. An accepted operation is reported as queued. On Windows, a main-thread `TThread.WaitFor` calls `CheckSynchronize` when the RTL synchronization event is signaled. A pending capture or invoke can therefore run before that join returns. Avoid holding application state across a join if a queued callback could observe it before it is ready. The VCL modal loop can service bridge requests while an invoke is running. Use queued invocation for a modal opener so the same sequential pipe can receive a later dismiss request.

Pipe `Stop` signals one stop event before joining all eight workers with `WaitForSingleObject`. The joins do not dispatch Delphi callbacks. The workers cancel and drain pending overlapped accepts, reads and writes. A worker waiting for admission or for capture completion also checks for client disconnects. The worker checks the connection before queueing; the main-thread callback checks it again immediately before starting capture. If the client disconnects before execution starts, the command is dropped and its pipe slot is recycled. A disconnect after execution starts cannot undo the command. The same limit applies to client-side timeouts. Re-resolve or verify the result before retrying a mutation whose response was lost.

A worker waiting for capture admission exits when the stop event wins its wait. `TAgentBridgeCapture.WaitForCompletion` cancels a pending capture when the stop event wins, and the queued callback skips its VCL work. A running capture keeps its inputs and admission token until it exits, including across a restart on the same pipe name. Workers that observe shutdown exit without writing a response, disconnect and close their instances.

Accepted invoke operations have their own lifetime. `SetMutationEnabled(False)` and `TAccessibilityAgentBridgeState.Destroy` call `CancelPendingOperations`, which removes queued invoke callbacks and marks queued operations as failed. A running invoke can finish on its own. Stopping the pipe leaves previously accepted invokes in the bridge's operation registry. Any replacement for this dispatch mechanism requires separate design approval and must preserve the modal and shutdown behavior.

Responses produced by the request dispatcher include high-resolution phase telemetry:

- `parseElapsedMs` / `parseElapsedTicks`: request JSON parsing on the pipe worker
- `captureBuildElapsedMs` / `captureBuildElapsedTicks`: VCL/provider capture and detached response construction on the main thread
- `synchronizedElapsedMs` / `synchronizedElapsedTicks`: total work inside the synchronized callback, excluding time queued waiting for the VCL thread
- `serializationElapsedMs` / `serializationElapsedTicks`: detached response-body serialization on the pipe worker
- `elapsedMs` / `elapsedTicks`: parsing, capture admission wait, synchronization queue wait, synchronized work, and body serialization. It excludes pipe I/O and final timing-suffix construction
- `stopwatchFrequency`, `parseThreadId`, `captureThreadId`, and `serializationThreadId`: conversion and thread-ownership evidence

For direct `Execute` calls, capture and serialization both occur on the calling VCL thread. For pipe requests, `captureThreadId` must be the VCL main thread and `parseThreadId`/`serializationThreadId` must be the pipe worker.
