#!/usr/bin/env python3
"""Client for the MaxLogic Delphi VCL agent bridge, with native-dialog and read-only Win32/UIA helpers."""

from __future__ import annotations

import _winapi
import argparse
from contextlib import contextmanager
import ctypes
from ctypes import wintypes
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import time


PIPE_PREFIX = "\\\\.\\pipe\\"
ERROR_PIPE_BUSY = 231
PIPE_SHARE_READ_WRITE = 3
AUTO_BRIDGE_PROBE_TIMEOUT_MS = 5
AUTO_BRIDGE_RESPONSE_TIMEOUT_MS = 250
AUTO_SEMANTIC_BRIDGE_PROBE_TIMEOUT_MS = 75
BRIDGE_PROTOCOL_VERSION = 2
BRIDGE_OPERATION_POLL_SECONDS = 0.05
FASTER_SEMANTIC_ALTERNATIVES = [
    "fast-semantic-map",
    "fast-map",
    "bridge-form-map",
    "bridge-provider-map",
    "win32-map --detail geometry",
]

PW_RENDERFULLCONTENT = 0x00000002
SRCCOPY = 0x00CC0020
GA_PARENT = 1
GA_ROOTOWNER = 3
GW_HWNDNEXT = 2
GW_OWNER = 4
GW_CHILD = 5
GWL_STYLE = -16
BM_CLICK = 0x00F5
WM_COMMAND = 0x0111
BN_CLICKED = 0
WM_SETTEXT = 0x000C
BS_TYPEMASK = 0x0000000F
PUSH_BUTTON_STYLES = {0x0, 0x1, 0xC, 0xD, 0xE, 0xF}
DIALOG_CLASS_NAME = "#32770"
DIALOG_ID_ROLES = {
    1: "ok",
    2: "cancel",
    3: "abort",
    4: "retry",
    5: "ignore",
    6: "yes",
    7: "no",
    8: "close",
    9: "help",
    10: "tryagain",
    11: "continue",
}
FILE_DIALOG_EDIT_IDS = {1148, 1152}
DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = ctypes.c_void_p(-4)
PROCESS_PER_MONITOR_DPI_AWARE = 2
ERROR_ACCESS_DENIED = 5
HRESULT_E_ACCESSDENIED = 0x80070005
PROCESS_QUERY_LIMITED_INFORMATION = 0x1000
BRIDGE_PIPE_NAME_PREFIX = "MaxLogicAccessibilityAgentBridge."

kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
gdi32 = ctypes.WinDLL("gdi32", use_last_error=True)
user32 = ctypes.WinDLL("user32", use_last_error=True)
_DPI_AWARENESS_MODE: str | None = None


def configure_dpi_awareness() -> str:
    """Enable per-monitor DPI awareness (v2, with fallbacks) once per process."""
    global _DPI_AWARENESS_MODE
    if _DPI_AWARENESS_MODE is not None:
        return _DPI_AWARENESS_MODE

    set_ctx = getattr(user32, "SetProcessDpiAwarenessContext", None)
    if set_ctx is not None:
        try:
            if hasattr(set_ctx, "argtypes"):
                set_ctx.argtypes = [ctypes.c_void_p]
                set_ctx.restype = wintypes.BOOL
            if set_ctx(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2):
                _DPI_AWARENESS_MODE = "per-monitor-v2"
                return _DPI_AWARENESS_MODE
            if ctypes.get_last_error() == ERROR_ACCESS_DENIED:
                _DPI_AWARENESS_MODE = "already-set"
                return _DPI_AWARENESS_MODE
        except OSError:
            pass

    try:
        shcore = ctypes.WinDLL("shcore", use_last_error=True)
        set_awareness = getattr(shcore, "SetProcessDpiAwareness", None)
        if set_awareness is not None:
            if hasattr(set_awareness, "argtypes"):
                set_awareness.argtypes = [ctypes.c_int]
                set_awareness.restype = ctypes.c_long
            hr = int(set_awareness(PROCESS_PER_MONITOR_DPI_AWARE))
            if hr == 0:
                _DPI_AWARENESS_MODE = "per-monitor"
                return _DPI_AWARENESS_MODE
            if (hr & 0xFFFFFFFF) == HRESULT_E_ACCESSDENIED:
                _DPI_AWARENESS_MODE = "already-set"
                return _DPI_AWARENESS_MODE
    except OSError:
        pass

    set_aware = getattr(user32, "SetProcessDPIAware", None)
    if set_aware is not None:
        try:
            if hasattr(set_aware, "argtypes"):
                set_aware.argtypes = []
                set_aware.restype = wintypes.BOOL
            if set_aware():
                _DPI_AWARENESS_MODE = "system"
                return _DPI_AWARENESS_MODE
        except OSError:
            pass

    _DPI_AWARENESS_MODE = "unavailable"
    return _DPI_AWARENESS_MODE


POWERSHELL_DPI_AWARENESS_PREAMBLE = """
try {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class MaxLogicDpiAwareness {
    [DllImport("user32.dll")]
    public static extern bool SetProcessDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll")]
    public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll")]
    public static extern bool SetProcessDPIAware();
}
'@ -ErrorAction Stop
    if (-not [MaxLogicDpiAwareness]::SetProcessDpiAwarenessContext([IntPtr](-4))) {
        [void][MaxLogicDpiAwareness]::SetThreadDpiAwarenessContext([IntPtr](-4))
    }
} catch {
    # Older Windows builds without SetProcessDpiAwarenessContext fall back to system DPI awareness.
    try { [void][MaxLogicDpiAwareness]::SetProcessDPIAware() } catch { <# Fallback unavailable; continue with host DPI context. #> }
}
""".strip()


class RECT(ctypes.Structure):
    _fields_ = [
        ("left", wintypes.LONG),
        ("top", wintypes.LONG),
        ("right", wintypes.LONG),
        ("bottom", wintypes.LONG),
    ]


class BITMAPINFOHEADER(ctypes.Structure):
    _fields_ = [
        ("biSize", wintypes.DWORD),
        ("biWidth", wintypes.LONG),
        ("biHeight", wintypes.LONG),
        ("biPlanes", wintypes.WORD),
        ("biBitCount", wintypes.WORD),
        ("biCompression", wintypes.DWORD),
        ("biSizeImage", wintypes.DWORD),
        ("biXPelsPerMeter", wintypes.LONG),
        ("biYPelsPerMeter", wintypes.LONG),
        ("biClrUsed", wintypes.DWORD),
        ("biClrImportant", wintypes.DWORD),
    ]


class BITMAPINFO(ctypes.Structure):
    _fields_ = [("bmiHeader", BITMAPINFOHEADER), ("bmiColors", wintypes.DWORD * 3)]


EnumWindowsProc = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)

gdi32.BitBlt.argtypes = [
    wintypes.HDC,
    ctypes.c_int,
    ctypes.c_int,
    ctypes.c_int,
    ctypes.c_int,
    wintypes.HDC,
    ctypes.c_int,
    ctypes.c_int,
    wintypes.DWORD,
]
gdi32.BitBlt.restype = wintypes.BOOL
gdi32.CreateCompatibleBitmap.argtypes = [wintypes.HDC, ctypes.c_int, ctypes.c_int]
gdi32.CreateCompatibleBitmap.restype = wintypes.HBITMAP
gdi32.CreateCompatibleDC.argtypes = [wintypes.HDC]
gdi32.CreateCompatibleDC.restype = wintypes.HDC
gdi32.DeleteDC.argtypes = [wintypes.HDC]
gdi32.DeleteDC.restype = wintypes.BOOL
gdi32.DeleteObject.argtypes = [wintypes.HGDIOBJ]
gdi32.DeleteObject.restype = wintypes.BOOL
gdi32.GetDIBits.argtypes = [
    wintypes.HDC,
    wintypes.HBITMAP,
    wintypes.UINT,
    wintypes.UINT,
    wintypes.LPVOID,
    ctypes.POINTER(BITMAPINFO),
    wintypes.UINT,
]
gdi32.GetDIBits.restype = ctypes.c_int
gdi32.SelectObject.argtypes = [wintypes.HDC, wintypes.HGDIOBJ]
gdi32.SelectObject.restype = wintypes.HGDIOBJ
kernel32.CloseHandle.argtypes = [wintypes.HANDLE]
kernel32.CloseHandle.restype = wintypes.BOOL
kernel32.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
kernel32.OpenProcess.restype = wintypes.HANDLE
if hasattr(kernel32, "QueryFullProcessImageNameW"):
    kernel32.QueryFullProcessImageNameW.argtypes = [
        wintypes.HANDLE,
        wintypes.DWORD,
        wintypes.LPWSTR,
        ctypes.POINTER(wintypes.DWORD),
    ]
    kernel32.QueryFullProcessImageNameW.restype = wintypes.BOOL
user32.EnumWindows.argtypes = [EnumWindowsProc, wintypes.LPARAM]
user32.EnumWindows.restype = wintypes.BOOL
user32.GetClassNameW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
user32.GetClassNameW.restype = ctypes.c_int
user32.GetDlgCtrlID.argtypes = [wintypes.HWND]
user32.GetDlgCtrlID.restype = ctypes.c_int
user32.GetAncestor.argtypes = [wintypes.HWND, wintypes.UINT]
user32.GetAncestor.restype = wintypes.HWND
user32.GetForegroundWindow.argtypes = []
user32.GetForegroundWindow.restype = wintypes.HWND
user32.GetWindow.argtypes = [wintypes.HWND, wintypes.UINT]
user32.GetWindow.restype = wintypes.HWND
user32.GetWindowLongW.argtypes = [wintypes.HWND, ctypes.c_int]
user32.GetWindowLongW.restype = wintypes.LONG
user32.GetWindowRect.argtypes = [wintypes.HWND, ctypes.POINTER(RECT)]
user32.GetWindowRect.restype = wintypes.BOOL
user32.GetWindowTextLengthW.argtypes = [wintypes.HWND]
user32.GetWindowTextLengthW.restype = ctypes.c_int
user32.GetWindowTextW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
user32.GetWindowTextW.restype = ctypes.c_int
user32.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
user32.GetWindowThreadProcessId.restype = wintypes.DWORD
user32.IsWindow.argtypes = [wintypes.HWND]
user32.IsWindow.restype = wintypes.BOOL
user32.IsWindowVisible.argtypes = [wintypes.HWND]
user32.IsWindowVisible.restype = wintypes.BOOL
user32.IsWindowEnabled.argtypes = [wintypes.HWND]
user32.IsWindowEnabled.restype = wintypes.BOOL
user32.PostMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]
user32.PostMessageW.restype = wintypes.BOOL
user32.PrintWindow.argtypes = [wintypes.HWND, wintypes.HDC, wintypes.UINT]
user32.PrintWindow.restype = wintypes.BOOL
user32.ReleaseDC.argtypes = [wintypes.HWND, wintypes.HDC]
user32.ReleaseDC.restype = ctypes.c_int
user32.SendMessageW.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPARAM]
user32.SendMessageW.restype = ctypes.c_ssize_t


def print_json(value: object) -> None:
    print(json.dumps(value, ensure_ascii=True, indent=2))


def fail(message: str, code: int = 1, **extra: object) -> int:
    payload = {"ok": False, "message": message}
    payload.update(extra)
    print_json(payload)
    return code


def elapsed_ms_since(started: float) -> float:
    return round((time.perf_counter() - started) * 1000.0, 3)


def normalize_pipe_path(pipe_name: str) -> str:
    value = pipe_name.strip()
    if not value:
        raise ValueError("Pipe name must not be empty.")
    if value.lower().startswith(PIPE_PREFIX.lower()):
        return value
    return PIPE_PREFIX + value


def wait_named_pipe(path: str, timeout_ms: int) -> bool:
    kernel32.WaitNamedPipeW.argtypes = [wintypes.LPCWSTR, wintypes.DWORD]
    kernel32.WaitNamedPipeW.restype = wintypes.BOOL
    return bool(kernel32.WaitNamedPipeW(path, timeout_ms))


def wait_named_pipe_before_deadline(path: str, deadline: float) -> bool:
    while (remaining := deadline - time.monotonic()) > 0:
        # Zero tells WaitNamedPipe to use the server default, which can exceed our deadline.
        if wait_named_pipe(path, max(1, int(remaining * 1000))):
            return True
        sleep_seconds = min(0.025, deadline - time.monotonic())
        if sleep_seconds > 0:
            time.sleep(sleep_seconds)
    return False


@contextmanager
def open_bridge_pipe(path: str, deadline: float):
    while wait_named_pipe_before_deadline(path, deadline):
        try:
            pipe = _winapi.CreateFile(
                path, _winapi.GENERIC_READ | _winapi.GENERIC_WRITE, PIPE_SHARE_READ_WRITE,
                0, _winapi.OPEN_EXISTING, _winapi.FILE_FLAG_OVERLAPPED, 0,
            )
        except OSError as exc:
            if exc.winerror != ERROR_PIPE_BUSY:
                raise
            continue
        try:
            yield pipe
        finally:
            _winapi.CloseHandle(pipe)
        return
    raise RuntimeError(f"Named pipe is not available: {path}")


def complete_bridge_io(operation, status: int, deadline: float) -> int:
    if status == _winapi.ERROR_IO_PENDING:
        try:
            wait = _winapi.WaitForSingleObject(operation.event, bridge_remaining_timeout_ms(deadline))
            if wait == _winapi.WAIT_TIMEOUT:
                raise TimeoutError("Bridge request exceeded its deadline waiting for pipe I/O.")
            if wait != _winapi.WAIT_OBJECT_0:
                raise ctypes.WinError()
        except BaseException:
            # Drain cancellation before releasing the operation buffer or the pipe.
            try:
                operation.cancel()
            finally:
                operation.GetOverlappedResult(True)
            raise
    count, status = operation.GetOverlappedResult(False)
    if status:
        raise ctypes.WinError(status)
    return count


def read_bridge_line(pipe: int, deadline: float) -> str:
    line = bytearray()
    while not line.endswith(b"\n"):
        bridge_remaining_timeout_ms(deadline)
        try:
            operation, status = _winapi.ReadFile(pipe, 65536, overlapped=True)
            count = complete_bridge_io(operation, status, deadline)
        except OSError as exc:
            if getattr(exc, "winerror", None) != _winapi.ERROR_BROKEN_PIPE:
                raise
            count = 0
        if not count:
            if line:
                raise RuntimeError("Pipe closed before a complete response line was received.")
            raise RuntimeError("Pipe closed before a response line was received.")
        line.extend(operation.getbuffer())
    return line.rstrip(b"\r\n").decode("utf-8")


