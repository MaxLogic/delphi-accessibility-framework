# Agent-control certification checklist

This checklist proves agent control of a bridge-enabled VCL application through bridge commands. Real mouse and keyboard input is outside it: the bundled helper sends none.

`scripts\certify-agent-control.ps1` automates a subset against the Debug demo: the handshake, three typed mutations (`bridge-set-text`, `bridge-select`, default-wait `bridge-invoke`), the asynchronous modal round trip, and the non-interference comparison after each step. It then force-stops the owned demo and checks that the pipe is gone. Readback of the resulting application state, the remaining typed commands, slow-form waits, and shutdown through the bridge are separate checks.

## Setup and evidence

- Build and launch the normal Debug demo with the opt-in agent bridge, mutations enabled, and one unique pipe name.
- Fingerprint the source inputs and exact demo executable before the live workflow.
- Use condition-based commands and semantic control names. Do not use copied coordinates or fixed sleeps.
- Store concise command JSON, drive-mode evidence, build identity, and final residue checks under `.agents\runs\`.
- Command-mode evidence does not prove external UIA or NVDA behavior.

## Bridge command certification

Run this section without activating an anchor, moving the cursor, or sending OS input.

1. **Bridge-only agent control** — require protocol version 2, enabled mutations, `background-command-mode`, and the target capability before any mutation. An incompatible bridge is a blocker; never fall back silently to real input.
2. **Typed daily workflow** — use `bridge-set-text`, `bridge-set-checked`, `bridge-select`, `bridge-focus`, `bridge-tab`, and default-wait `bridge-invoke` as the application requires. Verify resulting VCL/application state through the bridge.
3. **Modal discovery** — call `bridge-invoke --async`, use `wait-form` to find the bridge-visible modal, and invoke its dismiss control by exact form handle. The default-wait dismiss invocation consumes its own terminal operation; consume only the asynchronous opener with `bridge-operation-status`. Do not use synchronous legacy `control.click`.
4. **Slow-form wait** — use `wait-form` or `wait-control` with one overall deadline and retain its attempts/elapsed evidence.
5. **Non-interference** — compare the existing non-target foreground HWND/PID and cursor after every mutation and modal transition. Independent user activity is INCONCLUSIVE, never a bridge failure or PASS.
6. **Clean application shutdown** — close the demo through the bridge, verify the pipe disappears, and prove no demo, bridge operation, helper process, temporary directory, or Python-cache residue remains.

## Evidence boundaries

- Bridge commands prove process-local application and VCL behavior.
- A live external UIA probe proves the UIA client/provider boundary; an in-process provider map does not.
- A live NVDA or other screen-reader pass proves screen-reader behavior; bridge state and UIA state do not.
- Real input sent with other tooling proves the input path used in that run; it does not automatically prove NVDA speech.

## Stopping rule

Stop after the required scenarios pass or after the requested retry/time budget produces a clear blocker. Report any unproved or inconclusive scenario exactly rather than redefining it as a pass.
