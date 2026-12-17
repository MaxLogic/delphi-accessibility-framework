# Commands and examples

Read this when selecting helper arguments. Examples use PowerShell from the
repository root. For an installed skill, set `$lTool` to its
`scripts/delphi_agent_bridge.py`. Substitute the verified PID, pipe, form, and
control names; these are separate examples, not one bulk workflow. `$lRunRoot`
means an already allocated, task-owned evidence directory outside `.agents/`,
following the project's storage policy.

## Check command results

Use this wrapper in the examples below. It stops on a failed process, invalid
JSON, or `ok:false`; inspect returned state before dependent actions.

```powershell
$lTool = '.\agent-skills\delphi-agent-bridge\scripts\delphi_agent_bridge.py'

function Invoke-BridgeCommand {
    param([Parameter(Mandatory)][string[]]$ArgumentList)
    $lOutput = & python $lTool @ArgumentList
    if ($LASTEXITCODE -ne 0) { throw "Bridge command failed: $lOutput" }
    $lResult = $lOutput | ConvertFrom-Json -ErrorAction Stop
    if ($lResult.ok -ne $true) { throw "Bridge command refused: $lOutput" }
    return $lResult
}
```

## Connect and read

```powershell
Invoke-BridgeCommand -ArgumentList @('bridge-targets', '--probe')
$lPipe = 'MaxLogicAccessibilityAgentBridge.12345'
Invoke-BridgeCommand -ArgumentList @('probe-bridge', '--pipe-name', $lPipe)
Invoke-BridgeCommand -ArgumentList @('bridge-forms', '--pipe-name', $lPipe)
Invoke-BridgeCommand -ArgumentList @('bridge-find', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'btnSave')
Invoke-BridgeCommand -ArgumentList @('wait-form', '--pipe-name', $lPipe, '--name', 'SettingsForm', '--timeout-ms', '5000')
Invoke-BridgeCommand -ArgumentList @('bridge-window-info', '--pipe-name', $lPipe, '--target', 'handle', '--handle', '123456')
Invoke-BridgeCommand -ArgumentList @('bridge-form-map', '--pipe-name', $lPipe, '--target', 'name', '--name', 'MainForm', '--detail', 'full')
Invoke-BridgeCommand -ArgumentList @('bridge-controls-info', '--pipe-name', $lPipe, '--ref', '@s12a1', '--ref', '@s12a2')
Invoke-BridgeCommand -ArgumentList @('bridge-provider-map', '--pipe-name', $lPipe, '--target', 'handle', '--handle', '123456', '--max-depth', '3')
Invoke-BridgeCommand -ArgumentList @('bridge-get-property', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'btnSave', '--name', 'Font.Size')
Invoke-BridgeCommand -ArgumentList @('fast-map', '--pid', '12345', '--detail', 'full')
Invoke-BridgeCommand -ArgumentList @('fast-semantic-map', '--target', 'handle', '--handle', '123456', '--max-depth', '3', '--max-children', '200')
Invoke-BridgeCommand -ArgumentList @('screenshot-control', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'btnSave', '--output', (Join-Path $lRunRoot 'control.bmp'))
Invoke-BridgeCommand -ArgumentList @('bridge-layout-check', '--pipe-name', $lPipe, '--form', 'MainForm', '--ppis', '144', '192')
Invoke-BridgeCommand -ArgumentList @('bridge-layout-check', '--pipe-name', $lPipe, '--form', '*', '--current-only')
```

Replace example refs with fresh values from a current map. `--target` is
`focused` (default), `handle` with `--handle HWND`, or `name` with `--name
FormName`. Use `fast-map` geometry for coordinates; with a bridge, `--detail
full` adds native captions, values, hints, and role-specific state without
accessibility scanning. `--pipe-name` selects an explicit bridge; without it
`fast-map` and `fast-semantic-map` try `MaxLogicAccessibilityAgentBridge.<pid>`
and then fall back. `fast-semantic-map` uses `--target handle --handle HWND`,
not `--hwnd`.

Check the result source before relying on it:

| Command | Result from the bridge | Fallback result |
| --- | --- | --- |
| `fast-map` | `mapSource:"maxlogic-bridge"`, with `bridgeElapsedMs` | `mapSource:"win32"`; `--detail full` adds window text only |
| `fast-semantic-map` | `mapSource:"maxlogic-provider"`, `semanticBypass:true` | `source:"uia-dotnet-cache"`, `slowSemanticPath:true` |