def bridge_request_many(
    pipe_name: str, request_texts: list[str], timeout_ms: int, *, connect_timeout_ms: int | None = None
) -> list[dict[str, object]]:
    path = normalize_pipe_path(pipe_name)
    started = time.monotonic()
    deadline = started + max(1, timeout_ms) / 1000.0
    connect_deadline = deadline
    if connect_timeout_ms is not None:
        connect_deadline = min(deadline, started + max(1, connect_timeout_ms) / 1000.0)
    results: list[dict[str, object]] = []
    with open_bridge_pipe(path, connect_deadline) as pipe:
        if connect_timeout_ms is not None:
            # A busy server replies immediately. An idle server needs time to capture and send the map.
            deadline = time.monotonic() + max(1, timeout_ms) / 1000.0
        for request_text in request_texts:
            data = request_text.encode("utf-8") + b"\n"
            bridge_remaining_timeout_ms(deadline)
            operation, status = _winapi.WriteFile(pipe, data, overlapped=True)
            if complete_bridge_io(operation, status, deadline) != len(data):
                raise RuntimeError("Pipe closed before the complete request was sent.")
            response = read_bridge_line(pipe, deadline)
            try:
                results.append(json.loads(response))
            except json.JSONDecodeError:
                results.append({"ok": False, "raw": response, "message": "Response was not JSON."})
    return results


def bridge_request(
    pipe_name: str, request_text: str, timeout_ms: int, *, connect_timeout_ms: int | None = None
) -> dict[str, object]:
    return bridge_request_many(pipe_name, [request_text], timeout_ms, connect_timeout_ms=connect_timeout_ms)[0]


def command_bridge_request(args: argparse.Namespace) -> int:
    try:
        request_text = args.request
        if args.request_file:
            request_text = Path(args.request_file).read_text(encoding="utf-8")
        result = bridge_request(args.pipe_name, request_text, args.timeout_ms)
        print_json(result)
        return 0 if result.get("ok") is not False else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def command_probe_bridge(args: argparse.Namespace) -> int:
    args.request = '{"cmd":"hello"}'
    args.request_file = None
    return command_bridge_request(args)


def load_bridge_batch_requests(args: argparse.Namespace) -> list[str]:
    requests: list[str] = []
    for request_text in args.request or []:
        if request_text.strip():
            requests.append(request_text.strip())
    for file_name in args.request_file or []:
        for line in Path(file_name).read_text(encoding="utf-8").splitlines():
            if line.strip():
                requests.append(line.strip())
    if not requests and not sys.stdin.isatty():
        for line in sys.stdin:
            if line.strip():
                requests.append(line.strip())
    if not requests:
        raise ValueError("Provide at least one --request, --request-file JSONL line, or stdin request line.")
    return requests


def command_bridge_batch(args: argparse.Namespace) -> int:
    try:
        requests = load_bridge_batch_requests(args)
        responses = bridge_request_many(args.pipe_name, requests, args.timeout_ms)
        ok = all(response.get("ok") is not False for response in responses)
        print_json({"ok": ok, "count": len(responses), "responses": responses})
        return 0 if ok else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def build_bridge_window_info_request(args: argparse.Namespace) -> str:
    payload: dict[str, object] = {"cmd": "window.info", "target": args.target}
    if args.target == "handle":
        if args.handle is None:
            raise ValueError("--handle is required when --target handle is used.")
        payload["handle"] = args.handle
    elif args.target == "name":
        if not args.name:
            raise ValueError("--name is required when --target name is used.")
        payload["name"] = args.name
    return json.dumps(payload, separators=(",", ":"))


def command_bridge_window_info(args: argparse.Namespace) -> int:
    try:
        result = bridge_request(args.pipe_name, build_bridge_window_info_request(args), args.timeout_ms)
        print_json(result)
        return 0 if result.get("ok") is not False else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def build_bridge_form_map_request(args: argparse.Namespace) -> str:
    payload: dict[str, object] = {
        "cmd": "form.map",
        "target": args.target,
        "detail": args.detail,
        "includeAccessibility": bool(args.include_accessibility),
        "visibleOnly": not bool(args.all_controls),
    }
    if args.target == "handle":
        if args.handle is None:
            raise ValueError("--handle is required when --target handle is used.")
        payload["handle"] = args.handle
    elif args.target == "name":
        if not args.name:
            raise ValueError("--name is required when --target name is used.")
        payload["name"] = args.name
    return json.dumps(payload, separators=(",", ":"))


def command_bridge_form_map(args: argparse.Namespace) -> int:
    try:
        result = bridge_request(args.pipe_name, build_bridge_form_map_request(args), args.timeout_ms)
        print_json(result)
        return 0 if result.get("ok") is not False else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def build_bridge_provider_map_request(args: argparse.Namespace) -> str:
    payload: dict[str, object] = {
        "cmd": "provider.map",
        "target": args.target,
        "detail": args.detail,
        "maxDepth": args.max_depth,
        "maxChildren": args.max_children,
    }
    if args.target == "handle":
        if args.handle is None:
            raise ValueError("--handle is required when --target handle is used.")
        payload["handle"] = args.handle
    elif args.target == "name":
        if not args.name:
            raise ValueError("--name is required when --target name is used.")
        payload["name"] = args.name
    return json.dumps(payload, separators=(",", ":"))


def command_bridge_provider_map(args: argparse.Namespace) -> int:
    try:
        result = bridge_request(args.pipe_name, build_bridge_provider_map_request(args), args.timeout_ms)
        print_json(result)
        return 0 if result.get("ok") is not False else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def build_bridge_control_info_request(args: argparse.Namespace) -> str:
    payload: dict[str, object] = {
        "cmd": "control.info",
        "ref": args.ref,
        "detail": args.detail,
        "includeAccessibility": bool(args.include_accessibility),
    }
    return json.dumps(payload, separators=(",", ":"))


def command_bridge_control_info(args: argparse.Namespace) -> int:
    try:
        result = bridge_request(args.pipe_name, build_bridge_control_info_request(args), args.timeout_ms)
        print_json(result)
        return 0 if result.get("ok") is not False else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def build_bridge_controls_info_request(args: argparse.Namespace) -> str:
    refs = list(args.ref or [])
    if not refs:
        raise ValueError("Provide at least one --ref value.")
    payload: dict[str, object] = {
        "cmd": "controls.info",
        "refs": refs,
        "detail": args.detail,
        "includeAccessibility": bool(args.include_accessibility),
    }
    return json.dumps(payload, separators=(",", ":"))


def command_bridge_controls_info(args: argparse.Namespace) -> int:
    try:
        result = bridge_request(args.pipe_name, build_bridge_controls_info_request(args), args.timeout_ms)
        print_json(result)
        return 0 if result.get("ok") is not False else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def build_bridge_control_resolve_request(args: argparse.Namespace) -> str:
    payload: dict[str, object] = {"cmd": "control.resolve", "detail": "target"}
    if args.ref:
        payload["ref"] = args.ref
    else:
        if not args.form_name or not args.control_name:
            raise ValueError("Provide --ref or both --form-name and --control-name.")
        payload["target"] = {"formName": args.form_name, "controlName": args.control_name}
    return json.dumps(payload, separators=(",", ":"))


def requested_fields(args: argparse.Namespace) -> list[str]:
    return [field.strip() for field in str(getattr(args, "fields", "") or "").split(",") if field.strip()]


def discovery_item_matches(item: dict[str, object], args: argparse.Namespace) -> bool:
    name = getattr(args, "name", None)
    if name and str(item.get("name") or "").lower() != str(name).lower():
        return False
    caption_contains = getattr(args, "caption_contains", None)
    caption = item.get("caption", item.get("title", ""))
    if caption_contains and str(caption_contains).lower() not in str(caption or "").lower():
        return False
    class_name = getattr(args, "class_name", None)
    if class_name and str(item.get("className") or "").lower() != str(class_name).lower():
        return False
    visible = getattr(args, "visible", None)
    if visible is not None and bool(item.get("visible")) != (str(visible).lower() == "true"):
        return False
    value = getattr(args, "value", None)
    if value is not None and str(item.get("value") or "") != str(value):
        return False
    ref = getattr(args, "ref", None)
    if ref and str(item.get("ref") or "") != str(ref):
        return False
    pid = getattr(args, "pid", None)
    if pid is not None and int(item.get("pid") or 0) != int(pid):
        return False
    return True


def filter_and_project(items: list[dict[str, object]], args: argparse.Namespace) -> list[dict[str, object]]:
    fields = requested_fields(args)
    matches = [item for item in items if discovery_item_matches(item, args)]
    if not fields:
        return matches
    return [{field: item.get(field) for field in fields} for item in matches]


def bridge_request_bounded(pipe_name: str, request_text: str, timeout_ms: int) -> dict[str, object]:
    return bridge_request(pipe_name, request_text, timeout_ms)


def build_bridge_target(args: argparse.Namespace, *, allow_form_only: bool = False) -> dict[str, object]:
    ref = getattr(args, "ref", None)
    form_name = getattr(args, "form_name", None)
    form_hwnd = getattr(args, "form_hwnd", None)
    control_name = getattr(args, "control_name", None)
    if sum(value is not None for value in (ref, form_name, form_hwnd)) != 1:
        raise ValueError("Provide exactly one of --ref, --form-name, or --form-hwnd.")
    if ref is not None:
        if not ref or control_name is not None:
            raise ValueError("--ref must be non-empty and cannot be combined with --control-name.")
        return {"ref": ref}
    if not control_name and not allow_form_only:
        raise ValueError("--control-name is required with --form-name or --form-hwnd.")
    target: dict[str, object]
    if form_name is not None:
        if not form_name:
            raise ValueError("--form-name must be non-empty.")
        target = {"formName": form_name}
    else:
        if not isinstance(form_hwnd, int) or isinstance(form_hwnd, bool) or form_hwnd <= 0:
            raise ValueError("--form-hwnd must be a positive integer.")
        target = {"formHandle": form_hwnd}
    if control_name:
        target["controlName"] = control_name
    return {"target": target}


def build_bridge_action_target(args: argparse.Namespace) -> dict[str, object]:
    form_name = getattr(args, "form_name", None)
    form_hwnd = getattr(args, "form_hwnd", None)
    data_module_name = getattr(args, "data_module_name", None)
    component_name = getattr(args, "component_name", None)
    if sum(value is not None for value in (form_name, form_hwnd, data_module_name)) != 1:
        raise ValueError("Provide exactly one action owner.")
    if not component_name:
        raise ValueError("--component-name is required and must be non-empty.")
    if form_name is not None:
        if not form_name:
            raise ValueError("--form-name must be non-empty.")
        return {"target": {"formName": form_name, "componentName": component_name}}
    if form_hwnd is not None:
        if not isinstance(form_hwnd, int) or isinstance(form_hwnd, bool) or form_hwnd <= 0:
            raise ValueError("--form-hwnd must be a positive integer.")
        return {"target": {"formHandle": form_hwnd, "componentName": component_name}}
    if not data_module_name:
        raise ValueError("--data-module-name must be non-empty.")
    return {"target": {"dataModuleName": data_module_name, "componentName": component_name}}


def bridge_remaining_timeout_ms(deadline: float) -> int:
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        raise TimeoutError("Bridge command exceeded its total deadline.")
    return max(1, int(remaining * 1000))


def bridge_typed_request(
    args: argparse.Namespace,
    payload: dict[str, object],
    deadline: float,
) -> dict[str, object]:
    return bridge_request_bounded(
        args.pipe_name,
        json.dumps(payload, separators=(",", ":")),
        bridge_remaining_timeout_ms(deadline),
    )


def require_bridge_v2(
    args: argparse.Namespace,
    deadline: float,
    target: dict[str, object] | None = None,
    required_capability: str | None = None,
    *,
    require_mutation: bool = True,
) -> None:
    response = bridge_typed_request(args, {"cmd": "hello"}, deadline)
    version = response.get("protocolVersion")
    capabilities = response.get("capabilities")
    if response.get("ok") is not True:
        raise RuntimeError(str(response.get("message") or "Bridge hello failed."))
    if not isinstance(version, int) or isinstance(version, bool) or version < BRIDGE_PROTOCOL_VERSION:
        raise RuntimeError("Typed bridge commands require protocolVersion 2 or newer.")
    if require_mutation and response.get("mutationEnabled") is not True:
        raise RuntimeError("Typed bridge commands require bridge mutations to be enabled.")
    if not isinstance(capabilities, list) or "background-command-mode" not in capabilities:
        raise RuntimeError("Bridge does not advertise background-command-mode.")
    if target is not None:
        capability = "snapshot-refs-v2" if "ref" in target else "atomic-control-targets"
        if capability not in capabilities:
            raise RuntimeError(f"Bridge does not advertise {capability}.")
    if required_capability is not None and required_capability not in capabilities:
        raise RuntimeError(f"Bridge does not advertise {required_capability}.")


def require_background_response(response: dict[str, object], command: str) -> None:
    if response.get("ok") is not True:
        return
    version = response.get("protocolVersion")
    if not isinstance(version, int) or isinstance(version, bool) or version < BRIDGE_PROTOCOL_VERSION:
        raise RuntimeError("Bridge response did not retain protocolVersion 2 evidence.")
    if response.get("cmd") != command:
        raise RuntimeError(f"Bridge response command did not match {command}.")
    if response.get("driveMode") != "background-command":
        raise RuntimeError("Bridge response did not retain background-command drive-mode evidence.")


