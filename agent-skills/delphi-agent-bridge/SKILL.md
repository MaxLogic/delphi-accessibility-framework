---
name: delphi-agent-bridge
description: Inspect and drive a running Delphi VCL application through the MaxLogic agent bridge (pipe MaxLogicAccessibilityAgentBridge.<pid>) without activating its window or sending mouse or keyboard input. Map forms and controls, read state, set text, checked state and selection, invoke buttons, actions and menu items, dismiss dialogs, check high-DPI layout. Use when testing, automating or verifying a Delphi app that hosts the bridge. For real input or apps without the bridge, use the harness's computer use.
metadata:
  author: Pawel Piotrowski
---

# Delphi Agent Bridge

The bridge is an opt-in JSON command executor inside a Delphi VCL application
(`MaxLogic.Accessibility.AgentBridge`), reached over a local named pipe. It reads
and changes VCL state in-process, so no command activates the window, moves the
pointer, or sends keys.

This skill covers only the bridge, native-dialog handling, and a few read-only
inspection helpers. For real mouse or keyboard input, or an application without
a bridge, use the harness's computer use and say so in the report: real input
and bridge commands are different kinds of evidence.

## Helper

Run `scripts/delphi_agent_bridge.py` (relative to this skill directory) with
Windows Python. It needs only the standard library; cached UIA inspection also
uses Windows PowerShell/.NET, and only `uia-map --plain` needs the `uiautomation`
package (`python -m pip install uiautomation`). Every command prints one JSON
object. Treat a nonzero exit code or `ok:false` as failure, and read the returned
state before a dependent step.

Read [commands and examples](references/commands.md) when choosing arguments; use
`<command> --help` for less common options. The wire protocol is documented in
`docs/agent-bridge.md` of the delphi-accessibility-framework repository, which
also holds this skill.

## Connect

1. Find the pipe: `bridge-targets` lists pipes with the default name
   `MaxLogicAccessibilityAgentBridge.<pid>`, with PID and executable (`--probe`
   adds each handshake). It cannot list a custom pipe name; when the application
   configures its own, take the name from the project's documentation or launch
   arguments.
2. Handshake: `probe-bridge --pipe-name PIPE` reports `protocolVersion`,
   `mutationEnabled` and `capabilities`.
3. A pipe that is neither listed nor answering the probe means the application
   runs without its bridge. Check the project's documentation for the switch or
   build setting that enables the bridge and its mutations, then restart the
   application if the task allows.

Typed mutation commands check the handshake themselves and refuse when a
requirement is missing:

| Command needs | Requirement |
| --- | --- |
| Any typed mutation | Protocol version 2, `mutationEnabled:true`, `background-command-mode` |
| `--ref` target of a control or property command | `snapshot-refs-v2` |
| `--form-name` / `--form-hwnd` target of a control or property command | `atomic-control-targets` |
| `bridge-action-invoke` (any owner) | `action-invoke` |
| `bridge-get-property`, `bridge-set-property` | `control-properties` |
| `bridge-commands`, `bridge-call` | `app-commands` |
| `bridge-set-checked --index` | `checklist-set-checked` |
| `bridge-layout-check` | `form-layout-check` |

When the bridge is missing, incompatible, or has mutations disabled, report that
as a blocker. Do not work around disabled mutations with raw requests, and do
not switch to real input without saying so.

## Read

| Need | Command |
| --- | --- |
| Visible forms, with the form's own `guide` text when it publishes `AgentGuide`; filter by name, caption or class | `bridge-forms`; bounded `wait-form` |
| One known control (`--form-name` + `--control-name`, or `--ref`), optionally checked against `--caption-contains`, `--class-name`, `--visible` or `--value` | `bridge-find`; bounded `wait-control` |
| Control map with refs, rectangles and target points | `bridge-form-map` (default `--detail geometry`; `full` adds captions, values, hints, checked/list state) |
| Same map from a PID or HWND without knowing the pipe | `fast-map --pid PID` |
| Details for known refs | `bridge-control-info --ref REF`, `bridge-controls-info --ref A --ref B` |
| Form handle, screen/client rectangles, DPI | `bridge-window-info` |
| Semantic provider tree, including virtual children such as list items and grid cells | `bridge-provider-map`, or `fast-semantic-map --pid PID` |
| Published RTTI property (one dotted level, e.g. `Font.Size`); omit `--control-name` to address the form itself | `bridge-get-property --name NAME` |
| Image of one control | `screenshot-control ... --output PATH` |
| High-DPI layout defects (`OUTSIDE`, `OVERLAP`, `TEXT_WIDE`, `TEXT_TALL`) and post-restore drift | `bridge-layout-check --form Name\|'*'` with `--ppis 144 192` or `--current-only` |

- Read a form's `guide` before acting on that form; it is the application's own
  instruction for agents.
- Prefer direct addressing by form and control name over focus or Tab navigation.
- To find a control whose name you do not know, read
  `bridge-form-map --detail full` and search it. `bridge-find` and `wait-control`
  without a control name or ref return forms, not controls.
- Map with geometry detail first, then enrich only the controls you need. Add
  `--include-accessibility` only when accessible names or help text are the
  subject; it runs the accessibility scanner.