`fallbackAttempts` lists failed bridge attempts; it is absent when no bridge
pipe was tried.

## Change

```powershell
Invoke-BridgeCommand -ArgumentList @('bridge-set-text', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'edtSearch', '--text', 'query')
Invoke-BridgeCommand -ArgumentList @('bridge-set-checked', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'chkEnabled', '--checked')
Invoke-BridgeCommand -ArgumentList @('bridge-set-checked', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'chkList', '--index', '1', '--checked')
Invoke-BridgeCommand -ArgumentList @('bridge-select', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'lstOptions', '--indices', '1', '3')
Invoke-BridgeCommand -ArgumentList @('bridge-set-property', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'edtQty', '--name', 'MaxLength', '--value-json', '10')
Invoke-BridgeCommand -ArgumentList @('bridge-invoke', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'btnApply')
Invoke-BridgeCommand -ArgumentList @('bridge-action-invoke', '--pipe-name', $lPipe, '--data-module-name', 'MainDataModule', '--component-name', 'actRefresh')
Invoke-BridgeCommand -ArgumentList @('bridge-commands', '--pipe-name', $lPipe)
Invoke-BridgeCommand -ArgumentList @('bridge-call', '--pipe-name', $lPipe, '--name', 'demo.status', '--args-json', '{}')
```

A control mutation uses either `--ref`, or `--form-name`/`--form-hwnd` plus
`--control-name`. `bridge-get-property` and `bridge-set-property` also accept
`--form-name`/`--form-hwnd` alone to address the form itself.
`bridge-select --texts 'One' 'Three'` replaces a
multi-selection; `--clear-selection` clears it. Single-select lists and combos
use `--index` or `--text`.

## Modal opener

```powershell
$lOpener = Invoke-BridgeCommand -ArgumentList @('bridge-invoke', '--pipe-name', $lPipe, '--form-name', 'MainForm', '--control-name', 'btnSettings', '--async')
$lModal = Invoke-BridgeCommand -ArgumentList @('wait-form', '--pipe-name', $lPipe, '--name', 'SettingsForm', '--timeout-ms', '5000')
# Require exactly one match, then take its form handle from the match.
Invoke-BridgeCommand -ArgumentList @('bridge-invoke', '--pipe-name', $lPipe, '--form-hwnd', '234567', '--control-name', 'btnCancel')
Invoke-BridgeCommand -ArgumentList @('bridge-operation-status', '--pipe-name', $lPipe, '--operation-id', $lOpener.operationId)
```

The `--async` response carries the opener's `operationId`. Inspect the terminal
status and failure details; a queued response is not completion. The
default-wait dismiss invocation consumes its own operation, so consume only the
asynchronous opener.

## Native dialogs and other windows

```powershell
Invoke-BridgeCommand -ArgumentList @('dialog-list', '--pid', '12345')
Invoke-BridgeCommand -ArgumentList @('dialog-dismiss', '--pid', '12345', '--button', 'ok')
Invoke-BridgeCommand -ArgumentList @('windows-list', '--pid', '12345')
Invoke-BridgeCommand -ArgumentList @('win32-map', '--pid', '12345', '--max-depth', '4')
Invoke-BridgeCommand -ArgumentList @('uia-map', '--hwnd', '123456', '--max-depth', '4', '--max-children', '100')
Invoke-BridgeCommand -ArgumentList @('screenshot-window', '--hwnd', '123456', '--output', (Join-Path $lRunRoot 'window.bmp'))
```

`dialog-dismiss --button` takes a role (`ok`, `cancel`, `yes`, `no`, `retry`,
`close`, ...), an exact caption, or a control ID; `--file-name` fills an
Open/Save dialog before dismissing it. It presses the button, so `ok` on a save
dialog saves. `uia-map` defaults to cached .NET
UIAutomation; `--plain` requires the optional Python `uiautomation` package and
is for comparison or debugging.

## Raw requests

Use `bridge-request`/`bridge-batch` only with understood protocol requests:
`forms.list`, `window.info`, `form.map`, `control.resolve`, `control.info`,
`controls.info`, `provider.map`, and `hitTest` are discovery routes. Raw commands
can also mutate. Batch independent reads; inspect mutations before dependent
actions and resolve new refs after invalidation. A raw request may add
`"admissionWaitMs": 1000` to wait for a busy bridge instead of receiving
`bridge_busy` immediately.