def run_typed_bridge_mutation(
    args: argparse.Namespace,
    command: str,
    values: dict[str, object] | None = None,
    *,
    required_capability: str | None = None,
    allow_form_only: bool = False,
) -> int:
    try:
        deadline = time.monotonic() + max(args.timeout_ms, 1) / 1000.0
        target = build_bridge_target(args, allow_form_only=allow_form_only)
        require_bridge_v2(args, deadline, target, required_capability)
        payload = {"cmd": command, **target, **(values or {})}
        response = bridge_typed_request(args, payload, deadline)
        require_background_response(response, command)
        print_json(response)
        return 0 if response.get("ok") is True else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def command_bridge_invoke(args: argparse.Namespace) -> int:
    operation_id: str | None = None
    last_status: str | None = None
    try:
        deadline = time.monotonic() + max(args.timeout_ms, 1) / 1000.0
        command = getattr(args, "bridge_command", "control.invoke")
        target_builder = getattr(args, "target_builder", build_bridge_target)
        target = target_builder(args)
        capability_target = target if command == "control.invoke" else None
        require_bridge_v2(args, deadline, capability_target, getattr(args, "required_capability", None))
        response = bridge_typed_request(args, {"cmd": command, **target}, deadline)
        require_background_response(response, command)
        if response.get("ok") is not True:
            print_json(response)
            return 2
        operation_id = response.get("operationId") if isinstance(response.get("operationId"), str) else None
        if not operation_id:
            raise RuntimeError("Bridge invoke response did not contain an operationId.")
        if args.async_mode:
            print_json(response)
            return 0

        last_status = str(response.get("status") or "queued")
        while True:
            status_response = bridge_typed_request(
                args,
                {"cmd": "operation.status", "operationId": operation_id, "consume": True},
                deadline,
            )
            require_background_response(status_response, "operation.status")
            if status_response.get("ok") is not True:
                print_json(status_response)
                return 2
            last_status = str(status_response.get("status") or "")
            if status_response.get("terminal") is True or last_status in ("succeeded", "failed"):
                print_json(status_response)
                return 0 if last_status == "succeeded" else 2
            time.sleep(min(BRIDGE_OPERATION_POLL_SECONDS, max(0.0, deadline - time.monotonic())))
    except TimeoutError as exc:
        return fail(
            str(exc),
            2,
            reason="timeout",
            operationId=operation_id,
            lastStatus=last_status,
            consumed=False,
            timeoutMs=args.timeout_ms,
        )
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def command_bridge_operation_status(args: argparse.Namespace) -> int:
    try:
        deadline = time.monotonic() + max(args.timeout_ms, 1) / 1000.0
        require_bridge_v2(args, deadline)
        response = bridge_typed_request(
            args,
            {"cmd": "operation.status", "operationId": args.operation_id, "consume": not args.no_consume},
            deadline,
        )
        require_background_response(response, "operation.status")
        print_json(response)
        if response.get("ok") is not True or response.get("status") == "failed":
            return 2
        return 0
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def command_bridge_set_text(args: argparse.Namespace) -> int:
    return run_typed_bridge_mutation(args, "control.setText", {"text": args.text})


def command_bridge_set_checked(args: argparse.Namespace) -> int:
    values: dict[str, object] = {}
    state = getattr(args, "state", None)
    index = getattr(args, "index", None)
    if state is not None:
        values["state"] = state
    else:
        values["checked"] = args.checked
    if index is not None:
        values["index"] = index
    required_capability = "checklist-set-checked" if index is not None else None
    return run_typed_bridge_mutation(
        args,
        "control.setChecked",
        values,
        required_capability=required_capability,
    )


def command_bridge_get_property(args: argparse.Namespace) -> int:
    try:
        deadline = time.monotonic() + max(args.timeout_ms, 1) / 1000.0
        target = build_bridge_target(args, allow_form_only=True)
        require_bridge_v2(
            args,
            deadline,
            target,
            required_capability="control-properties",
            require_mutation=False,
        )
        payload: dict[str, object] = {"cmd": "control.getProperty", **target, "name": args.name}
        if getattr(args, "include_masked_text", False):
            payload["includeMaskedText"] = True
        response = bridge_typed_request(args, payload, deadline)
        if response.get("ok") is True and response.get("cmd") != "control.getProperty":
            raise RuntimeError("Bridge response command did not match control.getProperty.")
        print_json(response)
        return 0 if response.get("ok") is True else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def command_bridge_set_property(args: argparse.Namespace) -> int:
    try:
        if getattr(args, "value_json", None) is not None:
            try:
                parsed_value = json.loads(args.value_json)
            except json.JSONDecodeError as exc:
                raise ValueError(f"Invalid --value-json payload: {exc}") from exc
        else:
            parsed_value = args.value
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))
    return run_typed_bridge_mutation(
        args,
        "control.setProperty",
        {"name": args.name, "value": parsed_value},
        required_capability="control-properties",
        allow_form_only=True,
    )


def command_bridge_commands(args: argparse.Namespace) -> int:
    try:
        deadline = time.monotonic() + max(args.timeout_ms, 1) / 1000.0
        require_bridge_v2(
            args,
            deadline,
            required_capability="app-commands",
            require_mutation=False,
        )
        response = bridge_typed_request(args, {"cmd": "app.commands"}, deadline)
        if response.get("ok") is True and response.get("cmd") != "app.commands":
            raise RuntimeError("Bridge response command did not match app.commands.")
        print_json(response)
        return 0 if response.get("ok") is True else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def command_bridge_call(args: argparse.Namespace) -> int:
    try:
        raw_args = getattr(args, "args_json", None)
        if raw_args is None:
            parsed_args: dict[str, object] = {}
        else:
            try:
                loaded = json.loads(raw_args)
            except json.JSONDecodeError as exc:
                raise ValueError(f"Invalid --args-json payload: {exc}") from exc
            if not isinstance(loaded, dict):
                raise ValueError("--args-json must decode to a JSON object.")
            parsed_args = loaded
        deadline = time.monotonic() + max(args.timeout_ms, 1) / 1000.0
        require_bridge_v2(
            args,
            deadline,
            required_capability="app-commands",
            require_mutation=True,
        )
        response = bridge_typed_request(
            args,
            {"cmd": "app.call", "name": args.name, "args": parsed_args},
            deadline,
        )
        require_background_response(response, "app.call")
        print_json(response)
        return 0 if response.get("ok") is True else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def command_bridge_layout_check(args: argparse.Namespace) -> int:
    try:
        deadline = time.monotonic() + max(args.timeout_ms, 1) / 1000.0
        payload: dict[str, object] = {"cmd": "form.layoutCheck"}
        if getattr(args, "form", None):
            payload["form"] = args.form
        elif getattr(args, "form_hwnd", None) is not None:
            if args.form_hwnd <= 0:
                raise ValueError("--form-hwnd must be a positive integer.")
            payload["target"] = "handle"
            payload["handle"] = args.form_hwnd
        else:
            payload["target"] = "focused"

        ppis: list[int] | None = getattr(args, "ppis", None)
        current_only = bool(getattr(args, "current_only", False))
        if current_only:
            payload["ppis"] = []
        elif ppis is not None:
            for ppi in ppis:
                if ppi < 96 or ppi > 480:
                    raise ValueError(f"Requested PPI {ppi} is outside the allowed range 96..480.")
            payload["ppis"] = ppis

        require_mutation = (not current_only) and (ppis is None)
        require_bridge_v2(
            args,
            deadline,
            required_capability="form-layout-check",
            require_mutation=require_mutation,
        )
        response = bridge_typed_request(args, payload, deadline)
        if response.get("ok") is True:
            if response.get("mutated") is True:
                require_background_response(response, "form.layoutCheck")
            elif response.get("cmd") != "form.layoutCheck":
                raise RuntimeError("Bridge response command did not match form.layoutCheck.")
        print_json(response)
        return 0 if response.get("ok") is True else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def get_process_exe_path(pid: int) -> str | None:
    if pid <= 0 or not hasattr(kernel32, "QueryFullProcessImageNameW"):
        return None
    handle = kernel32.OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, pid)
    if not handle:
        return None
    try:
        size = wintypes.DWORD(1024)
        buffer = ctypes.create_unicode_buffer(size.value)
        if not kernel32.QueryFullProcessImageNameW(handle, 0, buffer, ctypes.byref(size)):
            return None
        return buffer.value or None
    finally:
        kernel32.CloseHandle(handle)


def enumerate_bridge_pipes() -> list[tuple[str, int]]:
    results: list[tuple[str, int]] = []
    try:
        names = os.listdir(PIPE_PREFIX)
    except OSError:
        return results
    for name in sorted(names):
        if not name.startswith(BRIDGE_PIPE_NAME_PREFIX):
            continue
        suffix = name[len(BRIDGE_PIPE_NAME_PREFIX) :]
        if suffix.isdigit():
            results.append((name, int(suffix)))
    return results


def command_bridge_targets(args: argparse.Namespace) -> int:
    try:
        targets: list[dict[str, object]] = []
        for pipe_name, pid in enumerate_bridge_pipes():
            windows = matching_windows(pid, None, include_title=True)
            captions = [str(w.get("title") or "") for w in windows if w.get("title")]
            entry: dict[str, object] = {
                "pipeName": pipe_name,
                "pid": pid,
                "exePath": get_process_exe_path(pid),
                "captions": captions,
            }
            if getattr(args, "probe", False):
                try:
                    probe_response = bridge_request_bounded(
                        pipe_name,
                        json.dumps({"cmd": "hello"}, separators=(",", ":")),
                        max(1, int(args.timeout_ms)),
                    )
                    entry["probe"] = probe_response
                except Exception as exc:  # noqa: BLE001 - per-target probe isolation
                    entry["probe"] = {"ok": False, "error": str(exc)}
            targets.append(entry)
        print_json({"ok": True, "action": "bridge-targets", "targets": targets, "count": len(targets)})
        return 0
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def command_bridge_select(args: argparse.Namespace) -> int:
    if args.index is not None:
        values = {"index": args.index}
    elif args.text is not None:
        values = {"text": args.text}
    elif args.indices is not None:
        values = {"indices": args.indices}
    elif args.texts is not None:
        values = {"texts": args.texts}
    else:
        values = {"indices": []}
    return run_typed_bridge_mutation(args, "control.select", values)


def command_bridge_focus(args: argparse.Namespace) -> int:
    return run_typed_bridge_mutation(args, "control.focus")


def command_bridge_tab(args: argparse.Namespace) -> int:
    try:
        deadline = time.monotonic() + max(args.timeout_ms, 1) / 1000.0
        require_bridge_v2(args, deadline)
        response = bridge_typed_request(args, {"cmd": "keyboard.tab", "shift": bool(args.shift)}, deadline)
        require_background_response(response, "keyboard.tab")
        print_json(response)
        return 0 if response.get("ok") is True else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def build_bridge_forms_response(
    args: argparse.Namespace,
    timeout_ms: int,
    bounded: bool = False,
) -> dict[str, object]:
    request = json.dumps({"cmd": "forms.list"}, separators=(",", ":"))
    request_func = bridge_request_bounded if bounded else bridge_request
    response = request_func(args.pipe_name, request, timeout_ms)
    forms = response.get("forms")
    items = [item for item in forms if isinstance(item, dict)] if isinstance(forms, list) else []
    matches = filter_and_project(items, args)
    return {
        "ok": response.get("ok") is True,
        "command": "bridge-forms",
        "count": len(matches),
        "matches": matches,
        "responseError": response.get("errorCode"),
    }


def build_bridge_find_response(
    args: argparse.Namespace,
    timeout_ms: int,
    bounded: bool = False,
) -> dict[str, object]:
    if not getattr(args, "control_name", None) and not getattr(args, "ref", None):
        return build_bridge_forms_response(args, timeout_ms, bounded)
    deadline = time.monotonic() + max(1, timeout_ms) / 1000.0
    request_func = bridge_request_bounded if bounded else bridge_request
    request = build_bridge_control_resolve_request(args)
    response = request_func(args.pipe_name, request, timeout_ms)
    control = response.get("control")
    fields = set(requested_fields(args))
    detail_fields = {"caption", "value", "hint", "accessibleName", "helpText"}
    needs_detail = getattr(args, "value", None) is not None or bool(fields & detail_fields)
    if response.get("ok") is True and isinstance(control, dict) and needs_detail:
        remaining_ms = max(0, round((deadline - time.monotonic()) * 1000))
        if remaining_ms <= 0:
            raise TimeoutError("Control detail enrichment exceeded the remaining discovery deadline.")
        detail_request = json.dumps(
            {
                "cmd": "control.info",
                "ref": control.get("ref"),
                "detail": "full",
                "includeAccessibility": False,
            },
            separators=(",", ":"),
        )
        detail_response = request_func(args.pipe_name, detail_request, remaining_ms)
        detail_control = detail_response.get("control")
        if detail_response.get("ok") is True and isinstance(detail_control, dict):
            control = {**control, **detail_control}
        else:
            response = detail_response
            control = None
    items = [control] if isinstance(control, dict) else []
    matches = filter_and_project(items, args)
    return {
        "ok": response.get("ok") is True,
        "command": "bridge-find",
        "count": len(matches),
        "matches": matches,
        "responseError": response.get("errorCode"),
    }


def build_windows_list_response(args: argparse.Namespace) -> dict[str, object]:
    items: list[dict[str, object]] = []
    for z_order, hwnd in enumerate(enum_top_windows()):
        item = window_info(hwnd)
        if not item.get("visible"):
            continue
        owner = user32.GetWindow(hwnd, GW_OWNER)
        owner_handle = hwnd_to_int(owner)
        root_owner = user32.GetAncestor(hwnd, GA_ROOTOWNER)
        root_owner_handle = hwnd_to_int(root_owner) or int(item["hwnd"])
        owner_enabled = bool(user32.IsWindowEnabled(owner)) if owner_handle else True
        item.update(
            {
                "zOrder": z_order,
                "ownerHwnd": owner_handle,
                "rootOwnerHwnd": root_owner_handle,
                "ownerEnabled": owner_enabled,
                "likelyModal": owner_handle != 0 and not owner_enabled and bool(item.get("enabled")),
            }
        )
        items.append(item)
    matches = filter_and_project(items, args)
    return {"ok": True, "command": "windows-list", "count": len(matches), "matches": matches}


def command_discovery(args: argparse.Namespace, builder) -> int:
    try:
        result = builder(args)
        print_json(result)
        return 0 if result.get("ok") is True else 2
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc), 2)


def command_bridge_forms(args: argparse.Namespace) -> int:
    return command_discovery(args, lambda value: build_bridge_forms_response(value, value.timeout_ms))


def command_bridge_find(args: argparse.Namespace) -> int:
    return command_discovery(args, lambda value: build_bridge_find_response(value, value.timeout_ms))


def command_windows_list(args: argparse.Namespace) -> int:
    return command_discovery(args, build_windows_list_response)