- When the host links `MaxLogic.Accessibility.AgentBridge.DBGrid`,
  `bridge-control-info` on a `TDBGrid` returns tab-separated visible titles and
  rows in `value`, plus `state.columns`, `state.rows` and `state.currentRow`,
  without scrolling the dataset.
- `bridge-layout-check --current-only` works without mutations; scaling to other
  PPIs requires enabled mutations.
- `fast-map` and `fast-semantic-map` fall back when no bridge answers, so check
  where a result came from. `fast-map` reports `mapSource` as `maxlogic-bridge`
  or `win32`; the Win32 fallback has window text but no bridge values, hints or
  role state. `fast-semantic-map` reports `mapSource:"maxlogic-provider"` from
  the bridge and `source:"uia-dotnet-cache"` from the slower external UIA
  fallback. `fallbackAttempts` appears only after a failed bridge attempt.

## Change

- `bridge-set-text`, `bridge-set-checked` (`--checked`/`--unchecked`/`--state`;
  add `--index` for a `TCheckListBox` item) and `bridge-select` address a control
  directly. Text assignment sets the property; it does not prove key events or
  `OnChange`.
- `bridge-select`: single selection uses `--index` or exact `--text`. A
  multi-select list uses `--indices`, `--texts` or `--clear-selection`; text must
  match exactly one item.
- `bridge-invoke` clicks a button-like control. `bridge-action-invoke` runs a
  uniquely named `TCustomAction` or `TMenuItem` owned by a form or data module,
  so a menu command needs no proxy button.
- `bridge-set-property` writes a published RTTI property; omit `--control-name`
  to write a property of the form itself. `bridge-commands` lists
  host-registered commands and `bridge-call` runs one.
- `bridge-focus` and `bridge-tab` move the application's own focus. Use them
  only when focus is part of the task.
- `bridge-batch` reuses one connection for several raw requests, and raw
  requests can mutate. Use `bridge-request`/`bridge-batch` only with protocol
  requests you understand, or to deliberately target an older bridge.
- Read the result of each mutation before a dependent action. Never run actions
  in parallel against a changing UI.
- A stale target needs rediscovery. A transient failure such as `bridge_busy`
  allows a bounded retry. After a timeout or lost response, read state before
  repeating a mutation, because the first attempt may have run.

Refs and geometry expire after any mutation, a new map, activation, movement,
DPI or tab/page changes, form creation, modal transitions, or
`snapshotInvalidated:true`. Resolve a fresh target instead of reusing an old ref
or coordinate.

## Modal forms and native dialogs

Invocations wait for a terminal result by default, so a control that opens a
modal form would block. For a modal opener:

1. Invoke with `--async` and keep the `operationId`.
2. Find the modal with `wait-form` (narrow name or class filter, exactly one
   match).
3. Dismiss it with `bridge-invoke --form-hwnd HWND --control-name NAME`.
4. Consume the opener with `bridge-operation-status --operation-id ID` and check
   its terminal status. A queued response is not completion.

Do not use the synchronous legacy `control.click` request for a modal opener; it
holds the bridge until the modal closes.

Standard `#32770` message boxes, task dialogs and Open/Save dialogs are not VCL
forms and can be absent from bridge maps. After an action that may open one, or
when a mutation leaves state unchanged, run `dialog-list --pid PID`, then
`dialog-dismiss --pid PID --button ROLE|CAPTION|ID [--file-name NAME]`.
`dialog-dismiss` is an action, not an inspection: it can set the file name and
press the chosen button, including one that confirms a save. Neither command
sends physical input or activates the dialog. Handle the enabled modal first,
then rediscover the form.

## Read-only helpers outside the bridge

These need no bridge and send no input. Use them for what the bridge cannot see
or to cross-check it.

| Need | Command |
| --- | --- |
| Top-level windows of a process, owner and modal evidence | `windows-list --pid PID`; bounded `wait-window` |
| Native HWND tree | `win32-map --pid PID` (`--detail geometry` skips text reads) |
| External UIA view, as an assistive client sees it | `uia-map --hwnd HWND --max-depth 4 --max-children 100` |
| Window image without activation | `screenshot-window --hwnd HWND --output PATH` |
| Current foreground window | `foreground-window` |

Prefer explicit `--pid`/`--hwnd` targets over `--focused`, which follows
whatever window is in front. Limit UIA tree depth and width; `uia-map --plain`
is the slower comparison path. `PrintWindow` capture can return an incomplete
image for an obscured or minimized window, so inspect the image before relying
on it.

## Evidence

- Bridge results prove process-local application and VCL state. They do not
  prove human-equivalent input, the external UIA client/provider boundary, or
  screen-reader speech. An in-process provider map does not prove external UIA
  behavior, and a native HWND map omits virtual controls.
- A successful exit code alone does not prove application state: read the value
  back through the channel the task needs.
- When UIA is the thing under test, take targeting geometry from the bridge or
  Win32 and use UIA only as the cross-check.
- Keep screenshots and command output in the project's evidence location or an
  owned run directory under its storage policy, outside `.agents/`.

Stop when the requested result is verified, the reproduced failure is captured,
or the retry or time budget is exhausted. Report the result, evidence paths, and
any failure or boundary left untested.