def poll_until_match(timeout_ms: int, poll_ms: int, lookup) -> tuple[dict[str, object], int, bool]:
    deadline = time.monotonic() + max(0, timeout_ms) / 1000.0
    attempts = 0
    final_evidence: dict[str, object] = {"ok": False, "count": 0, "matches": []}
    while True:
        remaining_ms = max(0, round((deadline - time.monotonic()) * 1000))
        if remaining_ms <= 0:
            return final_evidence, attempts, True
        attempts += 1
        try:
            final_evidence = lookup(remaining_ms)
        except Exception as exc:  # noqa: BLE001 - retained as final bounded-wait evidence
            final_evidence = {
                "ok": False,
                "count": 0,
                "matches": [],
                "error": str(exc),
                "errorType": type(exc).__name__,
            }
        if final_evidence.get("ok") is True and int(final_evidence.get("count") or 0) > 0:
            return final_evidence, attempts, False
        remaining_ms = max(0, round((deadline - time.monotonic()) * 1000))
        if remaining_ms <= 0:
            return final_evidence, attempts, True
        time.sleep(min(max(1, poll_ms), remaining_ms) / 1000.0)


def print_wait_result(
    command_name: str,
    result: dict[str, object],
    attempts: int,
    timed_out: bool,
    waited_ms: int | float,
) -> int:
    if timed_out:
        return fail(
            f"{command_name} reached its deadline without a match.",
            2,
            command=command_name,
            reason="timeout",
            attempts=attempts,
            waitedMs=round(waited_ms, 3),
            finalEvidence=result,
        )
    print_json(
        {
            "ok": True,
            "command": command_name,
            "attempts": attempts,
            "waitedMs": round(waited_ms, 3),
            "count": result.get("count"),
            "matches": result.get("matches"),
        }
    )
    return 0


def command_wait(args: argparse.Namespace, command_name: str, lookup) -> int:
    started = time.perf_counter()
    try:
        result, attempts, timed_out = poll_until_match(args.timeout_ms, args.poll_ms, lookup)
        return print_wait_result(command_name, result, attempts, timed_out, elapsed_ms_since(started))
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(
            str(exc),
            2,
            command=command_name,
            reason="wait-failed",
            waitedMs=elapsed_ms_since(started),
        )


def command_wait_window(args: argparse.Namespace) -> int:
    return command_wait(args, "wait-window", lambda _remaining: build_windows_list_response(args))


def command_wait_form(args: argparse.Namespace) -> int:
    return command_wait(
        args,
        "wait-form",
        lambda remaining: build_bridge_forms_response(args, remaining, True),
    )


def command_wait_control(args: argparse.Namespace) -> int:
    return command_wait(
        args,
        "wait-control",
        lambda remaining: build_bridge_find_response(args, remaining, True),
    )


def hwnd_to_int(hwnd: object) -> int:
    value = getattr(hwnd, "value", hwnd)
    return int(value or 0)


def int_to_hwnd(value: int) -> wintypes.HWND:
    return wintypes.HWND(int(value))


def get_window_text(hwnd: wintypes.HWND) -> str:
    length = user32.GetWindowTextLengthW(hwnd)
    if length <= 0:
        return ""
    buffer = ctypes.create_unicode_buffer(length + 1)
    user32.GetWindowTextW(hwnd, buffer, len(buffer))
    return buffer.value


def get_class_name(hwnd: wintypes.HWND) -> str:
    buffer = ctypes.create_unicode_buffer(256)
    user32.GetClassNameW(hwnd, buffer, len(buffer))
    return buffer.value


def get_window_pid_and_thread(hwnd: wintypes.HWND) -> tuple[int, int]:
    pid = wintypes.DWORD(0)
    thread_id = user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
    return int(pid.value), int(thread_id)


def get_window_rect(hwnd: wintypes.HWND) -> dict[str, int]:
    rect = RECT()
    if not user32.GetWindowRect(hwnd, ctypes.byref(rect)):
        return {"left": 0, "top": 0, "right": 0, "bottom": 0, "width": 0, "height": 0}
    return {
        "left": int(rect.left),
        "top": int(rect.top),
        "right": int(rect.right),
        "bottom": int(rect.bottom),
        "width": int(rect.right - rect.left),
        "height": int(rect.bottom - rect.top),
    }


def window_info(hwnd: wintypes.HWND, include_title: bool = True) -> dict[str, object]:
    pid, thread_id = get_window_pid_and_thread(hwnd)
    foreground = hwnd_to_int(user32.GetForegroundWindow()) == hwnd_to_int(hwnd)
    return {
        "hwnd": hwnd_to_int(hwnd),
        "pid": pid,
        "threadId": thread_id,
        "title": get_window_text(hwnd) if include_title else "",
        "className": get_class_name(hwnd),
        "visible": bool(user32.IsWindowVisible(hwnd)),
        "enabled": bool(user32.IsWindowEnabled(hwnd)),
        "foreground": foreground,
        "rect": get_window_rect(hwnd),
    }


def enum_top_windows() -> list[wintypes.HWND]:
    windows: list[wintypes.HWND] = []

    @EnumWindowsProc
    def callback(hwnd: wintypes.HWND, _lparam: wintypes.LPARAM) -> bool:
        windows.append(hwnd)
        return True

    if not user32.EnumWindows(callback, 0):
        raise OSError(f"EnumWindows failed: {ctypes.get_last_error()}")
    return windows


def matching_windows(pid: int | None, title_contains: str | None, include_title: bool = True) -> list[dict[str, object]]:
    title_filter = (title_contains or "").lower()
    result: list[dict[str, object]] = []
    for hwnd in enum_top_windows():
        item = window_info(hwnd, include_title or bool(title_filter))
        if not item["visible"]:
            continue
        if pid is not None and item["pid"] != pid:
            continue
        if title_filter and title_filter not in str(item["title"]).lower():
            continue
        result.append(item)
    result.sort(key=lambda item: (not bool(item["title"]), -int(item["rect"]["width"]) * int(item["rect"]["height"])))
    return result


def resolve_target_window(args: argparse.Namespace, include_title: bool = True) -> tuple[dict[str, object], list[dict[str, object]]]:
    if args.hwnd is None and args.pid is None and not args.title_contains:
        raise ValueError("Provide --hwnd, --pid, or --title-contains.")
    if args.hwnd is not None:
        target = window_info(int_to_hwnd(args.hwnd), include_title or bool(args.title_contains))
        return target, [target]
    matches = matching_windows(args.pid, args.title_contains, include_title)
    if not matches:
        raise LookupError("No matching visible top-level window was found.")
    return matches[0], matches


def target_or_foreground_window(
    args: argparse.Namespace,
    include_title: bool = True,
) -> tuple[dict[str, object], list[dict[str, object]]]:
    if getattr(args, "focused", False) or (
        getattr(args, "hwnd", None) is None
        and getattr(args, "pid", None) is None
        and not getattr(args, "title_contains", None)
    ):
        hwnd = user32.GetForegroundWindow()
        target = window_info(hwnd, include_title)
        return target, [target]
    return resolve_target_window(args, include_title)


def hwnd_child_windows(hwnd: wintypes.HWND, max_count: int | None = None) -> list[wintypes.HWND]:
    result: list[wintypes.HWND] = []
    child = user32.GetWindow(hwnd, GW_CHILD)
    seen: set[int] = set()
    while hwnd_to_int(child):
        value = hwnd_to_int(child)
        if value in seen:
            break
        seen.add(value)
        result.append(child)
        if max_count is not None and len(result) >= max_count:
            break
        child = user32.GetWindow(child, GW_HWNDNEXT)
    return result


def point_center(rect: dict[str, int]) -> dict[str, int]:
    return {
        "x": int(rect["left"] + rect["width"] // 2),
        "y": int(rect["top"] + rect["height"] // 2),
    }


def hwnd_map_node(
    hwnd: wintypes.HWND,
    depth: int,
    max_depth: int,
    max_children: int,
    seen: set[int],
    include_title: bool = True,
) -> tuple[dict[str, object], int]:
    hwnd_value = hwnd_to_int(hwnd)
    if hwnd_value in seen:
        return {"hwnd": hwnd_value, "depth": depth, "cycle": True, "children": []}, 0
    seen.add(hwnd_value)

    pid, thread_id = get_window_pid_and_thread(hwnd)
    rect = get_window_rect(hwnd)
    item: dict[str, object] = {
        "hwnd": hwnd_value,
        "depth": depth,
        "pid": pid,
        "threadId": thread_id,
        "className": get_class_name(hwnd),
        "visible": bool(user32.IsWindowVisible(hwnd)),
        "enabled": bool(user32.IsWindowEnabled(hwnd)),
        "rect": rect,
        "targetPoints": {"center": point_center(rect)},
        "children": [],
    }
    if include_title:
        item["title"] = get_window_text(hwnd)

    count = 1
    if depth < max_depth:
        children: list[dict[str, object]] = []
        for child in hwnd_child_windows(hwnd, max_children):
            child_item, child_count = hwnd_map_node(child, depth + 1, max_depth, max_children, seen, include_title)
            children.append(child_item)
            count += child_count
        item["children"] = children
    return item, count


def build_win32_map_response(args: argparse.Namespace) -> dict[str, object]:
    detail = getattr(args, "detail", "full")
    include_title = detail != "geometry"
    target, matches = target_or_foreground_window(args, include_title)
    root, count = hwnd_map_node(
        int_to_hwnd(int(target["hwnd"])),
        0,
        max(0, int(args.max_depth)),
        max(1, int(args.max_children)),
        set(),
        include_title,
    )
    return {
        "ok": True,
        "source": "win32",
        "detail": detail,
        "target": target,
        "nodeCount": count,
        "root": root,
        "matches": matches[:5],
    }


def command_win32_map(args: argparse.Namespace) -> int:
    started = time.perf_counter()
    try:
        result = build_win32_map_response(args)
        result["elapsedMs"] = elapsed_ms_since(started)
        print_json(result)
        return 0
    except LookupError as exc:
        return fail(str(exc), pid=args.pid, titleContains=args.title_contains)
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def build_fast_map_bridge_request(args: argparse.Namespace) -> str:
    validate_fast_map_target(args)
    payload: dict[str, object] = {
        "cmd": "form.map",
        "target": args.target,
        "detail": getattr(args, "detail", "geometry"),
        "includeAccessibility": False,
        "visibleOnly": True,
    }
    if args.target == "handle":
        if args.handle is None:
            raise ValueError("--handle is required when --target handle is used.")
        payload["handle"] = args.handle
    elif args.target == "name":
        if not args.name:
            raise ValueError("--name is required when --target name is used.")
        payload["name"] = args.name
    return json.dumps(payload, separators=(",", ":"))


def default_bridge_pipe_name_for_pid(pid: int | None) -> str | None:
    if pid is None or pid <= 0:
        return None
    return f"MaxLogicAccessibilityAgentBridge.{pid}"


def fast_map_bridge_args_for_handle(args: argparse.Namespace, hwnd: int) -> argparse.Namespace:
    return argparse.Namespace(
        target="handle",
        handle=hwnd,
        name=None,
        pid=getattr(args, "pid", None),
        title_contains=getattr(args, "title_contains", None),
        max_depth=getattr(args, "max_depth", 4),
        max_children=getattr(args, "max_children", 200),
        timeout_ms=getattr(args, "timeout_ms", 5000),
        detail=getattr(args, "detail", "geometry"),
    )


def default_bridge_target_for_fast_map(args: argparse.Namespace) -> tuple[str | None, argparse.Namespace]:
    if args.pid is not None:
        matches = matching_windows(args.pid, args.title_contains, include_title=bool(args.title_contains))
        if matches:
            hwnd = int(matches[0]["hwnd"])
            return default_bridge_pipe_name_for_pid(args.pid), fast_map_bridge_args_for_handle(args, hwnd)
        return default_bridge_pipe_name_for_pid(args.pid), args

    if args.target == "handle" and args.handle is not None:
        pid, _thread_id = get_window_pid_and_thread(int_to_hwnd(args.handle))
        return default_bridge_pipe_name_for_pid(pid), args

    if args.target == "focused" and not args.title_contains:
        hwnd = hwnd_to_int(user32.GetForegroundWindow())
        if hwnd:
            pid, _thread_id = get_window_pid_and_thread(int_to_hwnd(hwnd))
            return default_bridge_pipe_name_for_pid(pid), fast_map_bridge_args_for_handle(args, hwnd)

    if args.title_contains:
        matches = matching_windows(None, args.title_contains, include_title=True)
        if matches:
            hwnd = int(matches[0]["hwnd"])
            return default_bridge_pipe_name_for_pid(int(matches[0]["pid"])), fast_map_bridge_args_for_handle(args, hwnd)

    return None, args


def default_bridge_target_for_fast_semantic_map(args: argparse.Namespace) -> tuple[str | None, argparse.Namespace]:
    if (
        args.pid is not None
        and not args.title_contains
        and args.target == "focused"
        and args.handle is None
        and not args.name
    ):
        return default_bridge_pipe_name_for_pid(args.pid), args

    return default_bridge_target_for_fast_map(args)


def validate_fast_map_target(args: argparse.Namespace) -> None:
    if args.target == "handle" and args.handle is None:
        raise ValueError("--handle is required when --target handle is used.")
    if args.target == "name" and not args.name:
        raise ValueError("--name is required when --target name is used.")


def build_fast_map_win32_args(args: argparse.Namespace) -> argparse.Namespace:
    validate_fast_map_target(args)
    hwnd = args.handle if args.target == "handle" else None
    title_contains = args.title_contains
    if args.target == "name" and args.name and not title_contains:
        title_contains = args.name
    focused = args.target == "focused" and hwnd is None and args.pid is None and not title_contains
    return argparse.Namespace(
        focused=focused,
        hwnd=hwnd,
        pid=args.pid,
        title_contains=title_contains,
        max_depth=args.max_depth,
        max_children=args.max_children,
        detail=getattr(args, "detail", "geometry"),
    )


def command_fast_map(args: argparse.Namespace) -> int:
    started = time.perf_counter()
    attempts: list[dict[str, object]] = []
    try:
        validate_fast_map_target(args)
    except ValueError as exc:
        return fail(str(exc))

    auto_bridge_probe = args.pipe_name is None
    bridge_args = args
    if args.pipe_name:
        bridge_pipe_name = args.pipe_name
    else:
        bridge_pipe_name, bridge_args = default_bridge_target_for_fast_map(args)

    if bridge_pipe_name:
        try:
            request = build_fast_map_bridge_request(bridge_args)
            if auto_bridge_probe:
                response_timeout_ms = min(
                    args.timeout_ms, getattr(args, "bridge_response_timeout_ms", AUTO_BRIDGE_RESPONSE_TIMEOUT_MS)
                )
                result = bridge_request(
                    bridge_pipe_name, request, response_timeout_ms, connect_timeout_ms=AUTO_BRIDGE_PROBE_TIMEOUT_MS
                )
            else:
                result = bridge_request(bridge_pipe_name, request, args.timeout_ms)
            if result.get("ok") is not False:
                result = dict(result)
                if "elapsedMs" in result:
                    result["bridgeElapsedMs"] = result["elapsedMs"]
                if "elapsedTicks" in result:
                    result["bridgeElapsedTicks"] = result["elapsedTicks"]
                result["mapSource"] = "maxlogic-bridge"
                result["elapsedMs"] = elapsed_ms_since(started)
                print_json(result)
                return 0
            attempts.append({"source": "maxlogic-bridge", "ok": False, "response": result})
        except Exception as exc:  # noqa: BLE001 - fallback boundary
            attempts.append({"source": "maxlogic-bridge", "pipeName": bridge_pipe_name, "ok": False, "error": str(exc)})

    try:
        result = build_win32_map_response(build_fast_map_win32_args(args))
        result["mapSource"] = "win32"
        result["elapsedMs"] = elapsed_ms_since(started)
        if attempts:
            result["fallbackAttempts"] = attempts
        print_json(result)
        return 0
    except LookupError as exc:
        return fail(str(exc), attempts=attempts, pid=args.pid, titleContains=args.title_contains)
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc), attempts=attempts)


def build_fast_semantic_uia_args(
    args: argparse.Namespace,
    fallback_attempts: list[dict[str, object]] | None = None,
) -> argparse.Namespace:
    title_contains = getattr(args, "title_contains", None)
    hwnd = None
    pid = getattr(args, "pid", None)
    focused = False

    if args.target == "handle":
        hwnd = args.handle
    elif args.target == "name":
        title_contains = title_contains or args.name
    elif pid is None and not title_contains:
        focused = True

    return argparse.Namespace(
        focused=focused,
        hwnd=hwnd,
        pid=pid,
        title_contains=title_contains,
        max_depth=getattr(args, "max_depth", 3),
        max_children=getattr(args, "max_children", 200),
        detail=getattr(args, "detail", "full"),
        cache=True,
        plain=False,
        timeout_ms=getattr(args, "timeout_ms", 10000),
        fallback_attempts=fallback_attempts or [],
    )


def command_fast_semantic_map(args: argparse.Namespace) -> int:
    started = time.perf_counter()
    attempts: list[dict[str, object]] = []
    try:
        validate_fast_map_target(args)
    except ValueError as exc:
        return fail(str(exc))

    auto_bridge_probe = args.pipe_name is None
    bridge_args = args
    if args.pipe_name:
        bridge_pipe_name = args.pipe_name
    else:
        bridge_pipe_name, bridge_args = default_bridge_target_for_fast_semantic_map(args)

    if bridge_pipe_name:
        try:
            bridge_timeout_ms = (
                min(args.timeout_ms, AUTO_SEMANTIC_BRIDGE_PROBE_TIMEOUT_MS)
                if auto_bridge_probe
                else args.timeout_ms
            )
            result = bridge_request(bridge_pipe_name, build_bridge_provider_map_request(bridge_args), bridge_timeout_ms)
            if result.get("ok") is not False:
                result = dict(result)
                if "elapsedMs" in result:
                    result["bridgeElapsedMs"] = result["elapsedMs"]
                if "elapsedTicks" in result:
                    result["bridgeElapsedTicks"] = result["elapsedTicks"]
                result["mapSource"] = "maxlogic-provider"
                result["semanticBypass"] = True
                result["elapsedMs"] = elapsed_ms_since(started)
                print_json(result)
                return 0
            attempts.append({"source": "maxlogic-provider", "ok": False, "response": result})
        except Exception as exc:  # noqa: BLE001 - fallback boundary
            attempts.append({"source": "maxlogic-provider", "pipeName": bridge_pipe_name, "ok": False, "error": str(exc)})

    return command_uia_cache_map(build_fast_semantic_uia_args(args, attempts))


def command_foreground_window(_args: argparse.Namespace) -> int:
    hwnd = user32.GetForegroundWindow()
    print_json({"ok": hwnd_to_int(hwnd) != 0, "window": window_info(hwnd)})
    return 0


def write_bitmap(path: Path, width: int, height: int, pixels: bytes) -> None:
    image_size = len(pixels)
    file_header_size = 14
    dib_header_size = 40
    offset = file_header_size + dib_header_size
    file_size = offset + image_size
    with path.open("wb") as handle:
        handle.write(struct.pack("<2sIHHI", b"BM", file_size, 0, 0, offset))
        handle.write(struct.pack("<IiiHHIIiiII", dib_header_size, width, -height, 1, 32, 0, image_size, 0, 0, 0, 0))
        handle.write(pixels)


def capture_window_pixels(hwnd: wintypes.HWND) -> tuple[dict[str, int], int, int, bytes, str]:
    rect = get_window_rect(hwnd)
    width = int(rect["width"])
    height = int(rect["height"])
    if width <= 0 or height <= 0:
        raise ValueError("Window has no capturable area.")

    source_dc = user32.GetWindowDC(hwnd)
    if not source_dc:
        raise OSError(f"GetWindowDC failed: {ctypes.get_last_error()}")
    memory_dc = 0
    bitmap = 0
    old_bitmap = 0
    try:
        memory_dc = gdi32.CreateCompatibleDC(source_dc)
        if not memory_dc:
            raise OSError(f"CreateCompatibleDC failed: {ctypes.get_last_error()}")
        bitmap = gdi32.CreateCompatibleBitmap(source_dc, width, height)
        if not bitmap:
            raise OSError(f"CreateCompatibleBitmap failed: {ctypes.get_last_error()}")
        old_bitmap = gdi32.SelectObject(memory_dc, bitmap)
        method = "PrintWindow"
        if not user32.PrintWindow(hwnd, memory_dc, PW_RENDERFULLCONTENT):
            method = "BitBlt"
            if not gdi32.BitBlt(memory_dc, 0, 0, width, height, source_dc, 0, 0, SRCCOPY):
                raise OSError(f"BitBlt failed: {ctypes.get_last_error()}")

        info = BITMAPINFO()
        info.bmiHeader.biSize = ctypes.sizeof(BITMAPINFOHEADER)
        info.bmiHeader.biWidth = width
        info.bmiHeader.biHeight = -height
        info.bmiHeader.biPlanes = 1
        info.bmiHeader.biBitCount = 32
        image_size = width * height * 4
        buffer = ctypes.create_string_buffer(image_size)
        scan_lines = gdi32.GetDIBits(memory_dc, bitmap, 0, height, buffer, ctypes.byref(info), 0)
        if scan_lines != height:
            raise OSError(f"GetDIBits failed: {ctypes.get_last_error()}")
        return rect, width, height, buffer.raw, method
    finally:
        if old_bitmap:
            gdi32.SelectObject(memory_dc, old_bitmap)
        if bitmap:
            gdi32.DeleteObject(bitmap)
        if memory_dc:
            gdi32.DeleteDC(memory_dc)
        user32.ReleaseDC(hwnd, source_dc)


def capture_window_bitmap(hwnd: wintypes.HWND, output_path: Path) -> dict[str, object]:
    _rect, width, height, pixels, method = capture_window_pixels(hwnd)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    write_bitmap(output_path, width, height, pixels)
    return {"method": method, "width": width, "height": height, "bytes": output_path.stat().st_size}


def crop_bgra_pixels(
    pixels: bytes,
    width: int,
    height: int,
    crop_left: int,
    crop_top: int,
    crop_right: int,
    crop_bottom: int,
) -> tuple[int, int, bytes]:
    left = max(0, min(width, crop_left))
    top = max(0, min(height, crop_top))
    right = max(0, min(width, crop_right))
    bottom = max(0, min(height, crop_bottom))
    if right <= left or bottom <= top:
        raise ValueError("Control bounds lie outside the captured window.")
    stride = width * 4
    x_start = left * 4
    x_end = right * 4
    cropped = b"".join(pixels[row * stride + x_start : row * stride + x_end] for row in range(top, bottom))
    return right - left, bottom - top, cropped


def capture_control_bitmap(
    root_hwnd: wintypes.HWND,
    control_rect: dict[str, int],
    output_path: Path,
) -> tuple[dict[str, int], dict[str, int], dict[str, object]]:
    win_rect, win_width, win_height, pixels, method = capture_window_pixels(root_hwnd)
    rel_left = int(control_rect["left"]) - int(win_rect["left"])
    rel_top = int(control_rect["top"]) - int(win_rect["top"])
    rel_right = int(control_rect["right"]) - int(win_rect["left"])
    rel_bottom = int(control_rect["bottom"]) - int(win_rect["top"])
    crop_width, crop_height, cropped_pixels = crop_bgra_pixels(
        pixels, win_width, win_height, rel_left, rel_top, rel_right, rel_bottom
    )
    output_path.parent.mkdir(parents=True, exist_ok=True)
    write_bitmap(output_path, crop_width, crop_height, cropped_pixels)
    crop_rect = {
        "left": max(0, rel_left),
        "top": max(0, rel_top),
        "right": min(win_width, rel_right),
        "bottom": min(win_height, rel_bottom),
        "width": crop_width,
        "height": crop_height,
    }
    capture = {
        "method": method,
        "width": crop_width,
        "height": crop_height,
        "bytes": output_path.stat().st_size,
    }
    return win_rect, crop_rect, capture


def command_screenshot_control(args: argparse.Namespace) -> int:
    try:
        deadline = time.monotonic() + max(args.timeout_ms, 1) / 1000.0
        target = build_bridge_target(args)
        payload = {"cmd": "control.resolve", **target, "detail": "target"}
        response = bridge_typed_request(args, payload, deadline)
        if response.get("ok") is not True:
            print_json(response)
            return 2
        control = response.get("control")
        if not isinstance(control, dict):
            raise RuntimeError("Bridge control.resolve response did not include control metadata.")
        root_hwnd_int = int(control.get("rootHandle") or control.get("formHandle") or 0)
        if root_hwnd_int <= 0:
            raise RuntimeError("Resolved control does not have an allocated top-level window handle.")
        screen_rect = control.get("screenRect")
        if not isinstance(screen_rect, dict):
            raise RuntimeError("Resolved control does not include screenRect geometry.")
        control_rect = {
            "left": int(screen_rect["left"]),
            "top": int(screen_rect["top"]),
            "right": int(screen_rect["right"]),
            "bottom": int(screen_rect["bottom"]),
        }
        if control_rect["right"] <= control_rect["left"] or control_rect["bottom"] <= control_rect["top"]:
            raise ValueError("Resolved control has no capturable area.")
        output_path = Path(args.output).resolve()
        win_rect, crop_rect, capture = capture_control_bitmap(
            int_to_hwnd(root_hwnd_int), control_rect, output_path
        )
        print_json(
            {
                "ok": True,
                "action": "screenshot-control",
                "path": str(output_path),
                "control": control,
                "windowRect": win_rect,
                "cropRect": crop_rect,
                "capture": capture,
            }
        )
        return 0
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def clean_mnemonic_caption(text: str) -> str:
    result: list[str] = []
    index = 0
    length = len(text)
    while index < length:
        ch = text[index]
        if ch == "&":
            if index + 1 < length and text[index + 1] == "&":
                result.append("&")
                index += 2
                continue
            index += 1
            continue
        result.append(ch)
        index += 1
    return "".join(result).strip()


TASK_DIALOG_TITLEBAR_AUTOMATION_IDS = frozenset({"close", "minimize", "maximize", "system"})


def parse_dialog_button_id_from_automation_id(automation_id: str) -> int | None:
    text = (automation_id or "").strip()
    if not text:
        return None
    if text.isdigit():
        return int(text)
    if text.lower().startswith("commandbutton_"):
        suffix = text.split("_", 1)[1]
        if suffix.isdigit():
            return int(suffix)
    return None


def build_task_dialog_inspect_script(hwnd: int) -> str:
    return f"""
{POWERSHELL_DPI_AWARENESS_PREAMBLE}
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$lRoot = [System.Windows.Automation.AutomationElement]::FromHandle([IntPtr]{int(hwnd)})
if ($null -eq $lRoot) {{ throw 'TaskDialog AutomationElement not found.' }}
$lWalker = [System.Windows.Automation.TreeWalker]::RawViewWalker
function Test-InTitleBar($aElement) {{
    $lAnc = $lWalker.GetParent($aElement)
    while ($null -ne $lAnc -and $lAnc -ne $lRoot) {{
        if ($lAnc.Current.ControlType -eq [System.Windows.Automation.ControlType]::TitleBar) {{
            return $true
        }}
        $lAnc = $lWalker.GetParent($lAnc)
    }}
    return $false
}}
$lButtons = @()
$lTexts = @()
foreach ($lEl in $lRoot.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)) {{
    $lCur = $lEl.Current
    if ($lCur.IsOffscreen) {{ continue }}
    if (Test-InTitleBar $lEl) {{ continue }}
    $lAid = [string]$lCur.AutomationId
    $lCls = [string]$lCur.ClassName
    $lIsBtn = ($lCur.ControlType -eq [System.Windows.Automation.ControlType]::Button) -or ($lCls -eq 'CCPushButton') -or ($lAid -match '^(?i)CommandButton_\\d+$')
    if ($lIsBtn) {{
        $lButtons += [pscustomobject]@{{
            caption = [string]$lCur.Name
            automationId = $lAid
            enabled = [bool]$lCur.IsEnabled
            hwnd = [int64]$lCur.NativeWindowHandle
        }}
    }} elseif ($lCur.ControlType -eq [System.Windows.Automation.ControlType]::Text) {{
        $lName = ([string]$lCur.Name).Trim()
        if ($lName -ne '') {{ $lTexts += $lName }}
    }}
}}
[pscustomobject]@{{
    buttons = $lButtons
    texts = $lTexts
}} | ConvertTo-Json -Depth 10 -Compress
"""


def build_task_dialog_invoke_script(hwnd: int, automation_id: str, caption: str) -> str:
    aid_json = json.dumps(automation_id)
    cap_json = json.dumps(caption)
    return f"""
{POWERSHELL_DPI_AWARENESS_PREAMBLE}
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$lRoot = [System.Windows.Automation.AutomationElement]::FromHandle([IntPtr]{int(hwnd)})
if ($null -eq $lRoot) {{ throw 'TaskDialog AutomationElement not found.' }}
$lWalker = [System.Windows.Automation.TreeWalker]::RawViewWalker
$lTargetAid = ConvertFrom-Json '{aid_json.replace("'", "''")}'
$lTargetCap = ConvertFrom-Json '{cap_json.replace("'", "''")}'
$lMatches = @()
foreach ($lBtn in $lRoot.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)) {{
    $lCur = $lBtn.Current
    if ($lCur.IsOffscreen -or (-not $lCur.IsEnabled)) {{ continue }}
    $lAid = [string]$lCur.AutomationId
    $lCls = [string]$lCur.ClassName
    $lIsBtn = ($lCur.ControlType -eq [System.Windows.Automation.ControlType]::Button) -or ($lCls -eq 'CCPushButton') -or ($lAid -match '^(?i)CommandButton_\\d+$')
    if (-not $lIsBtn) {{ continue }}
    $lInTitleBar = $false
    $lAnc = $lWalker.GetParent($lBtn)
    while ($null -ne $lAnc -and $lAnc -ne $lRoot) {{
        if ($lAnc.Current.ControlType -eq [System.Windows.Automation.ControlType]::TitleBar) {{
            $lInTitleBar = $true
            break
        }}
        $lAnc = $lWalker.GetParent($lAnc)
    }}
    if ($lInTitleBar) {{ continue }}
    if (($lTargetAid -ne '') -and ($lAid -eq $lTargetAid)) {{
        $lMatches += $lBtn
    }} elseif (($lTargetAid -eq '') -and ([string]$lCur.Name -eq $lTargetCap)) {{
        $lMatches += $lBtn
    }}
}}
if ($lMatches.Count -eq 0) {{ throw 'TaskDialog button was not found or is disabled.' }}
if ($lMatches.Count -gt 1) {{ throw 'Ambiguous TaskDialog button match.' }}
$lPatternObj = $null
if (-not $lMatches[0].TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern, [ref]$lPatternObj)) {{
    throw 'TaskDialog button does not support UIA InvokePattern.'
}}
([System.Windows.Automation.InvokePattern]$lPatternObj).Invoke()
[pscustomobject]@{{ invoked = $true }} | ConvertTo-Json -Compress
"""


def inspect_task_dialog_uia(hwnd: int, timeout_ms: int = 5000) -> tuple[list[dict[str, object]], str]:
    payload = run_powershell_json(build_task_dialog_inspect_script(hwnd), timeout_ms)
    raw_buttons = payload.get("buttons") or []
    if isinstance(raw_buttons, dict):
        raw_buttons = [raw_buttons]
    buttons: list[dict[str, object]] = []
    buttons_by_hwnd: dict[int, int] = {}
    for item in raw_buttons:
        if not isinstance(item, dict):
            continue
        if item.get("isTitleBar") is True:
            continue
        caption = str(item.get("caption") or "")
        automation_id = str(item.get("automationId") or "")
        if automation_id.strip().lower() in TASK_DIALOG_TITLEBAR_AUTOMATION_IDS:
            continue
        ctrl_id = parse_dialog_button_id_from_automation_id(automation_id)
        btn_hwnd = int(item.get("hwnd") or 0)
        entry: dict[str, object] = {
            "caption": caption,
            "cleanCaption": clean_mnemonic_caption(caption),
            "id": ctrl_id,
            "role": DIALOG_ID_ROLES.get(ctrl_id) if ctrl_id is not None else None,
            "hwnd": btn_hwnd,
            "source": "uia",
            "automationId": automation_id,
            "enabled": bool(item.get("enabled", True)),
        }
        if btn_hwnd > 0 and btn_hwnd in buttons_by_hwnd:
            existing_idx = buttons_by_hwnd[btn_hwnd]
            existing = buttons[existing_idx]
            if existing["id"] is None and entry["id"] is not None:
                buttons[existing_idx] = entry
            elif not existing["automationId"] and entry["automationId"]:
                buttons[existing_idx] = entry
            continue
        if btn_hwnd > 0:
            buttons_by_hwnd[btn_hwnd] = len(buttons)
        buttons.append(entry)
    raw_texts = payload.get("texts") or []
    if isinstance(raw_texts, str):
        raw_texts = [raw_texts]
    message = "\n".join(str(t).strip() for t in raw_texts if str(t).strip())
    return buttons, message


def merge_task_dialog_buttons(
    win32_buttons: list[dict[str, object]],
    uia_buttons: list[dict[str, object]],
) -> list[dict[str, object]]:
    if not win32_buttons:
        return uia_buttons
    if not uia_buttons:
        return win32_buttons

    win32_by_hwnd = {int(b["hwnd"]): b for b in win32_buttons if int(b.get("hwnd") or 0) > 0}
    matched_hwnds: set[int] = set()
    merged: list[dict[str, object]] = []
    for ub in uia_buttons:
        ub_hwnd = int(ub.get("hwnd") or 0)
        if ub_hwnd > 0 and ub_hwnd in win32_by_hwnd:
            wb = win32_by_hwnd[ub_hwnd]
            matched_hwnds.add(ub_hwnd)
            caption = str(wb.get("caption") or ub.get("caption") or "")
            ctrl_id = ub.get("id") if ub.get("id") is not None else wb.get("id")
            role = ub.get("role") if ub.get("role") is not None else wb.get("role")
            merged.append(
                {
                    "caption": caption,
                    "cleanCaption": clean_mnemonic_caption(caption),
                    "id": ctrl_id,
                    "role": role,
                    "hwnd": ub_hwnd,
                    "source": "win32",
                    "automationId": str(ub.get("automationId") or ""),
                    "enabled": bool(wb.get("enabled", ub.get("enabled", True))),
                }
            )
        else:
            merged.append(ub)

    for wb in win32_buttons:
        if int(wb.get("hwnd") or 0) not in matched_hwnds:
            merged.append(wb)
    return merged


def invoke_task_dialog_button_uia(hwnd: int, button: dict[str, object], timeout_ms: int = 5000) -> None:
    automation_id = str(button.get("automationId") or "")
    caption = str(button.get("caption") or "")
    payload = run_powershell_json(build_task_dialog_invoke_script(hwnd, automation_id, caption), timeout_ms)
    if payload.get("invoked") is not True:
        raise RuntimeError("TaskDialog UIA Invoke did not report success.")


def collect_descendant_hwnds(parent: wintypes.HWND, max_depth: int = 6) -> list[wintypes.HWND]:
    descendants: list[wintypes.HWND] = []
    stack: list[tuple[wintypes.HWND, int]] = [(parent, 0)]
    while stack:
        current, depth = stack.pop()
        if depth >= max_depth:
            continue
        children = hwnd_child_windows(current)
        for child in children:
            descendants.append(child)
            stack.append((child, depth + 1))
    return descendants


def inspect_native_dialog(hwnd: wintypes.HWND, pid: int, timeout_ms: int = 5000) -> dict[str, object]:
    title = get_window_text(hwnd)
    descendants = collect_descendant_hwnds(hwnd)
    buttons: list[dict[str, object]] = []
    message_parts: list[str] = []
    has_direct_ui = False
    file_name_hwnd = 0

    for child in descendants:
        cls = get_class_name(child)
        cls_lower = cls.lower()
        if cls_lower == "directuihwnd":
            has_direct_ui = True
            continue
        if not user32.IsWindowVisible(child):
            continue
        ctrl_id = int(user32.GetDlgCtrlID(child))
        if cls_lower == "button":
            style = int(user32.GetWindowLongW(child, GWL_STYLE))
            if (style & BS_TYPEMASK) not in PUSH_BUTTON_STYLES:
                continue
            caption = get_window_text(child)
            buttons.append(
                {
                    "caption": caption,
                    "cleanCaption": clean_mnemonic_caption(caption),
                    "id": ctrl_id,
                    "role": DIALOG_ID_ROLES.get(ctrl_id),
                    "hwnd": hwnd_to_int(child),
                    "source": "win32",
                    "automationId": "",
                    "enabled": bool(user32.IsWindowEnabled(child)),
                }
            )
        elif cls_lower == "static":
            text = get_window_text(child).strip()
            if text:
                message_parts.append(text)
        elif cls_lower == "edit":
            if ctrl_id in FILE_DIALOG_EDIT_IDS:
                file_name_hwnd = hwnd_to_int(child)
            elif file_name_hwnd == 0:
                parent_hwnd = user32.GetAncestor(child, 1)
                if parent_hwnd and get_class_name(parent_hwnd).lower() in ("combobox", "comboboxex32"):
                    file_name_hwnd = hwnd_to_int(child)

    kind = "dialog"
    uia_error: str | None = None
    if file_name_hwnd != 0:
        kind = "file-dialog"
        message_parts = []
    elif has_direct_ui:
        kind = "task-dialog"
        try:
            uia_buttons, uia_message = inspect_task_dialog_uia(hwnd_to_int(hwnd), timeout_ms)
        except Exception as exc:  # noqa: BLE001 - fall back to Win32 dialog info when UIA probe fails
            uia_error = str(exc) or exc.__class__.__name__
        else:
            buttons = merge_task_dialog_buttons(buttons, uia_buttons)
            if uia_message:
                message_parts = [uia_message]

    result: dict[str, object] = {
        "hwnd": hwnd_to_int(hwnd),
        "pid": pid,
        "className": DIALOG_CLASS_NAME,
        "kind": kind,
        "title": title,
        "message": "\n".join(message_parts),
        "buttons": buttons,
        "hasFileNameInput": file_name_hwnd != 0,
        "fileNameHwnd": file_name_hwnd,
    }
    if uia_error is not None:
        result["uiaError"] = uia_error
    return result


def list_native_dialogs(pid: int, timeout_ms: int = 5000) -> list[dict[str, object]]:
    dialogs: list[dict[str, object]] = []
    for hwnd in enum_top_windows():
        if not user32.IsWindowVisible(hwnd):
            continue
        win_pid, _ = get_window_pid_and_thread(hwnd)
        if win_pid != pid:
            continue
        if get_class_name(hwnd) != DIALOG_CLASS_NAME:
            continue
        dialogs.append(inspect_native_dialog(hwnd, pid, timeout_ms))
    return dialogs


def match_dialog_button(buttons: list[dict[str, object]], spec: str) -> dict[str, object]:
    query = spec.strip()
    if not query:
        raise ValueError("--button must not be empty.")
    query_lower = query.lower()
    if query.isdigit():
        target_id = int(query)
        matches = [b for b in buttons if b.get("id") == target_id]
    elif query_lower in DIALOG_ID_ROLES.values():
        matches = [b for b in buttons if str(b.get("role") or "").lower() == query_lower]
        if not matches:
            matches = [
                b
                for b in buttons
                if str(b.get("cleanCaption") or "").lower() == query_lower
                or str(b.get("caption") or "").lower() == query_lower
            ]
    else:
        matches = [
            b
            for b in buttons
            if str(b.get("cleanCaption") or "").lower() == query_lower
            or str(b.get("caption") or "").lower() == query_lower
        ]

    if not matches:
        raise LookupError(f"No dialog button matched {spec!r}.")
    if len(matches) > 1:
        raise ValueError(f"Ambiguous dialog button {spec!r}: matched {len(matches)} buttons.")
    return matches[0]


def set_dialog_file_name(file_edit_hwnd: int, file_name: str) -> None:
    buffer = ctypes.create_unicode_buffer(file_name)
    user32.SendMessageW(int_to_hwnd(file_edit_hwnd), WM_SETTEXT, 0, ctypes.addressof(buffer))


def click_classic_dialog_button(button_hwnd: int) -> str:
    """Press a classic dialog button without input and return the method used.

    BM_CLICK only takes effect while the dialog is the active window, so a dialog
    behind another window stayed open. Posting the WM_COMMAND/BN_CLICKED that a
    real click sends to the button's parent works for a background dialog too.
    """
    button = int_to_hwnd(button_hwnd)
    parent = user32.GetAncestor(button, GA_PARENT)
    control_id = int(user32.GetDlgCtrlID(button))
    if hwnd_to_int(parent) != 0 and control_id > 0:
        wparam = (BN_CLICKED << 16) | (control_id & 0xFFFF)
        if not user32.PostMessageW(parent, WM_COMMAND, wparam, button_hwnd):
            raise OSError(f"PostMessageW(WM_COMMAND) failed: {ctypes.get_last_error()}")
        return "WM_COMMAND"
    if not user32.PostMessageW(button, BM_CLICK, 0, 0):
        raise OSError(f"PostMessageW(BM_CLICK) failed: {ctypes.get_last_error()}")
    return "BM_CLICK"


def is_dialog_open(hwnd: int) -> bool:
    handle = int_to_hwnd(hwnd)
    return bool(user32.IsWindow(handle)) and bool(user32.IsWindowVisible(handle))


def wait_for_dialog_closed(hwnd: int, timeout_ms: int) -> bool:
    deadline = time.monotonic() + (max(0, timeout_ms) / 1000.0)
    while True:
        if not is_dialog_open(hwnd):
            return True
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            return False
        time.sleep(min(0.05, remaining))


def command_dialog_list(args: argparse.Namespace) -> int:
    try:
        dialogs = list_native_dialogs(int(args.pid), int(args.timeout_ms))
        print_json(
            {
                "ok": True,
                "action": "dialog-list",
                "pid": int(args.pid),
                "dialogs": dialogs,
                "dialogCount": len(dialogs),
            }
        )
        return 0
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc), pid=args.pid)


def command_dialog_dismiss(args: argparse.Namespace) -> int:
    try:
        wait_ms = max(0, int(getattr(args, "wait_ms", 0)))
        timeout_ms = max(1, int(getattr(args, "timeout_ms", 5000)))
        deadline = time.monotonic() + (wait_ms / 1000.0)
        target_hwnd = getattr(args, "hwnd", None)
        dialog: dict[str, object] | None = None
        last_dialogs: list[dict[str, object]] = []
        while True:
            last_dialogs = list_native_dialogs(int(args.pid), timeout_ms)
            if target_hwnd is not None:
                matched = [d for d in last_dialogs if int(d["hwnd"]) == int(target_hwnd)]
                if matched:
                    dialog = matched[0]
                    break
            else:
                if len(last_dialogs) == 1:
                    dialog = last_dialogs[0]
                    break
                if len(last_dialogs) > 1:
                    return fail(
                        f"Ambiguous native dialogs: found {len(last_dialogs)} visible dialogs for PID {args.pid}; pass --hwnd.",
                        pid=args.pid,
                        dialogCount=len(last_dialogs),
                    )
            if time.monotonic() >= deadline:
                break
            time.sleep(min(0.05, max(0.0, deadline - time.monotonic())))

        if dialog is None:
            return fail(
                "No matching visible native dialog found.",
                pid=args.pid,
                hwnd=target_hwnd,
                dialogCount=len(last_dialogs),
            )

        file_name = getattr(args, "file_name", None)
        if file_name is not None:
            file_edit_hwnd = int(dialog.get("fileNameHwnd") or 0)
            if file_edit_hwnd <= 0:
                return fail(
                    "Dialog does not expose a file-name input control.",
                    pid=args.pid,
                    hwnd=dialog["hwnd"],
                )

        buttons = dialog.get("buttons")
        if not isinstance(buttons, list):
            return fail("Dialog exposes no buttons.", pid=args.pid, hwnd=dialog["hwnd"])
        matched_button = match_dialog_button(buttons, str(args.button))
        if matched_button.get("enabled") is False:
            return fail(
                f"Matched dialog button {args.button!r} is disabled.",
                pid=args.pid,
                hwnd=dialog["hwnd"],
                button=matched_button,
            )

        if file_name is not None:
            set_dialog_file_name(int(dialog["fileNameHwnd"]), str(file_name))

        if matched_button.get("source") == "uia":
            invoke_task_dialog_button_uia(int(dialog["hwnd"]), matched_button, timeout_ms)
            method = "uia-invoke"
        else:
            btn_hwnd = int(matched_button.get("hwnd") or 0)
            if btn_hwnd <= 0:
                return fail("Matched dialog button has no HWND.", pid=args.pid, hwnd=dialog["hwnd"])
            method = click_classic_dialog_button(btn_hwnd)

        dialog_hwnd = int(dialog["hwnd"])
        dismissed = wait_for_dialog_closed(dialog_hwnd, timeout_ms)
        if not dismissed:
            return fail(
                f"Dialog {dialog_hwnd} did not close within {timeout_ms} ms after {method}.",
                action="dialog-dismiss",
                pid=int(args.pid),
                hwnd=dialog_hwnd,
                kind=dialog.get("kind"),
                method=method,
                button=matched_button,
                fileNameSet=file_name is not None,
                dismissed=False,
            )

        print_json(
            {
                "ok": True,
                "action": "dialog-dismiss",
                "pid": int(args.pid),
                "hwnd": dialog_hwnd,
                "kind": dialog.get("kind"),
                "method": method,
                "button": matched_button,
                "fileNameSet": file_name is not None,
                "dismissed": True,
            }
        )
        return 0
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc), pid=args.pid)


def command_screenshot_window(args: argparse.Namespace) -> int:
    try:
        target, matches = resolve_target_window(args)
        output_path = Path(args.output).resolve()
        capture = capture_window_bitmap(int_to_hwnd(int(target["hwnd"])), output_path)
        print_json(
            {
                "ok": True,
                "action": "screenshot-window",
                "path": str(output_path),
                "window": target,
                "capture": capture,
                "matches": matches[:5],
            }
        )
        return 0
    except LookupError as exc:
        return fail(str(exc), pid=args.pid, titleContains=args.title_contains)
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def rect_to_dict(rect: object) -> dict[str, int]:
    return {
        "left": int(rect.left),
        "top": int(rect.top),
        "right": int(rect.right),
        "bottom": int(rect.bottom),
        "width": int(rect.right - rect.left),
        "height": int(rect.bottom - rect.top),
    }


def capped_uia_children(control: object, max_children: int) -> tuple[list[object], int, bool]:
    limit = max(0, int(max_children))
    first_child = getattr(control, "GetFirstChildControl", None)
    if callable(first_child):
        try:
            child = first_child()
        except Exception:
            child = None
        children: list[object] = []
        seen = 0
        while child is not None:
            seen += 1
            if seen <= limit:
                children.append(child)
            if seen > limit:
                break

            next_sibling = getattr(child, "GetNextSiblingControl", None)
            if not callable(next_sibling):
                break
            try:
                child = next_sibling()
            except Exception:
                child = None
        return children, seen, seen > limit

    try:
        children = control.GetChildren()
    except Exception:
        children = []
    return children[:limit], len(children), len(children) > limit


def control_to_dict(
    control: object,
    depth: int,
    max_depth: int,
    max_children: int,
    detail: str = "full",
) -> dict[str, object]:
    item: dict[str, object] = {
        "rect": rect_to_dict(getattr(control, "BoundingRectangle")),
        "children": [],
    }
    if detail != "geometry":
        item.update(
            {
                "name": getattr(control, "Name", ""),
                "automationId": getattr(control, "AutomationId", ""),
                "className": getattr(control, "ClassName", ""),
                "controlType": getattr(control, "ControlTypeName", ""),
                "focused": bool(getattr(control, "HasKeyboardFocus", False)),
                "enabled": bool(getattr(control, "IsEnabled", False)),
            }
        )
    if depth >= max_depth:
        return item
    children, child_count, children_truncated = capped_uia_children(control, max_children)
    item["childCount"] = child_count
    item["childrenTruncated"] = children_truncated
    item["children"] = [
        control_to_dict(child, depth + 1, max_depth, max_children, detail)
        for child in children
    ]
    return item


def ps_literal(value: str) -> str:
    return "'" + value.replace("'", "''") + "'"


def build_uia_cache_map_script(
    hwnd: int,
    focused: bool,
    max_depth: int,
    max_children: int,
    detail: str,
) -> str:
    property_adds = [
        "$lRequest.Add([System.Windows.Automation.AutomationElement]::BoundingRectangleProperty)"
    ]
    semantic_fields = ""
    if detail != "geometry":
        property_adds.extend(
            [
                "$lRequest.Add([System.Windows.Automation.AutomationElement]::NameProperty)",
                "$lRequest.Add([System.Windows.Automation.AutomationElement]::AutomationIdProperty)",
                "$lRequest.Add([System.Windows.Automation.AutomationElement]::ClassNameProperty)",
                "$lRequest.Add([System.Windows.Automation.AutomationElement]::ControlTypeProperty)",
                "$lRequest.Add([System.Windows.Automation.AutomationElement]::HasKeyboardFocusProperty)",
                "$lRequest.Add([System.Windows.Automation.AutomationElement]::IsEnabledProperty)",
            ]
        )
        semantic_fields = """
    $lItem.name = [string](Get-CachedValue $aElement ([System.Windows.Automation.AutomationElement]::NameProperty))
    $lItem.automationId = [string](Get-CachedValue $aElement ([System.Windows.Automation.AutomationElement]::AutomationIdProperty))
    $lItem.className = [string](Get-CachedValue $aElement ([System.Windows.Automation.AutomationElement]::ClassNameProperty))
    $lItem.controlType = Convert-ControlType (Get-CachedValue $aElement ([System.Windows.Automation.AutomationElement]::ControlTypeProperty))
    $lItem.focused = [bool](Get-CachedBool $aElement ([System.Windows.Automation.AutomationElement]::HasKeyboardFocusProperty))
    $lItem.enabled = [bool](Get-CachedBool $aElement ([System.Windows.Automation.AutomationElement]::IsEnabledProperty))
"""

    focused_literal = "$true" if focused else "$false"
    return f"""
$ErrorActionPreference = 'Stop'
{POWERSHELL_DPI_AWARENESS_PREAMBLE}
Add-Type -AssemblyName UIAutomationClient
$lHwnd = [Int64]{int(hwnd)}
$lFocused = {focused_literal}
$lMaxDepth = [Math]::Max(0, [Int32]{int(max_depth)})
$lMaxChildren = [Math]::Max(1, [Int32]{int(max_children)})
$lDetail = {ps_literal(detail)}

$lRequest = [System.Windows.Automation.CacheRequest]::new()
$lRequest.TreeScope = [System.Windows.Automation.TreeScope]::Element
$lRequest.TreeFilter = [System.Windows.Automation.Automation]::ControlViewCondition
$lRequest.AutomationElementMode = [System.Windows.Automation.AutomationElementMode]::Full
{chr(10).join(property_adds)}

function Get-CachedValue($aElement, $aProperty) {{
    try {{
        $lValue = $aElement.GetCachedPropertyValue($aProperty, $true)
        if ([Object]::ReferenceEquals($lValue, [System.Windows.Automation.AutomationElement]::NotSupported)) {{
            return $null
        }}
        return $lValue
    }} catch {{
        return $null
    }}
}}

function Get-CachedBool($aElement, $aProperty) {{
    $lValue = Get-CachedValue $aElement $aProperty
    if ($null -eq $lValue) {{
        return $false
    }}
    return [bool]$lValue
}}

function Convert-Rect($aValue) {{
    if ($null -eq $aValue) {{
        return [ordered]@{{ left = 0; top = 0; right = 0; bottom = 0; width = 0; height = 0 }}
    }}
    $lLeft = [int][Math]::Round([double]$aValue.X)
    $lTop = [int][Math]::Round([double]$aValue.Y)
    $lWidth = [int][Math]::Round([double]$aValue.Width)
    $lHeight = [int][Math]::Round([double]$aValue.Height)
    return [ordered]@{{
        left = $lLeft
        top = $lTop
        right = $lLeft + $lWidth
        bottom = $lTop + $lHeight
        width = $lWidth
        height = $lHeight
    }}
}}

function Convert-ControlType($aValue) {{
    if ($aValue -is [System.Windows.Automation.ControlType]) {{
        return $aValue.ProgrammaticName
    }}
    return ''
}}

function Convert-Element($aElement, [int]$aDepth) {{
    $script:lNodeCount++
    $lItem = [ordered]@{{
        rect = Convert-Rect (Get-CachedValue $aElement ([System.Windows.Automation.AutomationElement]::BoundingRectangleProperty))
        children = @()
    }}
{semantic_fields}
    if ($aDepth -ge $lMaxDepth) {{
        return $lItem
    }}

    $lChildren = [System.Collections.Generic.List[object]]::new()
    $lSeen = 0
    $lChild = $script:lWalker.GetFirstChild($aElement, $script:lRequest)
    while ($null -ne $lChild) {{
        $lSeen++
        if ($lSeen -le $lMaxChildren) {{
            [void]$lChildren.Add((Convert-Element $lChild ($aDepth + 1)))
        }}
        if ($lSeen -gt $lMaxChildren) {{
            break
        }}
        $lChild = $script:lWalker.GetNextSibling($lChild, $script:lRequest)
    }}
    $lItem.childCount = $lSeen
    $lItem.childrenTruncated = $lSeen -gt $lMaxChildren
    $lItem.children = @($lChildren)
    return $lItem
}}

$script:lWalker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
$script:lRequest = $lRequest
$lToken = $lRequest.Activate()
try {{
    if ($lFocused) {{
        $lRoot = [System.Windows.Automation.AutomationElement]::FocusedElement
    }} elseif ($lHwnd -ne 0) {{
        $lRoot = [System.Windows.Automation.AutomationElement]::FromHandle([IntPtr]$lHwnd)
    }} else {{
        $lRoot = [System.Windows.Automation.AutomationElement]::RootElement
    }}

    $lRoot = $lRoot.GetUpdatedCache($lRequest)
    $script:lNodeCount = 0
    $lRootNode = Convert-Element $lRoot 0
}} finally {{
    if ($null -ne $lToken) {{
        $lToken.Dispose()
    }}
}}

[pscustomobject]@{{
    root = $lRootNode
    nodeCount = $script:lNodeCount
}} | ConvertTo-Json -Depth 64 -Compress
"""


def run_powershell_json(script: str, timeout_ms: int) -> dict[str, object]:
    timeout_seconds = max(1, timeout_ms) / 1000.0
    completed = subprocess.run(
        ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", script],
        check=False,
        capture_output=True,
        text=True,
        timeout=timeout_seconds,
    )
    if completed.returncode != 0:
        message = completed.stderr.strip() or completed.stdout.strip() or f"PowerShell exited with {completed.returncode}."
        raise RuntimeError(message)

    output = completed.stdout.strip()
    if not output:
        raise RuntimeError("PowerShell UIA cache probe returned no JSON.")
    try:
        value = json.loads(output)
    except json.JSONDecodeError as exc:
        raise RuntimeError(f"PowerShell UIA cache probe returned invalid JSON: {exc}") from exc
    if not isinstance(value, dict):
        raise RuntimeError("PowerShell UIA cache probe did not return a JSON object.")
    return value


def command_uia_cache_map(args: argparse.Namespace) -> int:
    started = time.perf_counter()
    try:
        target = None
        matches: list[dict[str, object]] = []
        hwnd = 0
        if (
            not getattr(args, "focused", False)
            and (
                getattr(args, "hwnd", None) is not None
                or getattr(args, "pid", None) is not None
                or getattr(args, "title_contains", None)
            )
        ):
            target, matches = resolve_target_window(args)
            hwnd = int(target["hwnd"])

        detail = getattr(args, "detail", "full")
        timeout_ms = int(getattr(args, "timeout_ms", 10000))
        script = build_uia_cache_map_script(
            hwnd,
            bool(getattr(args, "focused", False)),
            int(getattr(args, "max_depth", 3)),
            int(getattr(args, "max_children", 200)),
            detail,
        )
        payload = run_powershell_json(script, timeout_ms)
        result: dict[str, object] = {
            "ok": True,
            "source": "uia-dotnet-cache",
            "cache": True,
            "detail": detail,
            "slowSemanticPath": True,
            "recommendedFor": "semanticVerification",
            "notRecommendedFor": ["coordinateDiscovery", "broadTargetDiscovery"],
            "fasterAlternatives": FASTER_SEMANTIC_ALTERNATIVES,
            "root": payload.get("root", {}),
            "nodeCount": payload.get("nodeCount", 0),
        }
        result["elapsedMs"] = elapsed_ms_since(started)
        if target is not None:
            result["target"] = target
            result["matches"] = matches[:5]
        fallback_attempts = getattr(args, "fallback_attempts", [])
        if fallback_attempts:
            result["fallbackAttempts"] = fallback_attempts
        print_json(result)
        return 0
    except LookupError as exc:
        return fail(str(exc), pid=getattr(args, "pid", None), titleContains=getattr(args, "title_contains", None))
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def uia_root_control(auto: object, args: argparse.Namespace) -> tuple[object, dict[str, object] | None, list[dict[str, object]]]:
    if getattr(args, "focused", False):
        return auto.GetFocusedControl(), None, []

    if (
        getattr(args, "hwnd", None) is not None
        or getattr(args, "pid", None) is not None
        or getattr(args, "title_contains", None)
    ):
        target, matches = resolve_target_window(args)
        if not hasattr(auto, "ControlFromHandle"):
            raise RuntimeError("uiautomation.ControlFromHandle is not available in this installation.")
        return auto.ControlFromHandle(int(target["hwnd"])), target, matches

    return auto.GetRootControl(), None, []


def command_uia_map(args: argparse.Namespace) -> int:
    if getattr(args, "cache", False) or not getattr(args, "plain", False):
        return command_uia_cache_map(args)

    started = time.perf_counter()
    try:
        import uiautomation as auto  # type: ignore
    except ImportError:
        return fail(
            "Python package 'uiautomation' is not installed.",
            install="python -m pip install uiautomation",
        )

    try:
        control, target, matches = uia_root_control(auto, args)
        max_children = max(0, int(getattr(args, "max_children", 200)))
        detail = getattr(args, "detail", "full")
        root = control_to_dict(control, 0, args.max_depth, max_children, detail)
        result: dict[str, object] = {
            "ok": True,
            "source": "uiautomation",
            "detail": detail,
            "slowSemanticPath": True,
            "recommendedFor": "semanticVerification",
            "notRecommendedFor": ["coordinateDiscovery", "broadTargetDiscovery"],
            "fasterAlternatives": FASTER_SEMANTIC_ALTERNATIVES,
            "root": root,
        }
        result["elapsedMs"] = elapsed_ms_since(started)
        if target is not None:
            result["target"] = target
            result["matches"] = matches[:5]
        print_json(result)
        return 0
    except LookupError as exc:
        return fail(str(exc), pid=getattr(args, "pid", None), titleContains=getattr(args, "title_contains", None))
    except Exception as exc:  # noqa: BLE001 - CLI boundary
        return fail(str(exc))


def add_typed_bridge_arguments(parser: argparse.ArgumentParser, targeted: bool = True) -> None:
    parser.add_argument("--pipe-name", required=True)
    parser.add_argument("--timeout-ms", type=int, default=5000)
    if targeted:
        target = parser.add_mutually_exclusive_group(required=True)
        target.add_argument("--ref")
        target.add_argument("--form-name")
        target.add_argument("--form-hwnd", type=int)
        parser.add_argument("--control-name")


def add_discovery_filter_arguments(parser: argparse.ArgumentParser) -> None:
    parser.add_argument("--name")
    parser.add_argument("--caption-contains")
    parser.add_argument("--class-name")
    parser.add_argument("--visible", choices=["true", "false"])
    parser.add_argument("--value")
    parser.add_argument("--fields")


def add_wait_arguments(parser: argparse.ArgumentParser) -> None:
    parser.add_argument("--timeout-ms", type=int, default=5000)
    parser.add_argument("--poll-ms", type=int, default=100)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="MaxLogic Delphi agent bridge client with native-dialog and read-only Win32/UIA helpers.")
    sub = parser.add_subparsers(dest="command", required=True)

    p = sub.add_parser("bridge-request")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--request", default="")
    p.add_argument("--request-file")
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_bridge_request)

    p = sub.add_parser("bridge-batch")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--request", action="append", default=[])
    p.add_argument("--request-file", action="append", default=[])
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_bridge_batch)

    p = sub.add_parser("probe-bridge")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_probe_bridge)

    p = sub.add_parser("bridge-window-info")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--target", choices=["focused", "handle", "name"], default="focused")
    p.add_argument("--handle", type=int)
    p.add_argument("--name")
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_bridge_window_info)

    p = sub.add_parser("bridge-form-map")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--target", choices=["focused", "handle", "name"], default="focused")
    p.add_argument("--handle", type=int)
    p.add_argument("--name")
    p.add_argument("--detail", choices=["full", "geometry"], default="geometry")
    p.add_argument("--include-accessibility", action="store_true")
    p.add_argument("--all-controls", action="store_true")
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_bridge_form_map)

    p = sub.add_parser("bridge-provider-map")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--target", choices=["focused", "handle", "name"], default="focused")
    p.add_argument("--handle", type=int)
    p.add_argument("--name")
    p.add_argument("--detail", choices=["full", "geometry"], default="full")
    p.add_argument("--max-depth", type=int, default=3)
    p.add_argument("--max-children", type=int, default=200)
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_bridge_provider_map)

    p = sub.add_parser("bridge-control-info")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--ref", required=True)
    p.add_argument("--detail", choices=["full", "geometry"], default="full")
    p.add_argument("--include-accessibility", action="store_true")
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_bridge_control_info)

    p = sub.add_parser("bridge-controls-info")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--ref", action="append", required=True)
    p.add_argument("--detail", choices=["full", "geometry"], default="full")
    p.add_argument("--include-accessibility", action="store_true")
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_bridge_controls_info)

    p = sub.add_parser("bridge-forms")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--timeout-ms", type=int, default=5000)
    add_discovery_filter_arguments(p)
    p.set_defaults(ref=None, pid=None, func=command_bridge_forms)

    p = sub.add_parser("bridge-find")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--form-name")
    p.add_argument("--control-name")
    p.add_argument("--ref")
    p.add_argument("--timeout-ms", type=int, default=5000)
    add_discovery_filter_arguments(p)
    p.set_defaults(pid=None, func=command_bridge_find)

    p = sub.add_parser("bridge-invoke")
    add_typed_bridge_arguments(p)
    p.add_argument("--async", dest="async_mode", action="store_true")
    p.set_defaults(func=command_bridge_invoke)

    p = sub.add_parser("bridge-action-invoke")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--timeout-ms", type=int, default=5000)
    action_owner = p.add_mutually_exclusive_group(required=True)
    action_owner.add_argument("--form-name")
    action_owner.add_argument("--form-hwnd", type=int)
    action_owner.add_argument("--data-module-name")
    p.add_argument("--component-name", required=True)
    p.add_argument("--async", dest="async_mode", action="store_true")
    p.set_defaults(
        func=command_bridge_invoke,
        bridge_command="action.invoke",
        target_builder=build_bridge_action_target,
        required_capability="action-invoke",
    )

    p = sub.add_parser("bridge-operation-status")
    add_typed_bridge_arguments(p, False)
    p.add_argument("--operation-id", required=True)
    p.add_argument("--no-consume", action="store_true")
    p.set_defaults(func=command_bridge_operation_status)

    p = sub.add_parser("bridge-set-text")
    add_typed_bridge_arguments(p)
    p.add_argument("--text", required=True)
    p.set_defaults(func=command_bridge_set_text)

    p = sub.add_parser("bridge-set-checked")
    add_typed_bridge_arguments(p)
    p.add_argument("--index", type=int)
    checked = p.add_mutually_exclusive_group(required=True)
    checked.add_argument("--checked", dest="checked", action="store_true")
    checked.add_argument("--unchecked", dest="checked", action="store_false")
    checked.add_argument("--state", choices=["checked", "unchecked", "grayed"])
    p.set_defaults(func=command_bridge_set_checked)

    p = sub.add_parser("bridge-get-property")
    add_typed_bridge_arguments(p)
    p.add_argument("--name", required=True)
    p.add_argument("--include-masked-text", action="store_true")
    p.set_defaults(func=command_bridge_get_property)

    p = sub.add_parser("bridge-set-property")
    add_typed_bridge_arguments(p)
    p.add_argument("--name", required=True)
    prop_val = p.add_mutually_exclusive_group(required=True)
    prop_val.add_argument("--value")
    prop_val.add_argument("--value-json")
    p.set_defaults(func=command_bridge_set_property)

    p = sub.add_parser("bridge-commands")
    add_typed_bridge_arguments(p, False)
    p.set_defaults(func=command_bridge_commands)

    p = sub.add_parser("bridge-call")
    add_typed_bridge_arguments(p, False)
    p.add_argument("--name", required=True)
    p.add_argument("--args-json")
    p.set_defaults(func=command_bridge_call)

    p = sub.add_parser("bridge-layout-check")
    add_typed_bridge_arguments(p, False)
    layout_target = p.add_mutually_exclusive_group()
    layout_target.add_argument("--form", help="Form name or '*' for all visible named forms")
    layout_target.add_argument("--form-hwnd", type=int)
    layout_ppis = p.add_mutually_exclusive_group()
    layout_ppis.add_argument("--ppis", nargs="*", type=int, help="Target PPIs in 96..480 (default 144 192)")
    layout_ppis.add_argument("--current-only", action="store_true", help="Check current layout only without scaling")
    p.set_defaults(func=command_bridge_layout_check)

    p = sub.add_parser("bridge-targets")
    p.add_argument("--probe", action="store_true")
    p.add_argument("--timeout-ms", type=int, default=1000)
    p.set_defaults(func=command_bridge_targets)

    p = sub.add_parser("dialog-list")
    p.add_argument("--pid", type=int, required=True)
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_dialog_list)

    p = sub.add_parser("dialog-dismiss")
    p.add_argument("--pid", type=int, required=True)
    p.add_argument("--hwnd", type=int)
    p.add_argument("--button", required=True)
    p.add_argument("--file-name")
    p.add_argument("--wait-ms", type=int, default=0)
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.set_defaults(func=command_dialog_dismiss)

    p = sub.add_parser("bridge-select")
    add_typed_bridge_arguments(p)
    selection = p.add_mutually_exclusive_group(required=True)
    selection.add_argument("--index", type=int)
    selection.add_argument("--text")
    selection.add_argument("--indices", nargs="+", type=int)
    selection.add_argument("--texts", nargs="+")
    selection.add_argument("--clear-selection", action="store_true")
    p.set_defaults(func=command_bridge_select)

    p = sub.add_parser("bridge-focus")
    add_typed_bridge_arguments(p)
    p.set_defaults(func=command_bridge_focus)

    p = sub.add_parser("bridge-tab")
    add_typed_bridge_arguments(p, False)
    p.add_argument("--shift", action="store_true")
    p.set_defaults(func=command_bridge_tab)

    p = sub.add_parser("foreground-window")
    p.set_defaults(func=command_foreground_window)

    p = sub.add_parser("windows-list")
    p.add_argument("--pid", type=int)
    add_discovery_filter_arguments(p)
    p.set_defaults(ref=None, func=command_windows_list)

    p = sub.add_parser("wait-window")
    p.add_argument("--pid", type=int)
    add_discovery_filter_arguments(p)
    add_wait_arguments(p)
    p.set_defaults(ref=None, func=command_wait_window)

    p = sub.add_parser("wait-form")
    p.add_argument("--pipe-name", required=True)
    add_discovery_filter_arguments(p)
    add_wait_arguments(p)
    p.set_defaults(ref=None, pid=None, func=command_wait_form)

    p = sub.add_parser("wait-control")
    p.add_argument("--pipe-name", required=True)
    p.add_argument("--form-name")
    p.add_argument("--control-name")
    p.add_argument("--ref")
    add_discovery_filter_arguments(p)
    add_wait_arguments(p)
    p.set_defaults(pid=None, func=command_wait_control)

    p = sub.add_parser("win32-map")
    p.add_argument("--focused", action="store_true")
    p.add_argument("--hwnd", type=int)
    p.add_argument("--pid", type=int)
    p.add_argument("--title-contains")
    p.add_argument("--max-depth", type=int, default=4)
    p.add_argument("--max-children", type=int, default=200)
    p.add_argument("--detail", choices=["full", "geometry"], default="full")
    p.set_defaults(func=command_win32_map)

    p = sub.add_parser("fast-map")
    p.add_argument("--pipe-name")
    p.add_argument("--target", choices=["focused", "handle", "name"], default="focused")
    p.add_argument("--handle", type=int)
    p.add_argument("--name")
    p.add_argument("--pid", type=int)
    p.add_argument("--title-contains")
    p.add_argument("--max-depth", type=int, default=4)
    p.add_argument("--max-children", type=int, default=200)
    p.add_argument("--detail", choices=["geometry", "full"], default="geometry")
    p.add_argument("--timeout-ms", type=int, default=5000)
    p.add_argument(
        "--bridge-response-timeout-ms",
        type=int,
        default=AUTO_BRIDGE_RESPONSE_TIMEOUT_MS,
        help="Automatic bridge request and reply budget after connecting (default: %(default)s ms)",
    )
    p.set_defaults(func=command_fast_map)

    p = sub.add_parser("fast-semantic-map")
    p.add_argument("--pipe-name")
    p.add_argument("--target", choices=["focused", "handle", "name"], default="focused")
    p.add_argument("--handle", type=int)
    p.add_argument("--name")
    p.add_argument("--pid", type=int)
    p.add_argument("--title-contains")
    p.add_argument("--max-depth", type=int, default=3)
    p.add_argument("--max-children", type=int, default=200)
    p.add_argument("--detail", choices=["geometry", "full"], default="full")
    p.add_argument("--timeout-ms", type=int, default=10000)
    p.set_defaults(func=command_fast_semantic_map)

    p = sub.add_parser("screenshot-window")
    p.add_argument("--hwnd", type=int)
    p.add_argument("--pid", type=int)
    p.add_argument("--title-contains")
    p.add_argument("--output", required=True)
    p.set_defaults(func=command_screenshot_window)

    p = sub.add_parser("screenshot-control")
    add_typed_bridge_arguments(p)
    p.add_argument("--output", required=True)
    p.set_defaults(func=command_screenshot_control)

    p = sub.add_parser("uia-map")
    p.add_argument("--focused", action="store_true")
    p.add_argument("--hwnd", type=int)
    p.add_argument("--pid", type=int)
    p.add_argument("--title-contains")
    p.add_argument("--max-depth", type=int, default=3)
    p.add_argument("--max-children", type=int, default=200)
    p.add_argument("--detail", choices=["full", "geometry"], default="full")
    p.add_argument("--cache", action="store_true")
    p.add_argument("--plain", action="store_true")
    p.add_argument("--timeout-ms", type=int, default=10000)
    p.set_defaults(func=command_uia_map)

    return parser


def main(argv: list[str] | None = None) -> int:
    configure_dpi_awareness()
    parser = build_parser()
    args = parser.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
