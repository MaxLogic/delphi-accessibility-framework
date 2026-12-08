import json
import ctypes
from contextlib import redirect_stdout
import importlib.util
from io import StringIO
import os
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from pathlib import Path
from unittest import mock
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "windows_desktop_control.py"


def load_helper_module():
    spec = importlib.util.spec_from_file_location("windows_desktop_control", SCRIPT)
    if spec is None or spec.loader is None:
        raise RuntimeError("Could not load helper module.")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class WindowsDesktopControlTests(unittest.TestCase):
    def setUp(self) -> None:
        super().setUp()
        self._load_real_helper_module = load_helper_module

        def load_with_noop_dpi():
            module = self._load_real_helper_module()
            module.configure_dpi_awareness = lambda: "mocked"
            return module

        patcher = mock.patch.object(sys.modules[__name__], "load_helper_module", side_effect=load_with_noop_dpi)
        patcher.start()
        self.addCleanup(patcher.stop)

    def run_helper(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(SCRIPT), *args],
            check=False,
            capture_output=True,
            encoding="utf-8",
        )

    def test_foreground_window_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("foreground-window", result.stdout)

    def test_foreground_window_returns_json_payload(self) -> None:
        result = self.run_helper("foreground-window")

        self.assertEqual(0, result.returncode, result.stderr)
        payload = json.loads(result.stdout)
        self.assertTrue(payload["ok"])
        self.assertIn("pid", payload["window"])
        self.assertIn("title", payload["window"])

    def test_foreground_session_is_required_before_every_real_input_command(self) -> None:
        helper = load_helper_module()
        calls = []
        target = {"hwnd": 500, "pid": 42, "title": "Target", "className": "TForm"}
        control_response = {
            "ok": True,
            "snapshotId": 1,
            "control": {
                "ref": "@a0",
                "name": "ApplyButton",
                "className": "TButton",
                "formName": "MainForm",
                "formHandle": 500,
                "rootHandle": 500,
                "visible": True,
                "enabled": True,
                "formVisible": True,
                "formEnabled": True,
                "valid": True,
                "targetPoints": {"center": {"x": 10, "y": 20}},
            },
        }

        class FakeUser32:
            # Real foreground ownership and input are unsafe and nondeterministic in this unit test.
            @staticmethod
            def GetAncestor(hwnd, _flag):
                return hwnd

            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(500)

            @staticmethod
            def SetCursorPos(x, y):
                calls.append(("cursor", x, y))
                return True

            @staticmethod
            def mouse_event(*items):
                calls.append(("mouse", *items))

        commands = [
            ("activate-window", helper.command_activate_window, {"hwnd": 500, "pid": None, "title_contains": None, "timeout_ms": 100}),
            ("move-to-control", helper.command_move_to_control, {"pipe_name": "Bridge.42", "form_name": "MainForm", "control_name": "ApplyButton", "ref": None, "timeout_ms": 100}),
            ("click-control", helper.command_click_control, {"pipe_name": "Bridge.42", "form_name": "MainForm", "control_name": "ApplyButton", "ref": None, "timeout_ms": 100, "down_ms": 0}),
            ("double-click-control", helper.command_double_click_control, {"pipe_name": "Bridge.42", "form_name": "MainForm", "control_name": "ApplyButton", "ref": None, "timeout_ms": 100, "down_ms": 0}),
            ("right-click-control", helper.command_right_click_control, {"pipe_name": "Bridge.42", "form_name": "MainForm", "control_name": "ApplyButton", "ref": None, "timeout_ms": 100, "down_ms": 0}),
            ("move", helper.command_move, {"x": 10, "y": 20, "duration_ms": 0}),
            ("click", helper.command_click, {"x": None, "y": None, "button": "left", "count": 1, "down_ms": 0, "duration_ms": 0}),
            ("double-click", helper.command_double_click, {"x": None, "y": None, "button": "left", "count": 2, "down_ms": 0, "duration_ms": 0}),
            ("press", helper.command_press, {"key": "enter", "down_ms": 0}),
            ("tab", helper.command_tab, {"shift": False}),
            ("type-text", helper.command_type_text, {"text": "x", "delay_ms": 0}),
            ("key-chord", helper.command_key_chord, {"keys": "Ctrl+A", "down_ms": 0}),
            ("clear-and-type", helper.command_clear_and_type, {"text": "x", "delay_ms": 0, "down_ms": 0}),
        ]
        originals = {
            "user32": helper.user32,
            "resolve_target_window": helper.resolve_target_window,
            "bridge_request": helper.bridge_request,
            "activate_hwnd": helper.activate_hwnd,
            "window_info": helper.window_info,
            "dispatch_pointer_action": helper.dispatch_pointer_action,
            "send_key_input": helper.send_key_input,
            "send_unicode_unit": helper.send_unicode_unit,
        }
        try:
            helper.user32 = FakeUser32()
            helper.resolve_target_window = lambda _args: (target, [target])
            helper.bridge_request = lambda _pipe, _request, _timeout: control_response
            helper.activate_hwnd = (
                lambda hwnd, _timeout, _guard=None: (calls.append(("activate", helper.hwnd_to_int(hwnd))) or True, None)
            )
            helper.window_info = lambda hwnd: {**target, "hwnd": helper.hwnd_to_int(hwnd)}
            helper.dispatch_pointer_action = lambda *items: calls.append(("semantic", *items))
            helper.send_key_input = lambda *items: calls.append(("key", *items))
            helper.send_unicode_unit = lambda *items: calls.append(("unicode", *items))

            with tempfile.TemporaryDirectory() as directory:
                state_path = Path(directory) / "lease.json"
                valid_state = {
                    "sessionId": "guard-session",
                    "targetPid": 42,
                    "targetHwnd": 500,
                    "controllerPid": os.getpid(),
                    "expiresAtMs": helper.epoch_ms() + 5000,
                }
                cases = [
                    ("missing", None, None, None, "session-required"),
                    ("absent", "guard-session", None, None, "session-absent"),
                    (
                        "expired",
                        "guard-session",
                        {**valid_state, "expiresAtMs": helper.epoch_ms() - 1},
                        None,
                        "session-expired",
                    ),
                    (
                        "mismatched-target",
                        "guard-session",
                        {**valid_state, "targetPid": 99, "targetHwnd": 0},
                        42,
                        "session-pid-mismatch",
                    ),
                ]
                for case, session_id, state, required_pid, reason in cases:
                    if state is None:
                        state_path.unlink(missing_ok=True)
                    else:
                        helper.write_session(state_path, state)
                    common = {
                        "session_id": session_id,
                        "state_path": str(state_path),
                        "require_foreground_pid": required_pid,
                        "require_foreground_hwnd": None,
                    }
                    for name, command, values in commands:
                        with self.subTest(case=case, command=name):
                            calls.clear()
                            output = StringIO()
                            with redirect_stdout(output):
                                result = command(SimpleNamespace(**common, **values))
                            self.assertEqual(2, result)
                            self.assertEqual(reason, json.loads(output.getvalue())["reason"])
                            self.assertEqual([], calls)
        finally:
            for name, value in originals.items():
                setattr(helper, name, value)

    def test_foreground_session_commands_refuse_mismatched_foreground_before_dispatch(self) -> None:
        helper = load_helper_module()
        calls = []

        class FakeUser32:
            # Real foreground ownership and SendInput are nondeterministic and unsafe in this unit test.
            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(101)

            @staticmethod
            def SetCursorPos(x, y):
                calls.append(("move", x, y))
                return True

            @staticmethod
            def mouse_event(*args):
                calls.append(("mouse", *args))

        commands = [
            (helper.command_move, SimpleNamespace(x=10, y=20)),
            (helper.command_click, SimpleNamespace(x=10, y=20, down_ms=0)),
            (helper.command_double_click, SimpleNamespace(x=10, y=20, down_ms=0)),
            (helper.command_press, SimpleNamespace(key="enter", down_ms=0)),
            (helper.command_tab, SimpleNamespace(shift=False)),
            (helper.command_type_text, SimpleNamespace(text="x", delay_ms=0)),
            (helper.command_key_chord, SimpleNamespace(keys="Ctrl+A", down_ms=0)),
            (helper.command_clear_and_type, SimpleNamespace(text="x", delay_ms=0, down_ms=0)),
        ]
        original_user32 = helper.user32
        original_window_info = helper.window_info
        original_send_key_input = helper.send_key_input
        original_send_unicode_unit = helper.send_unicode_unit
        try:
            helper.user32 = FakeUser32()
            helper.window_info = lambda _hwnd: {"hwnd": 101, "pid": 202, "title": "Other application"}
            helper.send_key_input = lambda *args: calls.append(("key", *args))
            helper.send_unicode_unit = lambda *args: calls.append(("unicode", *args))

            with tempfile.TemporaryDirectory() as directory:
                state_path = Path(directory) / "lease.json"
                guards = [(303, None, "requiredForegroundPid", 303), (None, 404, "requiredForegroundHwnd", 404)]
                for required_pid, required_hwnd, field, expected in guards:
                    helper.write_session(
                        state_path,
                        {
                            "sessionId": "guard-session",
                            "targetPid": required_pid if required_pid is not None else 202,
                            "targetHwnd": required_hwnd or 0,
                            "controllerPid": os.getpid(),
                            "expiresAtMs": helper.epoch_ms() + 5000,
                        },
                    )
                    for command, args in commands:
                        with self.subTest(command=command.__name__, guard=field):
                            calls.clear()
                            args.require_foreground_pid = required_pid
                            args.require_foreground_hwnd = required_hwnd
                            args.session_id = "guard-session"
                            args.state_path = str(state_path)
                            output = StringIO()
                            with redirect_stdout(output):
                                result = command(args)

                            self.assertEqual(2, result)
                            payload = json.loads(output.getvalue())
                            self.assertFalse(payload["ok"])
                            self.assertEqual(expected, payload[field])
                            self.assertEqual(202, payload["actualForeground"]["pid"])
                            self.assertEqual([], calls)
        finally:
            helper.user32 = original_user32
            helper.window_info = original_window_info
            helper.send_key_input = original_send_key_input
            helper.send_unicode_unit = original_send_unicode_unit

    def test_foreground_session_guard_allows_matching_pid_and_hwnd(self) -> None:
        helper = load_helper_module()
        calls = []

        class FakeUser32:
            # Real cursor movement is unsafe in this unit test; the guard itself uses real Win32-shaped values.
            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(101)

            @staticmethod
            def SetCursorPos(x, y):
                calls.append((x, y))
                return True

        original_user32 = helper.user32
        original_window_info = helper.window_info
        try:
            helper.user32 = FakeUser32()
            helper.window_info = lambda _hwnd: {"hwnd": 101, "pid": 202, "title": "Expected application"}
            with tempfile.TemporaryDirectory() as directory:
                state_path = Path(directory) / "lease.json"
                helper.write_session(
                    state_path,
                    {
                        "sessionId": "matching-session",
                        "targetPid": 202,
                        "targetHwnd": 101,
                        "controllerPid": os.getpid(),
                        "expiresAtMs": helper.epoch_ms() + 5000,
                    },
                )
                args = SimpleNamespace(
                    x=10,
                    y=20,
                    duration_ms=0,
                    require_foreground_pid=202,
                    require_foreground_hwnd=101,
                    session_id="matching-session",
                    state_path=str(state_path),
                )
                output = StringIO()
                with redirect_stdout(output):
                    result = helper.command_move(args)

                self.assertEqual(0, result)
                self.assertEqual("foreground-input", json.loads(output.getvalue())["driveMode"])
                self.assertEqual([(10, 20)], calls)
        finally:
            helper.user32 = original_user32
            helper.window_info = original_window_info

    def test_foreground_session_command_help_documents_mandatory_lease(self) -> None:
        commands = [
            "activate-window",
            "move-to-control",
            "click-control",
            "double-click-control",
            "right-click-control",
            "move",
            "click",
            "double-click",
            "press",
            "tab",
            "type-text",
            "key-chord",
            "clear-and-type",
        ]
        for command in commands:
            with self.subTest(command=command):
                result = self.run_helper(command, "--help")

                self.assertEqual(0, result.returncode, result.stderr)
                self.assertIn("--require-foreground-pid", result.stdout)
                self.assertIn("--require-foreground-hwnd", result.stdout)
                self.assertIn("--session-id", result.stdout)

    def test_foreground_session_allows_activate_window_to_bring_target_root_forward(self) -> None:
        helper = load_helper_module()
        activated = []
        foreground = [900]
        expire_after_activation = [False]
        requested = {"hwnd": 501, "pid": 42, "title": "MDI child", "className": "TEditorForm"}
        root = {"hwnd": 500, "pid": 42, "title": "KFZMeister", "className": "TApplication"}

        class FakeUser32:
            # Real MDI activation is session-dependent, so this test fixes only the Win32 identity boundary.
            @staticmethod
            def GetAncestor(hwnd, flag):
                self.assertEqual(2, flag)
                return helper.int_to_hwnd(500 if helper.hwnd_to_int(hwnd) == 501 else 0)

            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(foreground[0])

        original_user32 = helper.user32
        original_resolve_target_window = helper.resolve_target_window
        original_activate_hwnd = helper.activate_hwnd
        original_window_info = helper.window_info
        with tempfile.TemporaryDirectory() as directory:
            state_path = Path(directory) / "lease.json"
            session = {
                "sessionId": "activation-session",
                "targetPid": 42,
                "targetHwnd": 500,
                "controllerPid": os.getpid(),
                "expiresAtMs": helper.epoch_ms() + 5000,
            }
            helper.write_session(state_path, session)
            try:
                helper.user32 = FakeUser32()
                helper.resolve_target_window = lambda _args: (requested, [requested])

                def activate(hwnd, _timeout, _guard=None):
                    activated.append(helper.hwnd_to_int(hwnd))
                    foreground[0] = helper.hwnd_to_int(hwnd)
                    if expire_after_activation[0]:
                        helper.write_session(state_path, {**session, "expiresAtMs": helper.epoch_ms() - 1})
                    return True, None

                helper.activate_hwnd = activate
                helper.window_info = lambda hwnd: root if helper.hwnd_to_int(hwnd) == 500 else requested
                args = SimpleNamespace(
                    hwnd=501,
                    pid=None,
                    title_contains=None,
                    timeout_ms=100,
                    require_foreground_pid=None,
                    require_foreground_hwnd=None,
                    session_id="activation-session",
                    state_path=str(state_path),
                )
                output = StringIO()
                with redirect_stdout(output):
                    result = helper.command_activate_window(args)

                self.assertEqual(0, result)
                self.assertEqual([500], activated)
                payload = json.loads(output.getvalue())
                self.assertEqual(501, payload["requested"]["hwnd"])
                self.assertEqual(500, payload["activated"]["hwnd"])
                self.assertTrue(payload["resolvedToRoot"])
                self.assertEqual("foreground-input", payload["driveMode"])

                activated.clear()
                foreground[0] = 900
                expire_after_activation[0] = True
                helper.write_session(state_path, {**session, "expiresAtMs": helper.epoch_ms() + 5000})
                output = StringIO()
                with redirect_stdout(output):
                    result = helper.command_activate_window(args)
                self.assertEqual(2, result)
                self.assertEqual("session-expired", json.loads(output.getvalue())["reason"])
                self.assertEqual([500], activated)
            finally:
                helper.user32 = original_user32
                helper.resolve_target_window = original_resolve_target_window
                helper.activate_hwnd = original_activate_hwnd
                helper.window_info = original_window_info

    def test_foreground_session_activation_retry_rechecks_lease_before_each_attempt(self) -> None:
        helper = load_helper_module()
        guard_results = [None, 2]
        activation_calls = []

        class FakeKernel32:
            @staticmethod
            def GetCurrentThreadId():
                return 1

        class FakeUser32:
            # Real foreground activation is unsafe; this fixes the retry and guard boundaries.
            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(900)

            @staticmethod
            def AttachThreadInput(*_items):
                return False

            @staticmethod
            def ShowWindow(hwnd, _command):
                activation_calls.append(("show", helper.hwnd_to_int(hwnd)))

            @staticmethod
            def BringWindowToTop(hwnd):
                activation_calls.append(("top", helper.hwnd_to_int(hwnd)))

            @staticmethod
            def SetForegroundWindow(hwnd):
                activation_calls.append(("foreground", helper.hwnd_to_int(hwnd)))

        originals = {
            "kernel32": helper.kernel32,
            "user32": helper.user32,
            "get_window_pid_and_thread": helper.get_window_pid_and_thread,
            "monotonic": helper.time.monotonic,
            "sleep": helper.time.sleep,
        }
        try:
            helper.kernel32 = FakeKernel32()
            helper.user32 = FakeUser32()
            helper.get_window_pid_and_thread = lambda _hwnd: (42, 2)
            helper.time.monotonic = lambda: 0.0
            helper.time.sleep = lambda _seconds: None

            result = helper.activate_hwnd(helper.int_to_hwnd(500), 100, lambda: guard_results.pop(0))
        finally:
            helper.kernel32 = originals["kernel32"]
            helper.user32 = originals["user32"]
            helper.get_window_pid_and_thread = originals["get_window_pid_and_thread"]
            helper.time.monotonic = originals["monotonic"]
            helper.time.sleep = originals["sleep"]

        self.assertEqual((False, 2), result)
        self.assertEqual([], guard_results)
        self.assertEqual(
            [("show", 500), ("top", 500), ("foreground", 500)],
            activation_calls,
        )

    def test_semantic_control_actions_refresh_after_activation_and_dispatch_requested_pointer_action(self) -> None:
        helper = load_helper_module()
        requests = []
        dispatched = []
        responses = [
            {
                "ok": True,
                "snapshotId": 10,
                "control": {
                    "ref": "@a0",
                    "name": "ApplyButton",
                    "className": "TButton",
                    "formName": "MdiChildForm",
                    "formHandle": 501,
                    "rootHandle": 500,
                    "visible": True,
                    "enabled": True,
                    "formVisible": True,
                    "formEnabled": True,
                    "valid": True,
                    "screenRect": {"left": 10, "top": 20, "right": 50, "bottom": 40, "width": 40, "height": 20},
                    "targetPoints": {"center": {"x": 30, "y": 30}},
                },
            },
            {
                "ok": True,
                "snapshotId": 11,
                "control": {
                    "ref": "@a0",
                    "name": "ApplyButton",
                    "className": "TButton",
                    "formName": "MdiChildForm",
                    "formHandle": 501,
                    "rootHandle": 500,
                    "visible": True,
                    "enabled": True,
                    "formVisible": True,
                    "formEnabled": True,
                    "valid": True,
                    "screenRect": {"left": 110, "top": 120, "right": 150, "bottom": 140, "width": 40, "height": 20},
                    "targetPoints": {"center": {"x": 130, "y": 130}},
                },
            },
        ]

        class FakeUser32:
            # Foreground ownership and real pointer dispatch are session-dependent and unsafe in this unit test.
            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(500)

        original_user32 = helper.user32
        original_bridge_request = helper.bridge_request
        original_activate_hwnd = helper.activate_hwnd
        original_dispatch_pointer_action = helper.dispatch_pointer_action
        original_window_info = helper.window_info
        directory = tempfile.TemporaryDirectory()
        state_path = Path(directory.name) / "lease.json"
        helper.write_session(
            state_path,
            {
                "sessionId": "semantic-session",
                "targetPid": 42,
                "targetHwnd": 500,
                "controllerPid": os.getpid(),
                "expiresAtMs": helper.epoch_ms() + 5000,
            },
        )
        try:
            helper.user32 = FakeUser32()
            helper.bridge_request = (
                lambda _pipe, request, _timeout: requests.append(json.loads(request)) or responses.pop(0)
            )
            helper.activate_hwnd = lambda hwnd, _timeout, _guard=None: (helper.hwnd_to_int(hwnd) == 500, None)
            helper.window_info = lambda hwnd: {
                "hwnd": helper.hwnd_to_int(hwnd),
                "pid": 42,
                "title": "KFZMeister",
                "foreground": helper.hwnd_to_int(hwnd) == 500,
            }
            helper.dispatch_pointer_action = (
                lambda action, point, button, count, down_ms, _guard=None: dispatched.append(
                    (action, point.copy(), button, count, down_ms)
                )
            )
            args = SimpleNamespace(
                pipe_name="Bridge.42",
                form_name="MdiChildForm",
                control_name="ApplyButton",
                ref=None,
                timeout_ms=500,
                down_ms=0,
                require_foreground_pid=None,
                require_foreground_hwnd=None,
                session_id="semantic-session",
                state_path=str(state_path),
            )
            output = StringIO()
            with redirect_stdout(output):
                result = helper.command_semantic_control_action(args, "double-click-control", "left", 2)

            self.assertEqual(0, result)
            self.assertEqual(2, len(requests))
            self.assertEqual("control.resolve", requests[0]["cmd"])
            self.assertEqual("MdiChildForm", requests[0]["target"]["formName"])
            self.assertEqual("ApplyButton", requests[1]["target"]["controlName"])
            self.assertEqual([("double-click-control", {"x": 130, "y": 130}, "left", 2, 0)], dispatched)
            payload = json.loads(output.getvalue())
            self.assertTrue(payload["ok"])
            self.assertEqual(30, payload["before"]["targetPoint"]["x"])
            self.assertEqual(130, payload["after"]["target"]["targetPoint"]["x"])
            self.assertEqual(500, payload["action"]["activatedRoot"]["hwnd"])
            self.assertTrue(payload["action"]["modalSafe"])
            self.assertNotIn("screenRect", payload["action"])
            self.assertEqual("foreground-input", payload["driveMode"])
        finally:
            helper.user32 = original_user32
            helper.bridge_request = original_bridge_request
            helper.activate_hwnd = original_activate_hwnd
            helper.dispatch_pointer_action = original_dispatch_pointer_action
            helper.window_info = original_window_info
            directory.cleanup()

    def test_semantic_control_action_refuses_activation_stale_ref_and_changed_ownership_before_input(self) -> None:
        helper = load_helper_module()
        dispatched = []

        def target_response(root_handle=500, form_name="MdiChildForm"):
            return {
                "ok": True,
                "snapshotId": 1,
                "control": {
                    "ref": "@a0",
                    "name": "ApplyButton",
                    "className": "TButton",
                    "formName": form_name,
                    "formHandle": 501,
                    "rootHandle": root_handle,
                    "visible": True,
                    "enabled": True,
                    "formVisible": True,
                    "formEnabled": True,
                    "valid": True,
                    "targetPoints": {"center": {"x": 30, "y": 30}},
                },
            }

        foreground = [500]

        class FakeUser32:
            # Foreground ownership and real pointer dispatch are session-dependent and unsafe in this unit test.
            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(foreground[0])

        original_user32 = helper.user32
        original_bridge_request = helper.bridge_request
        original_activate_hwnd = helper.activate_hwnd
        original_dispatch_pointer_action = helper.dispatch_pointer_action
        original_window_info = helper.window_info
        directory = tempfile.TemporaryDirectory()
        state_path = Path(directory.name) / "lease.json"
        helper.write_session(
            state_path,
            {
                "sessionId": "semantic-session",
                "targetPid": 42,
                "targetHwnd": 500,
                "controllerPid": os.getpid(),
                "expiresAtMs": helper.epoch_ms() + 5000,
            },
        )
        try:
            helper.user32 = FakeUser32()
            helper.window_info = lambda hwnd: {"hwnd": helper.hwnd_to_int(hwnd), "pid": 42, "title": "KFZMeister"}
            helper.dispatch_pointer_action = lambda *items: dispatched.append(items)
            args = SimpleNamespace(
                pipe_name="Bridge.42",
                form_name=None,
                control_name=None,
                ref="@a0",
                timeout_ms=500,
                down_ms=0,
                require_foreground_pid=None,
                require_foreground_hwnd=None,
                session_id="semantic-session",
                state_path=str(state_path),
            )

            cases = [
                (False, 500, [target_response()], "foreground-activation-failed"),
                (True, 500, [target_response(), {"ok": False, "errorCode": "stale_ref"}], "stale_ref"),
                (True, 500, [target_response(), target_response(root_handle=600)], "target-ownership-changed"),
                (
                    True,
                    500,
                    [
                        target_response(),
                        {
                            **target_response(),
                            "control": {**target_response()["control"], "enabled": False},
                        },
                    ],
                    "target-not-actionable",
                ),
                (True, 700, [target_response(), target_response()], "foreground-mismatch"),
            ]
            for activates, foreground_hwnd, responses, reason in cases:
                with self.subTest(reason=reason):
                    foreground[0] = foreground_hwnd
                    helper.activate_hwnd = lambda _hwnd, _timeout, _guard=None, value=activates: (value, None)
                    pending = list(responses)
                    helper.bridge_request = lambda _pipe, _request, _timeout: pending.pop(0)
                    output = StringIO()
                    with redirect_stdout(output):
                        result = helper.command_semantic_control_action(args, "click-control", "left", 1)
                    self.assertEqual(2, result)
                    self.assertEqual(reason, json.loads(output.getvalue())["reason"])
                    self.assertEqual([], dispatched)

            def expire_after_activation(_hwnd, _timeout, _guard=None):
                state = helper.read_session(state_path)
                helper.write_session(state_path, {**state, "expiresAtMs": helper.epoch_ms() - 1})
                return True, None

            foreground[0] = 500
            helper.activate_hwnd = expire_after_activation
            pending = [target_response(), target_response()]
            helper.bridge_request = lambda _pipe, _request, _timeout: pending.pop(0)
            output = StringIO()
            with redirect_stdout(output):
                result = helper.command_semantic_control_action(args, "click-control", "left", 1)
            self.assertEqual(2, result)
            self.assertEqual("session-expired", json.loads(output.getvalue())["reason"])
            self.assertEqual([], dispatched)
        finally:
            helper.user32 = original_user32
            helper.bridge_request = original_bridge_request
            helper.activate_hwnd = original_activate_hwnd
            helper.dispatch_pointer_action = original_dispatch_pointer_action
            helper.window_info = original_window_info
            directory.cleanup()

    def test_semantic_control_commands_and_pointer_buttons_are_wired(self) -> None:
        for command in ["move-to-control", "click-control", "double-click-control", "right-click-control"]:
            with self.subTest(command=command):
                result = self.run_helper(command, "--help")
                self.assertEqual(0, result.returncode, result.stderr)
                self.assertIn("--pipe-name", result.stdout)
                self.assertIn("--form-name", result.stdout)
                self.assertIn("--control-name", result.stdout)
                self.assertIn("--ref", result.stdout)

        helper = load_helper_module()
        calls = []

        class FakeUser32:
            # Real pointer input is unsafe in a unit test; this verifies the exact Win32 flag boundary.
            @staticmethod
            def SetCursorPos(x, y):
                calls.append(("move", x, y))
                return True

            @staticmethod
            def mouse_event(*args):
                calls.append(("mouse", *args))

        original_user32 = helper.user32
        original_sleep = helper.time.sleep
        try:
            helper.user32 = FakeUser32()
            helper.time.sleep = lambda _seconds: None
            helper.dispatch_pointer_action("right-click-control", {"x": 7, "y": 9}, "right", 1, 0)
            helper.dispatch_pointer_action("double-click-control", {"x": 11, "y": 13}, "left", 2, 0)
        finally:
            helper.user32 = original_user32
            helper.time.sleep = original_sleep

        mouse_flags = [call[1] for call in calls if call[0] == "mouse"]
        self.assertEqual(
            [
                helper.MOUSEEVENTF_RIGHTDOWN,
                helper.MOUSEEVENTF_RIGHTUP,
                helper.MOUSEEVENTF_LEFTDOWN,
                helper.MOUSEEVENTF_LEFTUP,
                helper.MOUSEEVENTF_LEFTDOWN,
                helper.MOUSEEVENTF_LEFTUP,
            ],
            mouse_flags,
        )

    def test_windows_list_reports_owner_root_z_order_and_modal_likelihood(self) -> None:
        helper = load_helper_module()

        class FakeUser32:
            # The live desktop z-order and modal-owner state are nondeterministic, so this fixes the Win32 boundary.
            @staticmethod
            def GetWindow(hwnd, flag):
                self.assertEqual(helper.GW_OWNER, flag)
                return helper.int_to_hwnd(10 if helper.hwnd_to_int(hwnd) == 20 else 0)

            @staticmethod
            def GetAncestor(hwnd, flag):
                self.assertEqual(helper.GA_ROOTOWNER, flag)
                return helper.int_to_hwnd(10 if helper.hwnd_to_int(hwnd) == 20 else helper.hwnd_to_int(hwnd))

            @staticmethod
            def IsWindowEnabled(hwnd):
                return helper.hwnd_to_int(hwnd) != 10

        original_user32 = helper.user32
        original_enum_top_windows = helper.enum_top_windows
        original_window_info = helper.window_info
        try:
            helper.user32 = FakeUser32()
            helper.enum_top_windows = lambda: [helper.int_to_hwnd(20), helper.int_to_hwnd(10)]
            helper.window_info = lambda hwnd: {
                "hwnd": helper.hwnd_to_int(hwnd),
                "pid": 42,
                "title": "Dialog" if helper.hwnd_to_int(hwnd) == 20 else "Main",
                "className": "TDialog" if helper.hwnd_to_int(hwnd) == 20 else "TMainForm",
                "visible": True,
                "enabled": helper.hwnd_to_int(hwnd) != 10,
                "foreground": helper.hwnd_to_int(hwnd) == 20,
            }
            args = SimpleNamespace(
                pid=None,
                name=None,
                caption_contains=None,
                class_name=None,
                visible=None,
                ref=None,
                fields=None,
            )

            result = helper.build_windows_list_response(args)
        finally:
            helper.user32 = original_user32
            helper.enum_top_windows = original_enum_top_windows
            helper.window_info = original_window_info

        self.assertEqual(2, result["count"])
        dialog = result["matches"][0]
        self.assertEqual(0, dialog["zOrder"])
        self.assertEqual(10, dialog["ownerHwnd"])
        self.assertEqual(10, dialog["rootOwnerHwnd"])
        self.assertFalse(dialog["ownerEnabled"])
        self.assertTrue(dialog["likelyModal"])

    def test_bridge_discovery_uses_narrow_requests_filters_and_projection(self) -> None:
        helper = load_helper_module()
        requests = []

        def fake_bridge_request(_pipe, request, timeout_ms):
            requests.append((json.loads(request), timeout_ms))
            if len(requests) == 1:
                return {
                    "ok": True,
                    "forms": [
                        {"name": "MainForm", "caption": "Orders", "className": "TMainForm", "visible": True},
                        {"name": "HiddenForm", "caption": "Other", "className": "TForm", "visible": False},
                    ],
                }
            return {
                "ok": True,
                "snapshotId": 4,
                "control": {
                    "ref": "@a0",
                    "name": "CustomerEdit",
                    "className": "TEdit",
                    "formName": "MainForm",
                    "visible": True,
                    "enabled": True,
                },
            }

        original_bridge_request = helper.bridge_request
        try:
            helper.bridge_request = fake_bridge_request
            forms_args = SimpleNamespace(
                pipe_name="Bridge.42",
                timeout_ms=900,
                name="MainForm",
                caption_contains="ord",
                class_name="TMainForm",
                visible="true",
                ref=None,
                fields="name,caption",
            )
            forms = helper.build_bridge_forms_response(forms_args, 700)
            control_args = SimpleNamespace(
                pipe_name="Bridge.42",
                timeout_ms=900,
                form_name="MainForm",
                control_name="CustomerEdit",
                ref=None,
                name="CustomerEdit",
                caption_contains=None,
                class_name="TEdit",
                visible="true",
                fields="ref,name,className",
            )
            control = helper.build_bridge_find_response(control_args, 600)
            control_args.ref = "@a0"
            control_args.form_name = None
            control_args.control_name = None
            control_args.name = None
            by_ref = helper.build_bridge_find_response(control_args, 500)
        finally:
            helper.bridge_request = original_bridge_request

        self.assertEqual([{"name": "MainForm", "caption": "Orders"}], forms["matches"])
        self.assertEqual([{"ref": "@a0", "name": "CustomerEdit", "className": "TEdit"}], control["matches"])
        self.assertEqual({"cmd": "forms.list"}, requests[0][0])
        self.assertEqual("control.resolve", requests[1][0]["cmd"])
        self.assertEqual("@a0", requests[2][0]["ref"])
        self.assertNotIn("form.map", json.dumps(requests))
        self.assertEqual([700, 600, 500], [request[1] for request in requests])
        self.assertEqual(1, by_ref["count"])

    def test_bridge_find_enriches_only_one_control_for_a_value_condition(self) -> None:
        helper = load_helper_module()
        requests = []
        responses = [
            {
                "ok": True,
                "snapshotId": 8,
                "control": {
                    "ref": "@a0",
                    "name": "CustomerEdit",
                    "className": "TEdit",
                    "formName": "MainForm",
                    "visible": True,
                    "enabled": True,
                },
            },
            {
                "ok": True,
                "control": {
                    "ref": "@a0",
                    "name": "CustomerEdit",
                    "className": "TEdit",
                    "formName": "MainForm",
                    "visible": True,
                    "enabled": True,
                    "value": "Agent input 42",
                },
            },
        ]

        def fake_bridge_request(_pipe, request, timeout_ms):
            requests.append((json.loads(request), timeout_ms))
            return responses.pop(0)

        original_bridge_request = helper.bridge_request
        try:
            helper.bridge_request = fake_bridge_request
            args = SimpleNamespace(
                pipe_name="Bridge.42",
                form_name="MainForm",
                control_name="CustomerEdit",
                ref=None,
                name="CustomerEdit",
                caption_contains=None,
                class_name="TEdit",
                visible="true",
                value="Agent input 42",
                fields="ref,name,value",
                pid=None,
            )
            result = helper.build_bridge_find_response(args, 500)
        finally:
            helper.bridge_request = original_bridge_request

        self.assertEqual([{"ref": "@a0", "name": "CustomerEdit", "value": "Agent input 42"}], result["matches"])
        self.assertEqual(["control.resolve", "control.info"], [request[0]["cmd"] for request in requests])
        self.assertNotIn("form.map", json.dumps(requests))

    def test_wait_lookup_uses_one_deadline_and_returns_final_timeout_evidence(self) -> None:
        helper = load_helper_module()
        clock = [0.0]
        remaining = []

        def lookup(remaining_ms):
            remaining.append(remaining_ms)
            return {"ok": True, "count": 0, "matches": [], "marker": len(remaining)}

        original_monotonic = helper.time.monotonic
        original_sleep = helper.time.sleep
        try:
            helper.time.monotonic = lambda: clock[0]
            helper.time.sleep = lambda seconds: clock.__setitem__(0, clock[0] + seconds)
            result, attempts, timed_out = helper.poll_until_match(250, 100, lookup)
        finally:
            helper.time.monotonic = original_monotonic
            helper.time.sleep = original_sleep

        self.assertTrue(timed_out)
        self.assertEqual(3, attempts)
        self.assertEqual([250, 150, 50], remaining)
        self.assertEqual(3, result["marker"])

        output = StringIO()
        with redirect_stdout(output):
            exit_code = helper.print_wait_result("wait-control", result, attempts, timed_out, 250)
        self.assertEqual(2, exit_code)
        payload = json.loads(output.getvalue())
        self.assertEqual("timeout", payload["reason"])
        self.assertEqual(result, payload["finalEvidence"])

    def test_wait_lookup_retries_transient_discovery_errors_within_deadline(self) -> None:
        helper = load_helper_module()
        clock = [0.0]
        calls = [0]

        def lookup(_remaining_ms):
            calls[0] += 1
            if calls[0] == 1:
                raise OSError("pipe is starting")
            return {"ok": True, "count": 1, "matches": [{"name": "MainForm"}]}

        original_monotonic = helper.time.monotonic
        original_sleep = helper.time.sleep
        try:
            helper.time.monotonic = lambda: clock[0]
            helper.time.sleep = lambda seconds: clock.__setitem__(0, clock[0] + seconds)
            result, attempts, timed_out = helper.poll_until_match(500, 50, lookup)
        finally:
            helper.time.monotonic = original_monotonic
            helper.time.sleep = original_sleep

        self.assertFalse(timed_out)
        self.assertEqual(2, attempts)
        self.assertEqual("MainForm", result["matches"][0]["name"])

    def test_discovery_and_wait_commands_are_documented_and_bridge_wait_is_bounded(self) -> None:
        for command in ["bridge-forms", "bridge-find", "windows-list", "wait-window", "wait-form", "wait-control"]:
            with self.subTest(command=command):
                result = self.run_helper(command, "--help")
                self.assertEqual(0, result.returncode, result.stderr)
                self.assertIn("--fields", result.stdout)
                if command.startswith("wait-"):
                    self.assertIn("--timeout-ms", result.stdout)
                    self.assertIn("--poll-ms", result.stdout)

        helper = load_helper_module()
        api = helper._winapi
        events = []
        write = mock.Mock()
        write.GetOverlappedResult.return_value = (len(b'{"cmd":"hello"}\n'), 0)
        read = mock.Mock(event=72)
        read.cancel.side_effect = lambda: events.append("cancel")
        read.GetOverlappedResult.side_effect = lambda wait: events.append(("drain", wait))
        with (
            mock.patch.object(helper, "wait_named_pipe", return_value=True),
            mock.patch.object(api, "CreateFile", return_value=71),
            mock.patch.object(api, "WriteFile", return_value=(write, 0)),
            mock.patch.object(api, "ReadFile", return_value=(read, api.ERROR_IO_PENDING)),
            mock.patch.object(api, "WaitForSingleObject", return_value=api.WAIT_TIMEOUT) as wait,
            mock.patch.object(api, "CloseHandle", side_effect=lambda handle: events.append(("close", handle))),
        ):
            with self.assertRaises(TimeoutError):
                helper.bridge_request_bounded("Bridge.42", '{"cmd":"hello"}', 75)

        self.assertEqual(72, wait.call_args.args[0])
        self.assertLessEqual(wait.call_args.args[1], 75)
        self.assertEqual(["cancel", ("drain", True), ("close", 71)], events)

    def test_foreground_session_input_helpers_release_down_events_after_dispatch_failure(self) -> None:
        helper = load_helper_module()
        self.assertEqual([helper.VK_CODES["ctrl"], ord("A")], helper.parse_key_chord("Ctrl+A"))
        self.assertEqual([helper.VK_CODES["alt"], helper.VK_CODES["f4"]], helper.parse_key_chord("Alt+F4"))
        for name in ["backspace", "delete", "home", "end", "insert", "pageup", "pagedown", "f1", "f12"]:
            with self.subTest(name=name):
                self.assertIsInstance(helper.virtual_key_for_name(name), int)
        self.assertTrue(helper.key_flags_for_vk(helper.VK_CODES["delete"]) & helper.KEYEVENTF_EXTENDEDKEY)

        calls = []
        original_send_key_input = helper.send_key_input
        original_sleep = helper.time.sleep
        try:
            helper.send_key_input = lambda vk, key_up=False: calls.append((vk, key_up))
            helper.time.sleep = lambda _seconds: None
            helper.send_key_chord(helper.parse_key_chord("Ctrl+A"), 0)
        finally:
            helper.send_key_input = original_send_key_input
            helper.time.sleep = original_sleep
        self.assertEqual(
            [
                (helper.VK_CODES["ctrl"], False),
                (ord("A"), False),
                (ord("A"), True),
                (helper.VK_CODES["ctrl"], True),
            ],
            calls,
        )

        calls.clear()

        def fail_on_a(vk, key_up=False):
            calls.append((vk, key_up))
            if vk == ord("A") and not key_up:
                raise OSError("injected SendInput failure")

        try:
            helper.send_key_input = fail_on_a
            with self.assertRaises(OSError):
                helper.send_key_chord(helper.parse_key_chord("Ctrl+A"), 0)
        finally:
            helper.send_key_input = original_send_key_input
        self.assertEqual(
            [
                (helper.VK_CODES["ctrl"], False),
                (ord("A"), False),
                (ord("A"), True),
                (helper.VK_CODES["ctrl"], True),
            ],
            calls,
        )

        mouse = []

        class FakeUser32:
            # Real mouse dispatch is unsafe; this injects a failure immediately after recording the down event.
            @staticmethod
            def mouse_event(flag, *_items):
                mouse.append(flag)
                if flag == helper.MOUSEEVENTF_LEFTDOWN:
                    raise OSError("injected mouse failure")

        original_user32 = helper.user32
        try:
            helper.user32 = FakeUser32()
            with self.assertRaises(OSError):
                helper.send_mouse_click("left", 1, 0)
        finally:
            helper.user32 = original_user32
        self.assertEqual([helper.MOUSEEVENTF_LEFTDOWN, helper.MOUSEEVENTF_LEFTUP], mouse)

        units = []

        def fail_unicode(unit, key_up=False):
            units.append((unit, key_up))
            if not key_up:
                raise OSError("injected Unicode failure")

        original_send_unicode_unit = helper.send_unicode_unit
        try:
            helper.send_unicode_unit = fail_unicode
            with self.assertRaises(OSError):
                helper.type_unicode_text("a", 0)
        finally:
            helper.send_unicode_unit = original_send_unicode_unit
        self.assertEqual([(ord("a"), False), (ord("a"), True)], units)

    def test_mouse_buttons_double_click_and_visible_move_share_one_dispatch_path(self) -> None:
        helper = load_helper_module()
        moves = []
        mouse = []
        sleeps = []

        class FakeUser32:
            # Real mouse movement is unsafe in a unit test; this fixes the exact User32 dispatch boundary.
            @staticmethod
            def GetCursorPos(point):
                point._obj.x = 0
                point._obj.y = 0
                return True

            @staticmethod
            def SetCursorPos(x, y):
                moves.append((x, y))
                return True

            @staticmethod
            def mouse_event(*args):
                mouse.append(args[0])

        original_user32 = helper.user32
        original_sleep = helper.time.sleep
        try:
            helper.user32 = FakeUser32()
            helper.time.sleep = lambda seconds: sleeps.append(seconds)
            helper.move_cursor(30, 60, 48)
            helper.send_mouse_click("middle", 2, 0)
        finally:
            helper.user32 = original_user32
            helper.time.sleep = original_sleep

        self.assertGreater(len(moves), 1)
        self.assertEqual((30, 60), moves[-1])
        self.assertAlmostEqual(0.048, sum(sleeps), places=3)
        self.assertEqual(
            [
                helper.MOUSEEVENTF_MIDDLEDOWN,
                helper.MOUSEEVENTF_MIDDLEUP,
                helper.MOUSEEVENTF_MIDDLEDOWN,
                helper.MOUSEEVENTF_MIDDLEUP,
            ],
            mouse,
        )

    def test_clear_and_type_replaces_selected_text_without_a_separate_delete(self) -> None:
        helper = load_helper_module()
        calls = []
        original_guard_real_input = helper.guard_real_input
        original_send_key_chord = helper.send_key_chord
        original_type_unicode_text = helper.type_unicode_text
        try:
            # Real SendInput would take the user's foreground; live certification proves the resulting VCL value.
            helper.guard_real_input = lambda _args: None
            helper.send_key_chord = (
                lambda keys, down_ms, _guard=None: calls.append(("chord", list(keys), down_ms))
            )
            helper.type_unicode_text = lambda text, delay_ms, _guard=None: calls.append(("text", text, delay_ms))
            args = SimpleNamespace(
                text="new value",
                delay_ms=3,
                down_ms=4,
                require_foreground_pid=42,
                require_foreground_hwnd=500,
            )
            output = StringIO()
            with redirect_stdout(output):
                result = helper.command_clear_and_type(args)
        finally:
            helper.guard_real_input = original_guard_real_input
            helper.send_key_chord = original_send_key_chord
            helper.type_unicode_text = original_type_unicode_text

        self.assertEqual(0, result)
        self.assertEqual(
            [
                ("chord", helper.parse_key_chord("Ctrl+A"), 4),
                ("text", "new value", 3),
            ],
            calls,
        )
        payload = json.loads(output.getvalue())
        self.assertTrue(payload["humanEquivalent"])
        self.assertTrue(payload["userInputEventsGenerated"])
        self.assertEqual("os-keyboard-input", payload["mutationSemantics"])

    def test_clear_and_type_deletes_selected_text_for_an_empty_replacement(self) -> None:
        helper = load_helper_module()
        calls = []
        original_guard_real_input = helper.guard_real_input
        original_send_key_chord = helper.send_key_chord
        original_type_unicode_text = helper.type_unicode_text
        try:
            # Real SendInput would take the user's foreground; live certification proves the resulting VCL value.
            helper.guard_real_input = lambda _args: None
            helper.send_key_chord = (
                lambda keys, down_ms, _guard=None: calls.append(("chord", list(keys), down_ms))
            )
            helper.type_unicode_text = lambda *_args: calls.append(("text",))
            args = SimpleNamespace(
                text="",
                delay_ms=3,
                down_ms=4,
                require_foreground_pid=42,
                require_foreground_hwnd=500,
            )
            output = StringIO()
            with redirect_stdout(output):
                result = helper.command_clear_and_type(args)
        finally:
            helper.guard_real_input = original_guard_real_input
            helper.send_key_chord = original_send_key_chord
            helper.type_unicode_text = original_type_unicode_text

        self.assertEqual(0, result)
        self.assertEqual(
            [
                ("chord", helper.parse_key_chord("Ctrl+A"), 4),
                ("chord", [helper.VK_CODES["backspace"]], 4),
            ],
            calls,
        )

    def test_click_rechecks_foreground_after_visible_pointer_move(self) -> None:
        helper = load_helper_module()
        guards = [None, 2]
        clicks = []
        original_guard_real_input = helper.guard_real_input
        original_move_cursor = helper.move_cursor
        original_send_mouse_click = helper.send_mouse_click
        try:
            helper.guard_real_input = lambda _args: guards.pop(0)
            helper.move_cursor = lambda _x, _y, _duration, guard: guard()
            helper.send_mouse_click = lambda *items: clicks.append(items)
            args = SimpleNamespace(
                x=10,
                y=20,
                button="left",
                count=1,
                down_ms=0,
                duration_ms=100,
                require_foreground_pid=42,
                require_foreground_hwnd=500,
            )
            result = helper.command_click(args)
        finally:
            helper.guard_real_input = original_guard_real_input
            helper.move_cursor = original_move_cursor
            helper.send_mouse_click = original_send_mouse_click

        self.assertEqual(2, result)
        self.assertEqual([], guards)
        self.assertEqual([], clicks)

    def test_foreground_session_expiry_mid_sequence_rechecks_real_lease_state(self) -> None:
        helper = load_helper_module()
        events = []
        sleeps = []
        expire_after_dispatch = [False]

        class FakeUser32:
            # Real delayed input is unsafe and nondeterministic; this fixes the guarded Win32 boundary.
            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(500)

            @staticmethod
            def GetCursorPos(point):
                point._obj.x = 0
                point._obj.y = 0
                return True

            @staticmethod
            def SetCursorPos(x, y):
                events.append(("cursor", x, y))
                expire_after_dispatch[0] = True
                return True

            @staticmethod
            def mouse_event(*items):
                events.append(("mouse", items[0]))
                if items[0] == helper.MOUSEEVENTF_LEFTDOWN:
                    expire_after_dispatch[0] = True

        original_user32 = helper.user32
        original_window_info = helper.window_info
        original_send_key_input = helper.send_key_input
        original_send_unicode_unit = helper.send_unicode_unit
        original_read_session = helper.read_session
        original_sleep = helper.time.sleep
        with tempfile.TemporaryDirectory() as directory:
            state_path = Path(directory) / "lease.json"

            def write_valid_session():
                expire_after_dispatch[0] = False
                helper.write_session(
                    state_path,
                    {
                        "sessionId": "mid-sequence-session",
                        "targetPid": 42,
                        "targetHwnd": 500,
                        "controllerPid": os.getpid(),
                        "expiresAtMs": helper.epoch_ms() + 5000,
                    },
                )

            def read_session(path):
                state = original_read_session(path)
                if state is not None and expire_after_dispatch[0]:
                    return {**state, "expiresAtMs": helper.epoch_ms() - 1}
                return state

            def send_key(vk, key_up=False):
                events.append(("key", vk, key_up))
                if not key_up:
                    expire_after_dispatch[0] = True

            def send_unicode(unit, key_up=False):
                events.append(("unicode", unit, key_up))
                if not key_up:
                    expire_after_dispatch[0] = True

            try:
                helper.user32 = FakeUser32()
                helper.window_info = lambda hwnd: {"hwnd": helper.hwnd_to_int(hwnd), "pid": 42, "title": "Target"}
                helper.send_key_input = send_key
                helper.send_unicode_unit = send_unicode
                helper.read_session = read_session
                helper.time.sleep = lambda seconds: sleeps.append(seconds)
                common = {
                    "require_foreground_pid": None,
                    "require_foreground_hwnd": None,
                    "session_id": "mid-sequence-session",
                    "state_path": str(state_path),
                }
                cases = [
                    (
                        "move",
                        helper.command_move,
                        {"x": 30, "y": 60, "duration_ms": 48},
                        [("cursor", 0, 0)],
                        [0.024],
                    ),
                    (
                        "double-click",
                        helper.command_double_click,
                        {"x": None, "y": None, "button": "left", "count": 2, "down_ms": 0, "duration_ms": 0},
                        [("mouse", helper.MOUSEEVENTF_LEFTDOWN), ("mouse", helper.MOUSEEVENTF_LEFTUP)],
                        [0.0],
                    ),
                    (
                        "key-chord",
                        helper.command_key_chord,
                        {"keys": "Ctrl+A", "down_ms": 0},
                        [
                            ("key", helper.VK_CODES["ctrl"], False),
                            ("key", helper.VK_CODES["ctrl"], True),
                        ],
                        [],
                    ),
                    (
                        "type-text",
                        helper.command_type_text,
                        {"text": "ab", "delay_ms": 1},
                        [("unicode", ord("a"), False), ("unicode", ord("a"), True)],
                        [0.001],
                    ),
                ]
                for name, command, values, expected, expected_sleeps in cases:
                    with self.subTest(command=name):
                        events.clear()
                        sleeps.clear()
                        write_valid_session()
                        output = StringIO()
                        with redirect_stdout(output):
                            result = command(SimpleNamespace(**common, **values))
                        self.assertEqual(2, result)
                        self.assertEqual("session-expired", json.loads(output.getvalue())["reason"])
                        self.assertEqual(expected, events)
                        self.assertEqual(expected_sleeps, sleeps)
            finally:
                helper.user32 = original_user32
                helper.window_info = original_window_info
                helper.send_key_input = original_send_key_input
                helper.send_unicode_unit = original_send_unicode_unit
                helper.read_session = original_read_session
                helper.time.sleep = original_sleep

    def test_general_input_commands_are_documented(self) -> None:
        for command in ["key-chord", "clear-and-type", "double-click"]:
            with self.subTest(command=command):
                result = self.run_helper(command, "--help")
                self.assertEqual(0, result.returncode, result.stderr)
        result = self.run_helper("move", "--help")
        self.assertIn("--duration-ms", result.stdout)
        result = self.run_helper("click", "--help")
        self.assertIn("--button", result.stdout)
        self.assertIn("--count", result.stdout)

    def test_foreground_session_start_renew_release_is_idempotent_and_announces_once(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            state_path = Path(directory) / "lease.json"
            event_path = Path(directory) / "events.jsonl"
            start_args = [
                "foreground-session",
                "start",
                "--target-pid",
                str(os.getpid()),
                "--target-hwnd",
                "500",
                "--controller-pid",
                str(os.getpid()),
                "--ttl-ms",
                "2000",
                "--state-path",
                str(state_path),
                "--event-path",
                str(event_path),
                "--dry-run",
            ]
            started = self.run_helper(*start_args)
            self.assertEqual(0, started.returncode, started.stderr)
            start_payload = json.loads(started.stdout)
            session_id = start_payload["sessionId"]
            watchdog_pid = start_payload["watchdogPid"]

            duplicate = self.run_helper(*start_args)
            self.assertEqual(0, duplicate.returncode, duplicate.stderr)
            duplicate_payload = json.loads(duplicate.stdout)
            self.assertEqual(session_id, duplicate_payload["sessionId"])
            self.assertTrue(duplicate_payload["reused"])
            self.assertFalse(duplicate_payload["announcementPlayed"])

            renewed = self.run_helper(
                "foreground-session",
                "renew",
                "--session-id",
                session_id,
                "--ttl-ms",
                "3000",
                "--state-path",
                str(state_path),
            )
            self.assertEqual(0, renewed.returncode, renewed.stderr)
            self.assertTrue(json.loads(renewed.stdout)["ok"])

            released = self.run_helper(
                "foreground-session",
                "release",
                "--session-id",
                session_id,
                "--state-path",
                str(state_path),
                "--event-path",
                str(event_path),
                "--dry-run",
            )
            self.assertEqual(0, released.returncode, released.stderr)
            self.assertTrue(json.loads(released.stdout)["announcementPlayed"])
            duplicate_release = self.run_helper(
                "foreground-session",
                "release",
                "--session-id",
                session_id,
                "--state-path",
                str(state_path),
                "--event-path",
                str(event_path),
                "--dry-run",
            )
            self.assertEqual(0, duplicate_release.returncode, duplicate_release.stderr)
            self.assertTrue(json.loads(duplicate_release.stdout)["alreadyReleased"])

            events = [json.loads(line) for line in event_path.read_text(encoding="utf-8").splitlines()]
            self.assertEqual(1, sum(event["event"] == "takeover" for event in events))
            self.assertEqual(1, sum(event["event"] == "release" for event in events))

            helper = load_helper_module()
            deadline = helper.time.monotonic() + 2
            while helper.process_alive(watchdog_pid) and helper.time.monotonic() < deadline:
                helper.time.sleep(0.02)
            self.assertFalse(helper.process_alive(watchdog_pid))

    def test_foreground_session_watchdog_releases_expired_and_abandoned_leases(self) -> None:
        helper = load_helper_module()
        with tempfile.TemporaryDirectory() as directory:
            for reason in ["expired", "controller-exited"]:
                with self.subTest(reason=reason):
                    state_path = Path(directory) / f"{reason}.json"
                    event_path = Path(directory) / f"{reason}.jsonl"
                    controller = None
                    controller_pid = os.getpid()
                    ttl_ms = 120
                    if reason == "controller-exited":
                        controller = subprocess.Popen(
                            [sys.executable, "-c", "import time; time.sleep(30)"],
                            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
                        )
                        controller_pid = controller.pid
                        ttl_ms = 5000
                    started = self.run_helper(
                        "foreground-session",
                        "start",
                        "--target-pid",
                        str(os.getpid()),
                        "--target-hwnd",
                        "500",
                        "--controller-pid",
                        str(controller_pid),
                        "--ttl-ms",
                        str(ttl_ms),
                        "--state-path",
                        str(state_path),
                        "--event-path",
                        str(event_path),
                        "--dry-run",
                    )
                    self.assertEqual(0, started.returncode, started.stderr)
                    watchdog_pid = json.loads(started.stdout)["watchdogPid"]
                    if controller is not None:
                        controller.terminate()
                        controller.wait(timeout=2)

                    deadline = helper.time.monotonic() + 3
                    while state_path.exists() and helper.time.monotonic() < deadline:
                        helper.time.sleep(0.02)
                    self.assertFalse(state_path.exists())
                    events = [json.loads(line) for line in event_path.read_text(encoding="utf-8").splitlines()]
                    releases = [event for event in events if event["event"] == "release"]
                    self.assertEqual([reason], [event["reason"] for event in releases])
                    while helper.process_alive(watchdog_pid) and helper.time.monotonic() < deadline:
                        helper.time.sleep(0.02)
                    self.assertFalse(helper.process_alive(watchdog_pid))

    def test_foreground_session_guard_rejects_invalid_lease_and_reports_active_lease(self) -> None:
        helper = load_helper_module()

        class FakeUser32:
            # Real foreground focus and cursor input are unsafe and nondeterministic in this unit test.
            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(500)

            @staticmethod
            def SetCursorPos(_x, _y):
                return True

        with tempfile.TemporaryDirectory() as directory:
            state_path = Path(directory) / "lease.json"
            session_id = "expected-session"
            valid_state = {
                "sessionId": session_id,
                "targetPid": 42,
                "targetHwnd": 500,
                "controllerPid": os.getpid(),
                "expiresAtMs": helper.epoch_ms() + 5000,
            }
            original_user32 = helper.user32
            original_window_info = helper.window_info
            try:
                helper.user32 = FakeUser32()
                helper.window_info = lambda _hwnd: {"hwnd": 500, "pid": 42, "title": "Target"}
                cases = [
                    (None, session_id, "session-absent"),
                    (valid_state, "wrong-session", "session-mismatch"),
                    ({**valid_state, "expiresAtMs": helper.epoch_ms() - 1}, session_id, "session-expired"),
                    ({**valid_state, "targetPid": 43}, session_id, "foreground-mismatch"),
                ]
                for state, supplied_id, reason in cases:
                    with self.subTest(reason=reason):
                        if state is None:
                            state_path.unlink(missing_ok=True)
                        else:
                            helper.write_session(state_path, state)
                        args = SimpleNamespace(
                            x=10,
                            y=20,
                            duration_ms=0,
                            require_foreground_pid=None,
                            require_foreground_hwnd=None,
                            session_id=supplied_id,
                            state_path=str(state_path),
                        )
                        output = StringIO()
                        with redirect_stdout(output):
                            result = helper.command_move(args)
                        self.assertEqual(2, result)
                        self.assertEqual(reason, json.loads(output.getvalue())["reason"])

                helper.write_session(state_path, valid_state)
                args.session_id = session_id
                output = StringIO()
                with redirect_stdout(output):
                    result = helper.command_move(args)
                self.assertEqual(0, result)
                self.assertEqual(session_id, json.loads(output.getvalue())["foregroundSession"]["sessionId"])
            finally:
                helper.user32 = original_user32
                helper.window_info = original_window_info

    def test_foreground_session_recovers_lock_abandoned_by_dead_process(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            state_path = Path(directory) / "lease.json"
            lock_path = state_path.with_name(state_path.name + ".lock")
            controller = subprocess.Popen(
                [sys.executable, "-c", "pass"],
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
            )
            controller.wait(timeout=2)
            lock_path.write_text(str(controller.pid), encoding="ascii")

            started = self.run_helper(
                "foreground-session",
                "start",
                "--target-pid",
                str(os.getpid()),
                "--target-hwnd",
                "500",
                "--controller-pid",
                str(os.getpid()),
                "--ttl-ms",
                "2000",
                "--state-path",
                str(state_path),
                "--dry-run",
            )
            self.assertEqual(0, started.returncode, started.stderr)
            payload = json.loads(started.stdout)
            released = self.run_helper(
                "foreground-session",
                "release",
                "--session-id",
                payload["sessionId"],
                "--state-path",
                str(state_path),
                "--dry-run",
            )
            self.assertEqual(0, released.returncode, released.stderr)

    def test_foreground_session_can_guard_one_pid_across_modal_hwnds(self) -> None:
        helper = load_helper_module()

        class FakeUser32:
            # Real modal focus and cursor input are unsafe and nondeterministic in this unit test.
            @staticmethod
            def GetForegroundWindow():
                return helper.int_to_hwnd(600)

            @staticmethod
            def SetCursorPos(_x, _y):
                return True

        with tempfile.TemporaryDirectory() as directory:
            state_path = Path(directory) / "lease.json"
            helper.write_session(
                state_path,
                {
                    "sessionId": "pid-session",
                    "targetPid": 42,
                    "targetHwnd": 0,
                    "controllerPid": os.getpid(),
                    "expiresAtMs": helper.epoch_ms() + 5000,
                },
            )
            args = SimpleNamespace(
                x=10,
                y=20,
                duration_ms=0,
                require_foreground_pid=None,
                require_foreground_hwnd=None,
                session_id="pid-session",
                state_path=str(state_path),
            )
            original_user32 = helper.user32
            original_window_info = helper.window_info
            try:
                helper.user32 = FakeUser32()
                helper.window_info = lambda _hwnd: {"hwnd": 600, "pid": 42, "title": "Modal"}
                output = StringIO()
                with redirect_stdout(output):
                    result = helper.command_move(args)
            finally:
                helper.user32 = original_user32
                helper.window_info = original_window_info

            self.assertEqual(0, result)
            self.assertEqual(0, json.loads(output.getvalue())["foregroundSession"]["targetHwnd"])

    def test_send_input_structure_matches_win32_layout(self) -> None:
        helper = load_helper_module()
        expected_size = 40 if ctypes.sizeof(ctypes.c_void_p) == 8 else 28

        self.assertEqual(expected_size, ctypes.sizeof(helper.INPUT))

    def test_arrow_keys_use_extended_key_flag(self) -> None:
        helper = load_helper_module()

        self.assertEqual(helper.KEYEVENTF_EXTENDEDKEY, helper.key_flags_for_vk(helper.VK_CODES["down"], False))
        self.assertEqual(
            helper.KEYEVENTF_EXTENDEDKEY | helper.KEYEVENTF_KEYUP,
            helper.key_flags_for_vk(helper.VK_CODES["down"], True),
        )

    def test_screenshot_window_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("screenshot-window", result.stdout)

    def test_bridge_window_info_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("bridge-window-info", result.stdout)

    def test_bridge_form_map_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("bridge-form-map", result.stdout)

    def test_bridge_provider_map_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("bridge-provider-map", result.stdout)

    def test_uia_map_cache_option_is_documented_in_help(self) -> None:
        result = self.run_helper("uia-map", "--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("--cache", result.stdout)
        self.assertIn("--plain", result.stdout)

    def test_uia_map_defaults_to_dotnet_cache_path(self) -> None:
        helper = load_helper_module()
        calls = []

        def fake_command_uia_cache_map(args):
            calls.append(args)
            return 42

        original_command_uia_cache_map = helper.command_uia_cache_map
        helper.command_uia_cache_map = fake_command_uia_cache_map
        try:
            args = type("Args", (), {"cache": False, "plain": False})()

            result = helper.command_uia_map(args)
        finally:
            helper.command_uia_cache_map = original_command_uia_cache_map

        self.assertEqual(42, result)
        self.assertEqual([args], calls)

    def test_bridge_control_info_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("bridge-control-info", result.stdout)

    def test_bridge_controls_info_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("bridge-controls-info", result.stdout)

    def test_bridge_batch_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("bridge-batch", result.stdout)

    def test_win32_map_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("win32-map", result.stdout)

    def test_hwnd_child_windows_stops_at_max_count(self) -> None:
        helper = load_helper_module()
        calls = []

        class FakeUser32:
            def GetWindow(self, hwnd, command):
                value = helper.hwnd_to_int(hwnd)
                calls.append((value, command))
                if command == helper.GW_CHILD:
                    return helper.int_to_hwnd(101)
                if command == helper.GW_HWNDNEXT and value < 110:
                    return helper.int_to_hwnd(value + 1)
                return helper.int_to_hwnd(0)

        original_user32 = helper.user32
        helper.user32 = FakeUser32()
        try:
            children = helper.hwnd_child_windows(helper.int_to_hwnd(100), max_count=3)
        finally:
            helper.user32 = original_user32

        self.assertEqual([101, 102, 103], [helper.hwnd_to_int(child) for child in children])
        self.assertEqual(
            [(100, helper.GW_CHILD), (101, helper.GW_HWNDNEXT), (102, helper.GW_HWNDNEXT)],
            calls,
        )

    def test_fast_map_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("fast-map", result.stdout)

    def test_fast_semantic_map_command_is_documented_in_help(self) -> None:
        result = self.run_helper("--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("fast-semantic-map", result.stdout)

    def test_fast_map_detail_option_is_documented_in_help(self) -> None:
        result = self.run_helper("fast-map", "--help")

        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn("--detail", result.stdout)

    def test_bridge_window_info_request_uses_handle_target(self) -> None:
        helper = load_helper_module()
        args = type("Args", (), {"target": "handle", "handle": 1234, "name": None})()

        payload = json.loads(helper.build_bridge_window_info_request(args))

        self.assertEqual({"cmd": "window.info", "target": "handle", "handle": 1234}, payload)

    def test_bridge_form_map_request_defaults_to_fast_geometry_visible(self) -> None:
        helper = load_helper_module()
        args = type(
            "Args",
            (),
            {
                "target": "focused",
                "handle": None,
                "name": None,
                "detail": "geometry",
                "include_accessibility": False,
                "all_controls": False,
            },
        )()

        payload = json.loads(helper.build_bridge_form_map_request(args))

        self.assertEqual(
            {
                "cmd": "form.map",
                "target": "focused",
                "detail": "geometry",
                "includeAccessibility": False,
                "visibleOnly": True,
            },
            payload,
        )

    def test_bridge_provider_map_request_defaults_to_bounded_semantic_tree(self) -> None:
        helper = load_helper_module()
        args = type(
            "Args",
            (),
            {
                "target": "handle",
                "handle": 1234,
                "name": None,
                "detail": "full",
                "max_depth": 3,
                "max_children": 200,
            },
        )()

        payload = json.loads(helper.build_bridge_provider_map_request(args))

        self.assertEqual(
            {
                "cmd": "provider.map",
                "target": "handle",
                "handle": 1234,
                "detail": "full",
                "maxDepth": 3,
                "maxChildren": 200,
            },
            payload,
        )

    def test_bridge_control_info_request_defaults_to_native_full_detail(self) -> None:
        helper = load_helper_module()
        args = type(
            "Args",
            (),
            {"ref": "@a2", "detail": "full", "include_accessibility": False},
        )()

        payload = json.loads(helper.build_bridge_control_info_request(args))

        self.assertEqual(
            {
                "cmd": "control.info",
                "ref": "@a2",
                "detail": "full",
                "includeAccessibility": False,
            },
            payload,
        )

    def test_bridge_controls_info_request_batches_refs(self) -> None:
        helper = load_helper_module()
        args = type(
            "Args",
            (),
            {"ref": ["@a1", "@a2"], "detail": "full", "include_accessibility": False},
        )()

        payload = json.loads(helper.build_bridge_controls_info_request(args))

        self.assertEqual(
            {
                "cmd": "controls.info",
                "refs": ["@a1", "@a2"],
                "detail": "full",
                "includeAccessibility": False,
            },
            payload,
        )

    def test_bridge_request_retries_when_pipe_is_between_instances(self) -> None:
        helper = load_helper_module()
        api = helper._winapi
        data = b'{"cmd":"hello"}\n'
        response = b'{"ok":true}\n'
        write = mock.Mock()
        write.GetOverlappedResult.return_value = (len(data), 0)
        read = mock.Mock()
        read.GetOverlappedResult.return_value = (len(response), 0)
        read.getbuffer.return_value = response
        with (
            mock.patch.object(helper, "wait_named_pipe", side_effect=[False, False, True]) as wait,
            mock.patch.object(helper.time, "sleep"),
            mock.patch.object(api, "CreateFile", return_value=71),
            mock.patch.object(api, "WriteFile", return_value=(write, 0)) as write_file,
            mock.patch.object(api, "ReadFile", return_value=(read, 0)),
            mock.patch.object(api, "CloseHandle"),
        ):
            result = helper.bridge_request("Bridge", '{"cmd":"hello"}', 1000)

        self.assertEqual({"ok": True}, result)
        self.assertEqual(3, wait.call_count)
        self.assertTrue(all(call.args[0] == r"\\.\pipe\Bridge" for call in wait.call_args_list))
        write_file.assert_called_once_with(71, data, overlapped=True)

    def test_bridge_clients_retry_busy_open_after_successful_wait(self) -> None:
        helper = load_helper_module()
        api = helper._winapi
        data = b'{"cmd":"hello"}\n'
        response = b'{"ok":true}\n'
        for batch in (False, True):
            with self.subTest(batch=batch):
                write = mock.Mock()
                write.GetOverlappedResult.return_value = (len(data), 0)
                read = mock.Mock()
                read.GetOverlappedResult.return_value = (len(response), 0)
                read.getbuffer.return_value = response
                with (
                    mock.patch.object(helper, "wait_named_pipe", return_value=True) as wait,
                    mock.patch.object(api, "CreateFile", side_effect=[ctypes.WinError(231), 71]) as open_pipe,
                    mock.patch.object(api, "WriteFile", return_value=(write, 0)) as write_file,
                    mock.patch.object(api, "ReadFile", return_value=(read, 0)),
                    mock.patch.object(api, "CloseHandle") as close_pipe,
                ):
                    if batch:
                        result = helper.bridge_request_many("Bridge", ['{"cmd":"hello"}'], 1000)
                        self.assertEqual([{"ok": True}], result)
                    else:
                        result = helper.bridge_request("Bridge", '{"cmd":"hello"}', 1000)
                        self.assertEqual({"ok": True}, result)
                self.assertEqual(2, wait.call_count)
                self.assertEqual(2, open_pipe.call_count)
                self.assertEqual(api.FILE_FLAG_OVERLAPPED, open_pipe.call_args.args[5])
                write_file.assert_called_once_with(71, data, overlapped=True)
                close_pipe.assert_called_once_with(71)

    def test_bridge_client_busy_retry_uses_original_deadline(self) -> None:
        helper = load_helper_module()
        clock = [100.0]
        timeouts = []

        def wait_named_pipe(_path, timeout_ms):
            timeouts.append(timeout_ms)
            return True

        def busy_open(*_args, **_kwargs):
            clock[0] += 0.005
            raise ctypes.WinError(231)

        with (
            mock.patch.object(helper, "wait_named_pipe", side_effect=wait_named_pipe),
            mock.patch.object(helper.time, "monotonic", side_effect=lambda: clock[0]),
            mock.patch.object(helper._winapi, "CreateFile", side_effect=busy_open),
        ):
            with self.assertRaisesRegex(RuntimeError, "Named pipe is not available"):
                helper.bridge_request("Bridge", '{"cmd":"hello"}', 8)

        self.assertEqual(2, len(timeouts))
        self.assertGreater(timeouts[0], timeouts[1])
        self.assertGreaterEqual(timeouts[1], 1)

    def test_bridge_request_reads_large_response_in_chunks(self) -> None:
        helper = load_helper_module()
        api = helper._winapi
        data = b'{"cmd":"map"}\n'
        response = ('{"ok":true,"payload":"' + ("x" * 65536) + '"}\r\n').encode("utf-8")
        write = mock.Mock()
        write.GetOverlappedResult.return_value = (len(data), 0)
        reads = []
        for chunk in (response[:65536], response[65536:]):
            read = mock.Mock()
            read.GetOverlappedResult.return_value = (len(chunk), 0)
            read.getbuffer.return_value = chunk
            reads.append((read, 0))
        with (
            mock.patch.object(helper, "wait_named_pipe", return_value=True),
            mock.patch.object(api, "CreateFile", return_value=71),
            mock.patch.object(api, "WriteFile", return_value=(write, 0)) as write_file,
            mock.patch.object(api, "ReadFile", side_effect=reads) as read_file,
            mock.patch.object(api, "CloseHandle"),
        ):
            result = helper.bridge_request("Bridge", '{"cmd":"map"}', 1000)

        self.assertEqual(True, result["ok"])
        self.assertEqual(65536, len(result["payload"]))
        write_file.assert_called_once_with(71, data, overlapped=True)
        self.assertEqual([mock.call(71, 65536, overlapped=True)] * 2, read_file.call_args_list)

    def test_wait_named_pipe_short_timeout_does_not_sleep_past_deadline(self) -> None:
        helper = load_helper_module()
        sleeps = []
        clock = [100.000]

        def fake_sleep(seconds):
            sleeps.append(seconds)
            clock[0] += seconds

        original_wait_named_pipe = helper.wait_named_pipe
        original_monotonic = helper.time.monotonic
        original_sleep = helper.time.sleep
        helper.wait_named_pipe = lambda _path, _timeout_ms: False
        helper.time.monotonic = lambda: clock[0]
        helper.time.sleep = fake_sleep
        try:
            result = helper.wait_named_pipe_before_deadline(r"\\.\pipe\Missing", clock[0] + 0.005)
        finally:
            helper.wait_named_pipe = original_wait_named_pipe
            helper.time.monotonic = original_monotonic
            helper.time.sleep = original_sleep

        self.assertFalse(result)
        self.assertTrue(sleeps)
        self.assertLessEqual(max(sleeps), 0.005)

    def test_fast_map_prefers_bridge_geometry_when_pipe_name_available(self) -> None:
        helper = load_helper_module()
        calls = []
        printed = []

        def fake_bridge_request(pipe_name, request, timeout_ms):
            calls.append((pipe_name, json.loads(request), timeout_ms))
            return {"ok": True, "cmd": "form.map", "controls": []}

        original_bridge_request = helper.bridge_request
        original_print_json = helper.print_json
        helper.bridge_request = fake_bridge_request
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": "MaxLogicAccessibilityAgentBridge.1234",
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 4,
                    "max_children": 200,
                    "timeout_ms": 123,
                },
            )()

            result = helper.command_fast_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.print_json = original_print_json

        self.assertEqual(0, result)
        self.assertEqual(
            [
                (
                    "MaxLogicAccessibilityAgentBridge.1234",
                    {
                        "cmd": "form.map",
                        "target": "focused",
                        "detail": "geometry",
                        "includeAccessibility": False,
                        "visibleOnly": True,
                    },
                    123,
                )
            ],
            calls,
        )
        self.assertEqual("maxlogic-bridge", printed[0]["mapSource"])
        self.assertIn("elapsedMs", printed[0])
        self.assertGreaterEqual(printed[0]["elapsedMs"], 0)

    def test_fast_map_preserves_bridge_elapsed_time(self) -> None:
        helper = load_helper_module()
        printed = []

        def fake_bridge_request(_pipe_name, _request, _timeout_ms):
            return {"ok": True, "cmd": "form.map", "controls": [], "elapsedMs": 4, "elapsedTicks": 40000}

        original_bridge_request = helper.bridge_request
        original_print_json = helper.print_json
        helper.bridge_request = fake_bridge_request
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": "MaxLogicAccessibilityAgentBridge.1234",
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 4,
                    "max_children": 200,
                    "timeout_ms": 123,
                },
            )()

            result = helper.command_fast_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.print_json = original_print_json

        self.assertEqual(0, result)
        self.assertEqual(4, printed[0]["bridgeElapsedMs"])
        self.assertGreaterEqual(printed[0]["elapsedMs"], 0)

    def test_fast_map_full_detail_uses_bridge_native_full_snapshot(self) -> None:
        helper = load_helper_module()
        calls = []
        printed = []

        def fake_bridge_request(pipe_name, request, timeout_ms):
            calls.append((pipe_name, json.loads(request), timeout_ms))
            return {"ok": True, "cmd": "form.map", "controls": []}

        original_bridge_request = helper.bridge_request
        original_print_json = helper.print_json
        helper.bridge_request = fake_bridge_request
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": "MaxLogicAccessibilityAgentBridge.1234",
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 4,
                    "max_children": 200,
                    "timeout_ms": 123,
                    "detail": "full",
                },
            )()

            result = helper.command_fast_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.print_json = original_print_json

        self.assertEqual(0, result)
        self.assertEqual(
            [
                (
                    "MaxLogicAccessibilityAgentBridge.1234",
                    {
                        "cmd": "form.map",
                        "target": "focused",
                        "detail": "full",
                        "includeAccessibility": False,
                        "visibleOnly": True,
                    },
                    123,
                )
            ],
            calls,
        )
        self.assertEqual("maxlogic-bridge", printed[0]["mapSource"])

    def test_fast_semantic_map_prefers_bridge_provider_tree_when_pipe_name_available(self) -> None:
        helper = load_helper_module()
        calls = []
        printed = []

        def fake_bridge_request(pipe_name, request, timeout_ms):
            calls.append((pipe_name, json.loads(request), timeout_ms))
            return {"ok": True, "cmd": "provider.map", "source": "maxlogic-provider", "nodeCount": 12}

        original_bridge_request = helper.bridge_request
        original_print_json = helper.print_json
        helper.bridge_request = fake_bridge_request
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": "MaxLogicAccessibilityAgentBridge.1234",
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 3,
                    "max_children": 200,
                    "timeout_ms": 123,
                    "detail": "full",
                },
            )()

            result = helper.command_fast_semantic_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.print_json = original_print_json

        self.assertEqual(0, result)
        self.assertEqual(
            [
                (
                    "MaxLogicAccessibilityAgentBridge.1234",
                    {
                        "cmd": "provider.map",
                        "target": "focused",
                        "detail": "full",
                        "maxDepth": 3,
                        "maxChildren": 200,
                    },
                    123,
                )
            ],
            calls,
        )
        self.assertEqual("maxlogic-provider", printed[0]["mapSource"])
        self.assertIn("elapsedMs", printed[0])

    def test_fast_semantic_map_falls_back_to_cached_uia_when_bridge_unavailable(self) -> None:
        helper = load_helper_module()
        calls = []

        def fake_bridge_request(_pipe_name, _request, _timeout_ms):
            raise TimeoutError("bridge not available")

        def fake_command_uia_cache_map(args):
            calls.append(args)
            return 77

        original_bridge_request = helper.bridge_request
        original_command_uia_cache_map = helper.command_uia_cache_map
        helper.bridge_request = fake_bridge_request
        helper.command_uia_cache_map = fake_command_uia_cache_map
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": "MaxLogicAccessibilityAgentBridge.1234",
                    "target": "handle",
                    "handle": 4321,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 3,
                    "max_children": 100,
                    "timeout_ms": 123,
                    "detail": "geometry",
                },
            )()

            result = helper.command_fast_semantic_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.command_uia_cache_map = original_command_uia_cache_map

        self.assertEqual(77, result)
        self.assertEqual(1, len(calls))
        self.assertFalse(calls[0].focused)
        self.assertEqual(4321, calls[0].hwnd)
        self.assertEqual("geometry", calls[0].detail)
        self.assertEqual(100, calls[0].max_children)
        self.assertEqual(
            [
                {
                    "source": "maxlogic-provider",
                    "pipeName": "MaxLogicAccessibilityAgentBridge.1234",
                    "ok": False,
                    "error": "bridge not available",
                }
            ],
            calls[0].fallback_attempts,
        )

    def test_fast_semantic_map_auto_bridge_probe_allows_provider_snapshot_time(self) -> None:
        helper = load_helper_module()
        bridge_calls = []
        uia_calls = []

        def fake_bridge_request(pipe_name, request, timeout_ms):
            bridge_calls.append((pipe_name, json.loads(request), timeout_ms))
            return {"ok": False, "errorCode": "bridge_busy"}

        def fake_command_uia_cache_map(args):
            uia_calls.append(args)
            return 77

        original_bridge_request = helper.bridge_request
        original_command_uia_cache_map = helper.command_uia_cache_map
        original_matching_windows = helper.matching_windows
        helper.bridge_request = fake_bridge_request
        helper.command_uia_cache_map = fake_command_uia_cache_map
        helper.matching_windows = lambda _pid, _title_contains, include_title=True: []
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": None,
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": 4321,
                    "title_contains": None,
                    "max_depth": 3,
                    "max_children": 200,
                    "timeout_ms": 5000,
                    "detail": "full",
                },
            )()

            result = helper.command_fast_semantic_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.command_uia_cache_map = original_command_uia_cache_map
            helper.matching_windows = original_matching_windows

        self.assertEqual(77, result)
        self.assertEqual(1, len(bridge_calls))
        self.assertGreaterEqual(bridge_calls[0][2], 50)
        self.assertEqual(1, len(uia_calls))

    def test_fast_semantic_map_pid_probe_skips_window_enumeration_without_title_filter(self) -> None:
        helper = load_helper_module()
        calls = []
        printed = []

        def fake_bridge_request(pipe_name, request, timeout_ms):
            calls.append((pipe_name, json.loads(request), timeout_ms))
            return {"ok": True, "cmd": "provider.map", "source": "maxlogic-provider", "nodeCount": 12}

        def fail_matching_windows(_pid, _title_contains, include_title=True):
            raise AssertionError("PID-only semantic bridge probing should not enumerate native windows.")

        original_bridge_request = helper.bridge_request
        original_matching_windows = helper.matching_windows
        original_print_json = helper.print_json
        helper.bridge_request = fake_bridge_request
        helper.matching_windows = fail_matching_windows
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": None,
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": 4321,
                    "title_contains": None,
                    "max_depth": 3,
                    "max_children": 200,
                    "timeout_ms": 5000,
                    "detail": "full",
                },
            )()

            result = helper.command_fast_semantic_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.matching_windows = original_matching_windows
            helper.print_json = original_print_json

        self.assertEqual(0, result)
        self.assertEqual(
            [
                (
                    "MaxLogicAccessibilityAgentBridge.4321",
                    {
                        "cmd": "provider.map",
                        "target": "focused",
                        "detail": "full",
                        "maxDepth": 3,
                        "maxChildren": 200,
                    },
                    75,
                )
            ],
            calls,
        )
        self.assertTrue(printed[0]["semanticBypass"])

    def test_fast_map_auto_tries_default_bridge_pipe_for_pid(self) -> None:
        helper = load_helper_module()
        calls = []
        printed = []

        def fake_bridge_request(pipe_name, request, timeout_ms, *, connect_timeout_ms):
            calls.append((pipe_name, json.loads(request), connect_timeout_ms))
            return {"ok": True, "cmd": "form.map", "controls": []}

        original_bridge_request = helper.bridge_request
        original_matching_windows = helper.matching_windows
        original_print_json = helper.print_json
        helper.bridge_request = fake_bridge_request
        helper.matching_windows = lambda pid, _title_contains, include_title=True: [
            {"hwnd": 9876, "pid": pid, "title": "Background app"}
        ]
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": None,
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": 4321,
                    "title_contains": None,
                    "max_depth": 4,
                    "max_children": 200,
                    "timeout_ms": 123,
                },
            )()

            result = helper.command_fast_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.matching_windows = original_matching_windows
            helper.print_json = original_print_json

        self.assertEqual(0, result)
        self.assertEqual(
            [
                (
                    "MaxLogicAccessibilityAgentBridge.4321",
                    {
                        "cmd": "form.map",
                        "target": "handle",
                        "detail": "geometry",
                        "includeAccessibility": False,
                        "visibleOnly": True,
                        "handle": 9876,
                    },
                    5,
                )
            ],
            calls,
        )
        self.assertEqual("maxlogic-bridge", printed[0]["mapSource"])

    def test_fast_map_auto_bridge_allows_capture_to_outlast_connect_budget(self) -> None:
        helper = load_helper_module()
        api = helper._winapi
        for cli_options, response_budget, capture_ms in (
            ([], 250, 160),
            (["--bridge-response-timeout-ms", "40"], 40, 15),
            (["--timeout-ms", "20"], 20, 15),
        ):
            with self.subTest(cli_options=cli_options):
                clock = [100.0]
                response = b'{"ok":true,"cmd":"form.map","controls":[]}\n'
                write = mock.Mock()
                read = mock.Mock()
                read.GetOverlappedResult.return_value = (len(response), 0)
                read.getbuffer.return_value = response

                def connect(_path, _timeout_ms):
                    clock[0] += 0.004
                    return True

                def write_request(_pipe, data, *, overlapped):
                    write.GetOverlappedResult.return_value = (len(data), 0)
                    return write, 0

                def wait_for_read(_event, timeout_ms):
                    clock[0] += min(capture_ms, timeout_ms) / 1000
                    return api.WAIT_OBJECT_0 if capture_ms <= timeout_ms else api.WAIT_TIMEOUT

                with (
                    mock.patch.object(helper.time, "monotonic", side_effect=lambda: clock[0]),
                    mock.patch.object(helper, "matching_windows", return_value=[]),
                    mock.patch.object(helper, "wait_named_pipe", side_effect=connect) as wait_pipe,
                    mock.patch.object(api, "CreateFile", return_value=71),
                    mock.patch.object(api, "WriteFile", side_effect=write_request),
                    mock.patch.object(api, "ReadFile", return_value=(read, api.ERROR_IO_PENDING)),
                    mock.patch.object(api, "WaitForSingleObject", side_effect=wait_for_read) as wait_read,
                    mock.patch.object(api, "CloseHandle"),
                    mock.patch.object(helper, "build_win32_map_response", return_value={"ok": True}),
                    mock.patch.object(helper, "print_json") as output,
                ):
                    self.assertEqual(0, helper.main(["fast-map", "--pid", "4321", *cli_options]))

                self.assertEqual("maxlogic-bridge", output.call_args.args[0]["mapSource"])
                self.assertLessEqual(wait_pipe.call_args.args[1], 5)
                wait_read.assert_called_once()
                self.assertIn(wait_read.call_args.args[1], range(response_budget - 1, response_budget + 1))

    def test_fast_map_auto_bridge_fallback_uses_short_probe_timeout(self) -> None:
        helper = load_helper_module()
        bridge_calls = []
        win32_calls = []
        printed = []

        def fake_bridge_request(pipe_name, request, timeout_ms, *, connect_timeout_ms):
            bridge_calls.append((pipe_name, json.loads(request), connect_timeout_ms))
            if error_code is None:
                raise RuntimeError("Named pipe is not available.")
            return {"ok": False, "errorCode": error_code}

        def fake_build_win32_map_response(args):
            win32_calls.append(args)
            return {"ok": True, "source": "win32", "nodeCount": 1, "root": {"hwnd": 42}}

        original_bridge_request = helper.bridge_request
        original_build_win32_map_response = helper.build_win32_map_response
        original_matching_windows = helper.matching_windows
        original_print_json = helper.print_json
        helper.bridge_request = fake_bridge_request
        helper.build_win32_map_response = fake_build_win32_map_response
        helper.matching_windows = lambda _pid, _title_contains, include_title=True: []
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": None,
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": 4321,
                    "title_contains": None,
                    "max_depth": 4,
                    "max_children": 200,
                    "timeout_ms": 5000,
                },
            )()

            for error_code in (None, "bridge_busy"):
                with self.subTest(error_code=error_code):
                    bridge_calls.clear()
                    win32_calls.clear()
                    printed.clear()
                    self.assertEqual(0, helper.command_fast_map(args))
                    self.assertEqual(1, len(bridge_calls))
                    self.assertLessEqual(bridge_calls[0][2], 5)
                    self.assertEqual(1, len(win32_calls))
                    self.assertEqual("win32", printed[0]["mapSource"])
                    self.assertEqual("geometry", win32_calls[0].detail)
                    attempt, = printed[0]["fallbackAttempts"]
                    if error_code is None:
                        self.assertEqual("Named pipe is not available.", attempt["error"])
                    else:
                        self.assertEqual(error_code, attempt["response"]["errorCode"])
        finally:
            helper.bridge_request = original_bridge_request
            helper.build_win32_map_response = original_build_win32_map_response
            helper.matching_windows = original_matching_windows
            helper.print_json = original_print_json

    def test_fast_map_auto_tries_default_bridge_pipe_for_handle_target(self) -> None:
        helper = load_helper_module()
        calls = []
        printed = []

        def fake_bridge_request(pipe_name, request, timeout_ms, *, connect_timeout_ms):
            calls.append((pipe_name, json.loads(request), connect_timeout_ms))
            return {"ok": True, "cmd": "form.map", "controls": []}

        original_bridge_request = helper.bridge_request
        original_get_window_pid_and_thread = helper.get_window_pid_and_thread
        original_print_json = helper.print_json
        helper.bridge_request = fake_bridge_request
        helper.get_window_pid_and_thread = lambda _hwnd: (2468, 9)
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": None,
                    "target": "handle",
                    "handle": 1234,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 4,
                    "max_children": 200,
                    "timeout_ms": 123,
                },
            )()

            result = helper.command_fast_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.get_window_pid_and_thread = original_get_window_pid_and_thread
            helper.print_json = original_print_json

        self.assertEqual(0, result)
        self.assertEqual(
            [
                (
                    "MaxLogicAccessibilityAgentBridge.2468",
                    {
                        "cmd": "form.map",
                        "target": "handle",
                        "detail": "geometry",
                        "includeAccessibility": False,
                        "visibleOnly": True,
                        "handle": 1234,
                    },
                    5,
                )
            ],
            calls,
        )
        self.assertEqual("maxlogic-bridge", printed[0]["mapSource"])

    def test_fast_map_auto_tries_default_bridge_pipe_for_focused_window(self) -> None:
        helper = load_helper_module()
        calls = []
        printed = []

        class FakeUser32:
            @staticmethod
            def GetForegroundWindow():
                return 3456

        def fake_bridge_request(pipe_name, request, timeout_ms, *, connect_timeout_ms):
            calls.append((pipe_name, json.loads(request), connect_timeout_ms))
            return {"ok": True, "cmd": "form.map", "controls": []}

        original_bridge_request = helper.bridge_request
        original_get_window_pid_and_thread = helper.get_window_pid_and_thread
        original_print_json = helper.print_json
        original_user32 = helper.user32
        helper.bridge_request = fake_bridge_request
        helper.get_window_pid_and_thread = lambda _hwnd: (1357, 9)
        helper.print_json = lambda payload: printed.append(payload)
        helper.user32 = FakeUser32()
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": None,
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 4,
                    "max_children": 200,
                    "timeout_ms": 123,
                },
            )()

            result = helper.command_fast_map(args)
        finally:
            helper.bridge_request = original_bridge_request
            helper.get_window_pid_and_thread = original_get_window_pid_and_thread
            helper.print_json = original_print_json
            helper.user32 = original_user32

        self.assertEqual(0, result)
        self.assertEqual(
            [
                (
                    "MaxLogicAccessibilityAgentBridge.1357",
                    {
                        "cmd": "form.map",
                        "target": "handle",
                        "detail": "geometry",
                        "includeAccessibility": False,
                        "visibleOnly": True,
                        "handle": 3456,
                    },
                    5,
                )
            ],
            calls,
        )
        self.assertEqual("maxlogic-bridge", printed[0]["mapSource"])

    def test_fast_map_uses_win32_without_bridge_pipe(self) -> None:
        helper = load_helper_module()
        printed = []
        calls = []

        def fake_build_win32_map_response(args):
            calls.append(args)
            return {"ok": True, "source": "win32", "nodeCount": 1, "root": {"hwnd": 42}}

        original_build_win32_map_response = helper.build_win32_map_response
        original_print_json = helper.print_json
        helper.build_win32_map_response = fake_build_win32_map_response
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": None,
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 3,
                    "max_children": 50,
                    "timeout_ms": 5000,
                },
            )()

            result = helper.command_fast_map(args)
        finally:
            helper.build_win32_map_response = original_build_win32_map_response
            helper.print_json = original_print_json

        self.assertEqual(0, result)
        self.assertEqual("win32", printed[0]["mapSource"])
        self.assertIn("elapsedMs", printed[0])
        self.assertGreaterEqual(printed[0]["elapsedMs"], 0)
        self.assertEqual(1, printed[0]["nodeCount"])
        self.assertEqual("geometry", calls[0].detail)

    def test_fast_map_full_detail_preserves_detail_for_win32_fallback(self) -> None:
        helper = load_helper_module()
        printed = []
        calls = []

        def fake_build_win32_map_response(args):
            calls.append(args)
            return {"ok": True, "source": "win32", "detail": args.detail, "nodeCount": 1, "root": {"hwnd": 42}}

        original_build_win32_map_response = helper.build_win32_map_response
        original_print_json = helper.print_json
        helper.build_win32_map_response = fake_build_win32_map_response
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": None,
                    "target": "focused",
                    "handle": None,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 3,
                    "max_children": 50,
                    "timeout_ms": 5000,
                    "detail": "full",
                },
            )()

            result = helper.command_fast_map(args)
        finally:
            helper.build_win32_map_response = original_build_win32_map_response
            helper.print_json = original_print_json

        self.assertEqual(0, result)
        self.assertEqual("win32", printed[0]["mapSource"])
        self.assertEqual("full", calls[0].detail)
        self.assertEqual("full", printed[0]["detail"])

    def test_win32_map_geometry_detail_skips_window_text(self) -> None:
        helper = load_helper_module()
        target_include_title = []

        class FakeUser32:
            @staticmethod
            def IsWindowVisible(_hwnd):
                return True

            @staticmethod
            def IsWindowEnabled(_hwnd):
                return True

        def fake_get_window_text(_hwnd):
            raise AssertionError("geometry win32 maps should not read HWND text")

        def fake_target_or_foreground_window(args, include_title=True):
            target_include_title.append(include_title)
            return {"hwnd": 42, "pid": 7, "threadId": 8, "title": "", "className": "Root"}, []

        original_user32 = helper.user32
        original_get_window_text = helper.get_window_text
        original_target_or_foreground_window = helper.target_or_foreground_window
        original_get_window_pid_and_thread = helper.get_window_pid_and_thread
        original_get_window_rect = helper.get_window_rect
        original_get_class_name = helper.get_class_name
        original_hwnd_child_windows = helper.hwnd_child_windows
        helper.user32 = FakeUser32()
        helper.get_window_text = fake_get_window_text
        helper.target_or_foreground_window = fake_target_or_foreground_window
        helper.get_window_pid_and_thread = lambda _hwnd: (7, 8)
        helper.get_window_rect = lambda _hwnd: {"left": 1, "top": 2, "right": 11, "bottom": 22, "width": 10, "height": 20}
        helper.get_class_name = lambda _hwnd: "FakeClass"
        helper.hwnd_child_windows = lambda _hwnd, _max_count=None: []
        try:
            args = type(
                "Args",
                (),
                {
                    "focused": False,
                    "hwnd": 42,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 1,
                    "max_children": 20,
                    "detail": "geometry",
                },
            )()

            payload = helper.build_win32_map_response(args)
        finally:
            helper.user32 = original_user32
            helper.get_window_text = original_get_window_text
            helper.target_or_foreground_window = original_target_or_foreground_window
            helper.get_window_pid_and_thread = original_get_window_pid_and_thread
            helper.get_window_rect = original_get_window_rect
            helper.get_class_name = original_get_class_name
            helper.hwnd_child_windows = original_hwnd_child_windows

        self.assertEqual("geometry", payload["detail"])
        self.assertEqual([False], target_include_title)
        self.assertNotIn("title", payload["root"])

    def test_uia_map_payload_marks_slow_semantic_path(self) -> None:
        helper = load_helper_module()
        printed = []

        class FakeRect:
            left = 1
            top = 2
            right = 11
            bottom = 22

        class FakeControl:
            Name = "Root"
            AutomationId = "root"
            ClassName = "FakeWindow"
            ControlTypeName = "WindowControl"
            HasKeyboardFocus = True
            IsEnabled = True
            BoundingRectangle = FakeRect()

            def GetChildren(self):
                return []

        class FakeAutomation:
            @staticmethod
            def GetFocusedControl():
                return FakeControl()

            @staticmethod
            def GetRootControl():
                return FakeControl()

        original_module = sys.modules.get("uiautomation")
        original_print_json = helper.print_json
        sys.modules["uiautomation"] = FakeAutomation
        helper.print_json = lambda payload: printed.append(payload)
        try:
            args = type("Args", (), {"focused": True, "max_depth": 1, "plain": True})()

            result = helper.command_uia_map(args)
        finally:
            helper.print_json = original_print_json
            if original_module is None:
                del sys.modules["uiautomation"]
            else:
                sys.modules["uiautomation"] = original_module

        self.assertEqual(0, result)
        self.assertTrue(printed[0]["slowSemanticPath"])
        self.assertEqual("semanticVerification", printed[0]["recommendedFor"])
        self.assertIn("coordinateDiscovery", printed[0]["notRecommendedFor"])
        self.assertIn("fast-map", printed[0]["fasterAlternatives"])
        self.assertIn("bridge-form-map", printed[0]["fasterAlternatives"])
        self.assertIn("bridge-provider-map", printed[0]["fasterAlternatives"])
        self.assertIn("win32-map --detail geometry", printed[0]["fasterAlternatives"])
        self.assertIn("elapsedMs", printed[0])
        self.assertGreaterEqual(printed[0]["elapsedMs"], 0)

    def test_uia_map_elapsed_time_includes_tree_materialization(self) -> None:
        helper = load_helper_module()
        printed = []
        elapsed_started = [False]
        tree_materialized = [False]
        control_calls = []

        class FakeControl:
            pass

        class FakeAutomation:
            @staticmethod
            def GetFocusedControl():
                return FakeControl()

        def fake_control_to_dict(control, depth, max_depth, max_children, detail="full"):
            control_calls.append((control, depth, max_depth, max_children, detail))
            tree_materialized[0] = True
            return {"name": "Root", "children": []}

        def fake_perf_counter():
            if not elapsed_started[0]:
                elapsed_started[0] = True
                return 1.0
            if tree_materialized[0]:
                return 1.5
            return 1.1

        original_module = sys.modules.get("uiautomation")
        original_print_json = helper.print_json
        original_perf_counter = helper.time.perf_counter
        original_control_to_dict = helper.control_to_dict
        sys.modules["uiautomation"] = FakeAutomation
        helper.print_json = lambda payload: printed.append(payload)
        helper.time.perf_counter = fake_perf_counter
        helper.control_to_dict = fake_control_to_dict
        try:
            args = type("Args", (), {"focused": True, "max_depth": 1, "max_children": 20, "plain": True})()

            result = helper.command_uia_map(args)
        finally:
            helper.print_json = original_print_json
            helper.time.perf_counter = original_perf_counter
            helper.control_to_dict = original_control_to_dict
            if original_module is None:
                del sys.modules["uiautomation"]
            else:
                sys.modules["uiautomation"] = original_module

        self.assertEqual(0, result)
        self.assertEqual(500.0, printed[0]["elapsedMs"])
        self.assertEqual(1, len(control_calls))
        self.assertEqual("full", control_calls[0][4])

    def test_uia_map_can_start_from_resolved_hwnd(self) -> None:
        helper = load_helper_module()
        printed = []
        calls = []

        class FakeRect:
            left = 1
            top = 2
            right = 11
            bottom = 22

        class FakeControl:
            Name = "FromHandle"
            AutomationId = "from-handle"
            ClassName = "FakeWindow"
            ControlTypeName = "WindowControl"
            HasKeyboardFocus = False
            IsEnabled = True
            BoundingRectangle = FakeRect()

            def GetChildren(self):
                return []

        class FakeAutomation:
            @staticmethod
            def ControlFromHandle(hwnd):
                calls.append(hwnd)
                return FakeControl()

        def fake_resolve_target_window(args):
            return {"hwnd": 1234}, [{"hwnd": 1234}]

        original_module = sys.modules.get("uiautomation")
        original_print_json = helper.print_json
        original_resolve_target_window = helper.resolve_target_window
        sys.modules["uiautomation"] = FakeAutomation
        helper.print_json = lambda payload: printed.append(payload)
        helper.resolve_target_window = fake_resolve_target_window
        try:
            args = type(
                "Args",
                (),
                {
                    "focused": False,
                    "hwnd": 1234,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 1,
                    "max_children": 20,
                    "plain": True,
                },
            )()

            result = helper.command_uia_map(args)
        finally:
            helper.print_json = original_print_json
            helper.resolve_target_window = original_resolve_target_window
            if original_module is None:
                del sys.modules["uiautomation"]
            else:
                sys.modules["uiautomation"] = original_module

        self.assertEqual(0, result)
        self.assertEqual([1234], calls)
        self.assertEqual("FromHandle", printed[0]["root"]["name"])
        self.assertEqual([{"hwnd": 1234}], printed[0]["matches"])

    def test_uia_map_command_passes_geometry_detail_to_tree_materialization(self) -> None:
        helper = load_helper_module()
        printed = []
        details = []

        class FakeControl:
            pass

        class FakeAutomation:
            @staticmethod
            def GetFocusedControl():
                return FakeControl()

        def fake_control_to_dict(control, depth, max_depth, max_children, detail="full"):
            details.append(detail)
            return {"rect": {"left": 1, "top": 2, "right": 11, "bottom": 22, "width": 10, "height": 20}}

        original_module = sys.modules.get("uiautomation")
        original_print_json = helper.print_json
        original_control_to_dict = helper.control_to_dict
        sys.modules["uiautomation"] = FakeAutomation
        helper.print_json = lambda payload: printed.append(payload)
        helper.control_to_dict = fake_control_to_dict
        try:
            args = type(
                "Args",
                (),
                {"focused": True, "max_depth": 1, "max_children": 20, "detail": "geometry", "plain": True},
            )()

            result = helper.command_uia_map(args)
        finally:
            helper.print_json = original_print_json
            helper.control_to_dict = original_control_to_dict
            if original_module is None:
                del sys.modules["uiautomation"]
            else:
                sys.modules["uiautomation"] = original_module

        self.assertEqual(0, result)
        self.assertEqual(["geometry"], details)
        self.assertEqual("geometry", printed[0]["detail"])

    def test_uia_map_cache_mode_uses_dotnet_cache_request(self) -> None:
        helper = load_helper_module()
        printed = []
        calls = []

        def fake_resolve_target_window(args):
            return {"hwnd": 1234}, [{"hwnd": 1234}]

        def fake_run(command, check, capture_output, text, timeout):
            calls.append((command, check, capture_output, text, timeout))
            return subprocess.CompletedProcess(
                command,
                0,
                stdout='{"root":{"name":"CachedRoot"},"nodeCount":1}',
                stderr="",
            )

        original_print_json = helper.print_json
        original_resolve_target_window = helper.resolve_target_window
        original_run = helper.subprocess.run
        helper.print_json = lambda payload: printed.append(payload)
        helper.resolve_target_window = fake_resolve_target_window
        helper.subprocess.run = fake_run
        try:
            args = type(
                "Args",
                (),
                {
                    "cache": True,
                    "focused": False,
                    "hwnd": 1234,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 2,
                    "max_children": 20,
                    "detail": "full",
                    "timeout_ms": 2500,
                },
            )()

            result = helper.command_uia_map(args)
        finally:
            helper.print_json = original_print_json
            helper.resolve_target_window = original_resolve_target_window
            helper.subprocess.run = original_run

        self.assertEqual(0, result)
        self.assertEqual(1, len(calls))
        self.assertIn("powershell", calls[0][0][0].lower())
        self.assertIn("CacheRequest", calls[0][0][-1])
        self.assertEqual(2.5, calls[0][4])
        self.assertEqual("uia-dotnet-cache", printed[0]["source"])
        self.assertTrue(printed[0]["cache"])
        self.assertEqual("CachedRoot", printed[0]["root"]["name"])
        self.assertEqual(1, printed[0]["nodeCount"])
        self.assertEqual({"hwnd": 1234}, printed[0]["target"])
        self.assertEqual([{"hwnd": 1234}], printed[0]["matches"])

    def test_uia_cache_map_exposes_fallback_attempts(self) -> None:
        helper = load_helper_module()
        printed = []

        def fake_run(command, check, capture_output, text, timeout):
            return subprocess.CompletedProcess(
                command,
                0,
                stdout='{"root":{"name":"CachedRoot"},"nodeCount":1}',
                stderr="",
            )

        original_print_json = helper.print_json
        original_run = helper.subprocess.run
        helper.print_json = lambda payload: printed.append(payload)
        helper.subprocess.run = fake_run
        try:
            args = type(
                "Args",
                (),
                {
                    "focused": True,
                    "max_depth": 2,
                    "max_children": 20,
                    "detail": "full",
                    "timeout_ms": 2500,
                    "fallback_attempts": [{"source": "maxlogic-provider", "ok": False, "error": "timeout"}],
                },
            )()

            result = helper.command_uia_cache_map(args)
        finally:
            helper.print_json = original_print_json
            helper.subprocess.run = original_run

        self.assertEqual(0, result)
        self.assertEqual([{"source": "maxlogic-provider", "ok": False, "error": "timeout"}],
                         printed[0]["fallbackAttempts"])

    def test_uia_cache_map_geometry_script_skips_semantic_property_cache(self) -> None:
        helper = load_helper_module()

        script = helper.build_uia_cache_map_script(1234, False, 2, 20, "geometry")

        self.assertIn("BoundingRectangleProperty", script)
        self.assertNotIn("NameProperty", script)
        self.assertNotIn("AutomationIdProperty", script)
        self.assertNotIn("ClassNameProperty", script)
        self.assertNotIn("ControlTypeProperty", script)
        self.assertNotIn("HasKeyboardFocusProperty", script)
        self.assertNotIn("IsEnabledProperty", script)

    def test_uia_cache_map_script_passes_cache_request_to_tree_walker(self) -> None:
        helper = load_helper_module()

        script = helper.build_uia_cache_map_script(1234, False, 2, 20, "full")

        self.assertIn("$script:lRequest = $lRequest", script)
        self.assertIn("$script:lWalker.GetFirstChild($aElement, $script:lRequest)", script)
        self.assertIn("$script:lWalker.GetNextSibling($lChild, $script:lRequest)", script)
        self.assertNotIn("$script:lWalker.GetFirstChild($aElement)\n", script)
        self.assertNotIn("$script:lWalker.GetNextSibling($lChild)\n", script)

    def test_uia_map_caps_children_per_node(self) -> None:
        helper = load_helper_module()

        class FakeRect:
            left = 1
            top = 2
            right = 11
            bottom = 22

        class FakeControl:
            def __init__(self, name, children=None):
                self.Name = name
                self.AutomationId = name.lower()
                self.ClassName = "Fake"
                self.ControlTypeName = "PaneControl"
                self.HasKeyboardFocus = False
                self.IsEnabled = True
                self.BoundingRectangle = FakeRect()
                self._children = children or []

            def GetChildren(self):
                return self._children

        root = FakeControl("Root", [FakeControl("One"), FakeControl("Two"), FakeControl("Three")])

        payload = helper.control_to_dict(root, 0, 1, 2)

        self.assertEqual(["One", "Two"], [child["name"] for child in payload["children"]])
        self.assertEqual(3, payload["childCount"])
        self.assertTrue(payload["childrenTruncated"])

    def test_uia_map_stops_sibling_walk_after_max_children(self) -> None:
        helper = load_helper_module()
        visited_siblings = []

        class FakeRect:
            left = 1
            top = 2
            right = 11
            bottom = 22

        class FakeControl:
            BoundingRectangle = FakeRect()

            def __init__(self, name, children=None):
                self.name = name
                self._children = children or []
                self._next = None
                for index, child in enumerate(self._children):
                    child._next = self._children[index + 1] if index + 1 < len(self._children) else None

            def GetChildren(self):
                raise AssertionError("Capped UIA maps should not materialize every child before truncating.")

            def GetFirstChildControl(self):
                if not self._children:
                    return None
                return self._children[0]

            def GetNextSiblingControl(self):
                visited_siblings.append(self.name)
                return self._next

        root = FakeControl(
            "Root",
            [
                FakeControl("One"),
                FakeControl("Two"),
                FakeControl("Three"),
                FakeControl("Four"),
            ],
        )

        payload = helper.control_to_dict(root, 0, 1, 2, "geometry")

        self.assertEqual(3, payload["childCount"])
        self.assertTrue(payload["childrenTruncated"])
        self.assertEqual(2, len(payload["children"]))
        self.assertEqual(["One", "Two"], visited_siblings)

    def test_uia_map_geometry_detail_skips_semantic_property_reads(self) -> None:
        helper = load_helper_module()
        semantic_accesses = []

        class FakeRect:
            left = 1
            top = 2
            right = 11
            bottom = 22

        class FakeControl:
            BoundingRectangle = FakeRect()

            def __init__(self, children=None):
                self._children = children or []

            @property
            def Name(self):
                semantic_accesses.append("Name")
                raise AssertionError("Geometry detail should not read UIA Name.")

            @property
            def AutomationId(self):
                semantic_accesses.append("AutomationId")
                raise AssertionError("Geometry detail should not read UIA AutomationId.")

            @property
            def ClassName(self):
                semantic_accesses.append("ClassName")
                raise AssertionError("Geometry detail should not read UIA ClassName.")

            @property
            def ControlTypeName(self):
                semantic_accesses.append("ControlTypeName")
                raise AssertionError("Geometry detail should not read UIA ControlTypeName.")

            @property
            def HasKeyboardFocus(self):
                semantic_accesses.append("HasKeyboardFocus")
                raise AssertionError("Geometry detail should not read UIA focus state.")

            @property
            def IsEnabled(self):
                semantic_accesses.append("IsEnabled")
                raise AssertionError("Geometry detail should not read UIA enabled state.")

            def GetChildren(self):
                return self._children

        root = FakeControl([FakeControl()])

        payload = helper.control_to_dict(root, 0, 1, 20, "geometry")

        self.assertEqual([], semantic_accesses)
        self.assertEqual({"left": 1, "top": 2, "right": 11, "bottom": 22, "width": 10, "height": 20}, payload["rect"])
        self.assertEqual(1, payload["childCount"])
        self.assertEqual(1, len(payload["children"]))
        self.assertNotIn("name", payload)
        self.assertNotIn("automationId", payload)

    def test_fast_map_rejects_missing_handle_target(self) -> None:
        helper = load_helper_module()
        calls = []

        def fake_build_win32_map_response(args):
            calls.append(args)
            return {"ok": True, "source": "win32"}

        original_build_win32_map_response = helper.build_win32_map_response
        helper.build_win32_map_response = fake_build_win32_map_response
        try:
            args = type(
                "Args",
                (),
                {
                    "pipe_name": None,
                    "target": "handle",
                    "handle": None,
                    "name": None,
                    "pid": None,
                    "title_contains": None,
                    "max_depth": 3,
                    "max_children": 50,
                    "timeout_ms": 5000,
                },
            )()

            result = helper.command_fast_map(args)
        finally:
            helper.build_win32_map_response = original_build_win32_map_response

        self.assertEqual(1, result)
        self.assertEqual([], calls)

    def test_bridge_window_info_request_rejects_missing_name(self) -> None:
        helper = load_helper_module()
        args = type("Args", (), {"target": "name", "handle": None, "name": None})()

        with self.assertRaises(ValueError):
            helper.build_bridge_window_info_request(args)

    def test_bridge_typed_commands_use_exact_requests_without_os_input(self) -> None:
        helper = load_helper_module()
        requests = []

        def fail_os_input(*_args, **_kwargs):
            self.fail("A typed bridge command crossed an OS input or activation boundary.")

        def fake_bridge_request(_pipe_name, request, _timeout_ms):
            payload = json.loads(request)
            requests.append(payload)
            if payload["cmd"] == "hello":
                return {
                    "ok": True,
                    "protocolVersion": 2,
                    "mutationEnabled": True,
                    "capabilities": [
                        "background-command-mode",
                        "snapshot-refs-v2",
                        "atomic-control-targets",
                    ],
                }
            if payload["cmd"] == "control.invoke":
                return {
                    "ok": True,
                    "cmd": "control.invoke",
                    "protocolVersion": 2,
                    "driveMode": "background-command",
                    "operationId": "op1",
                    "status": "queued",
                }
            return {
                "ok": True,
                "cmd": payload["cmd"],
                "protocolVersion": 2,
                "driveMode": "background-command",
            }

        original_request = helper.bridge_request_bounded
        original_user32 = helper.user32
        originals = {
            "activate_hwnd": helper.activate_hwnd,
            "move_cursor": helper.move_cursor,
            "send_mouse_click": helper.send_mouse_click,
            "send_key_input": helper.send_key_input,
            "send_unicode_unit": helper.send_unicode_unit,
        }
        helper.bridge_request_bounded = fake_bridge_request
        helper.user32 = SimpleNamespace(
            SetForegroundWindow=fail_os_input,
            SetCursorPos=fail_os_input,
            mouse_event=fail_os_input,
            SendInput=fail_os_input,
        )
        for name in originals:
            setattr(helper, name, fail_os_input)
        try:
            cases = [
                (
                    ["bridge-invoke", "--pipe-name", "Bridge.42", "--ref", "@s1a0", "--async"],
                    {"cmd": "control.invoke", "ref": "@s1a0"},
                ),
                (
                    ["bridge-operation-status", "--pipe-name", "Bridge.42", "--operation-id", "op1"],
                    {"cmd": "operation.status", "operationId": "op1", "consume": True},
                ),
                (
                    [
                        "bridge-operation-status", "--pipe-name", "Bridge.42", "--operation-id", "op1",
                        "--no-consume",
                    ],
                    {"cmd": "operation.status", "operationId": "op1", "consume": False},
                ),
                (
                    [
                        "bridge-set-text", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                        "--control-name", "edtSearch", "--text", "daily",
                    ],
                    {
                        "cmd": "control.setText",
                        "target": {"formName": "MainForm", "controlName": "edtSearch"},
                        "text": "daily",
                    },
                ),
                (
                    [
                        "bridge-set-checked", "--pipe-name", "Bridge.42", "--form-hwnd", "501",
                        "--control-name", "chkEnabled", "--checked",
                    ],
                    {
                        "cmd": "control.setChecked",
                        "target": {"formHandle": 501, "controlName": "chkEnabled"},
                        "checked": True,
                    },
                ),
                (
                    [
                        "bridge-set-checked", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                        "--control-name", "chkEnabled", "--unchecked",
                    ],
                    {
                        "cmd": "control.setChecked",
                        "target": {"formName": "MainForm", "controlName": "chkEnabled"},
                        "checked": False,
                    },
                ),
                (
                    [
                        "bridge-select", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                        "--control-name", "cmbQueue", "--text", "Today",
                    ],
                    {
                        "cmd": "control.select",
                        "target": {"formName": "MainForm", "controlName": "cmbQueue"},
                        "text": "Today",
                    },
                ),
                (
                    [
                        "bridge-select", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                        "--control-name", "cmbQueue", "--index", "2",
                    ],
                    {
                        "cmd": "control.select",
                        "target": {"formName": "MainForm", "controlName": "cmbQueue"},
                        "index": 2,
                    },
                ),
                (
                    ["bridge-focus", "--pipe-name", "Bridge.42", "--ref", "@s2a4"],
                    {"cmd": "control.focus", "ref": "@s2a4"},
                ),
                (
                    ["bridge-tab", "--pipe-name", "Bridge.42", "--shift"],
                    {"cmd": "keyboard.tab", "shift": True},
                ),
            ]
            for argv, expected in cases:
                with self.subTest(command=argv[0]):
                    requests.clear()
                    output = StringIO()
                    with redirect_stdout(output):
                        exit_code = helper.main(argv)
                    self.assertEqual(0, exit_code, output.getvalue())
                    self.assertEqual("hello", requests[0]["cmd"])
                    self.assertEqual(expected, requests[1])
                    self.assertEqual(2, len(requests))
        finally:
            helper.bridge_request_bounded = original_request
            helper.user32 = original_user32
            for name, original in originals.items():
                setattr(helper, name, original)

    def test_bridge_typed_commands_reject_invalid_targets_and_missing_capabilities(self) -> None:
        helper = load_helper_module()
        for values in [
            {"ref": None, "form_name": None, "form_hwnd": None, "control_name": None},
            {"ref": "@s1a0", "form_name": "MainForm", "form_hwnd": None, "control_name": "Button"},
            {"ref": "@s1a0", "form_name": None, "form_hwnd": None, "control_name": "Button"},
            {"ref": None, "form_name": "MainForm", "form_hwnd": 501, "control_name": "Button"},
            {"ref": None, "form_name": "MainForm", "form_hwnd": None, "control_name": None},
        ]:
            with self.subTest(values=values):
                with self.assertRaises(ValueError):
                    helper.build_bridge_target(SimpleNamespace(**values))

        capability_cases = [
            (
                {"ok": True, "protocolVersion": 1, "mutationEnabled": True, "capabilities": []},
                "--form-name",
                "MainForm",
            ),
            (
                {
                    "ok": True,
                    "protocolVersion": 2,
                    "mutationEnabled": True,
                    "capabilities": ["background-command-mode"],
                },
                "--form-name",
                "MainForm",
            ),
            (
                {
                    "ok": True,
                    "protocolVersion": 2,
                    "mutationEnabled": True,
                    "capabilities": ["background-command-mode", "atomic-control-targets"],
                },
                "--ref",
                "@s1a0",
            ),
            (
                {
                    "ok": True,
                    "protocolVersion": 2,
                    "mutationEnabled": False,
                    "capabilities": ["background-command-mode", "atomic-control-targets"],
                },
                "--form-name",
                "MainForm",
            ),
        ]
        original_request = helper.bridge_request_bounded
        for response, target_option, target_value in capability_cases:
            requests = []

            def fake_request(_pipe_name, request, _timeout_ms):
                requests.append(json.loads(request))
                return response

            helper.bridge_request_bounded = fake_request
            try:
                argv = ["bridge-focus", "--pipe-name", "Bridge.42", target_option, target_value]
                if target_option != "--ref":
                    argv.extend(["--control-name", "Button"])
                output = StringIO()
                with redirect_stdout(output):
                    exit_code = helper.main(argv)
                self.assertNotEqual(0, exit_code, output.getvalue())
                self.assertEqual([{"cmd": "hello"}], requests)
                self.assertNotIn("foreground", output.getvalue().lower())
            finally:
                helper.bridge_request_bounded = original_request

    def test_bridge_typed_commands_require_background_response_evidence(self) -> None:
        helper = load_helper_module()
        hello = {
            "ok": True,
            "protocolVersion": 2,
            "mutationEnabled": True,
            "capabilities": ["background-command-mode", "atomic-control-targets"],
        }
        invalid_responses = [
            {"ok": True, "cmd": "control.focus", "protocolVersion": 1, "driveMode": "background-command"},
            {"ok": True, "cmd": "control.click", "protocolVersion": 2, "driveMode": "background-command"},
            {"ok": True, "cmd": "control.focus", "protocolVersion": 2, "driveMode": "foreground-input"},
        ]
        original_request = helper.bridge_request_bounded
        try:
            for invalid_response in invalid_responses:
                responses = [hello, invalid_response]
                helper.bridge_request_bounded = lambda _pipe, _request, _timeout: responses.pop(0)
                output = StringIO()
                with redirect_stdout(output):
                    exit_code = helper.main([
                        "bridge-focus", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                        "--control-name", "Button",
                    ])
                self.assertNotEqual(0, exit_code, output.getvalue())
        finally:
            helper.bridge_request_bounded = original_request

    def test_bridge_select_supports_scalar_array_and_clear_payloads(self) -> None:
        helper = load_helper_module()
        requests = []

        def fake_request(_pipe_name, request, _timeout_ms):
            # A live named pipe requires a nondeterministic external VCL process; this tests our request boundary.
            payload = json.loads(request)
            requests.append(payload)
            if payload["cmd"] == "hello":
                return {
                    "ok": True,
                    "protocolVersion": 2,
                    "mutationEnabled": True,
                    "capabilities": ["background-command-mode", "atomic-control-targets"],
                }
            return {
                "ok": True,
                "cmd": "control.select",
                "protocolVersion": 2,
                "driveMode": "background-command",
            }

        original_request = helper.bridge_request_bounded
        helper.bridge_request_bounded = fake_request
        try:
            cases = [
                (["--index", "2"], {"index": 2}),
                (["--text", "Beta"], {"text": "Beta"}),
                (["--indices", "1", "3"], {"indices": [1, 3]}),
                (["--texts", "Alpha", "Gamma"], {"texts": ["Alpha", "Gamma"]}),
                (["--clear-selection"], {"indices": []}),
            ]
            for selector_args, expected_selector in cases:
                with self.subTest(selector=selector_args[0]):
                    requests.clear()
                    output = StringIO()
                    with redirect_stdout(output):
                        exit_code = helper.main([
                            "bridge-select", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                            "--control-name", "OptionsList", *selector_args,
                        ])
                    self.assertEqual(0, exit_code, output.getvalue())
                    self.assertEqual("hello", requests[0]["cmd"])
                    self.assertEqual(
                        {
                            "cmd": "control.select",
                            "target": {"formName": "MainForm", "controlName": "OptionsList"},
                            **expected_selector,
                        },
                        requests[1],
                    )
        finally:
            helper.bridge_request_bounded = original_request

    def test_bridge_invoke_waits_consumes_and_reports_terminal_result(self) -> None:
        helper = load_helper_module()
        responses = [
            {
                "ok": True,
                "protocolVersion": 2,
                "mutationEnabled": True,
                "capabilities": ["background-command-mode", "atomic-control-targets"],
            },
            {
                "ok": True, "cmd": "control.invoke", "protocolVersion": 2,
                "driveMode": "background-command", "operationId": "op7", "status": "queued",
            },
            {
                "ok": True, "cmd": "operation.status", "protocolVersion": 2,
                "driveMode": "background-command", "operationId": "op7", "status": "running",
                "terminal": False, "consumed": False,
            },
            {
                "ok": True, "cmd": "operation.status", "protocolVersion": 2,
                "driveMode": "background-command", "operationId": "op7", "status": "succeeded",
                "terminal": True, "consumed": True,
            },
        ]
        requests = []

        def fake_request(_pipe_name, request, _timeout_ms):
            requests.append(json.loads(request))
            return responses.pop(0)

        original_request = helper.bridge_request_bounded
        original_sleep = helper.time.sleep
        helper.bridge_request_bounded = fake_request
        helper.time.sleep = lambda _seconds: None
        try:
            output = StringIO()
            with redirect_stdout(output):
                exit_code = helper.main([
                    "bridge-invoke", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                    "--control-name", "btnApply",
                ])
        finally:
            helper.bridge_request_bounded = original_request
            helper.time.sleep = original_sleep

        self.assertEqual(0, exit_code, output.getvalue())
        self.assertEqual("succeeded", json.loads(output.getvalue())["status"])
        self.assertEqual(
            [
                {"cmd": "operation.status", "operationId": "op7", "consume": True},
                {"cmd": "operation.status", "operationId": "op7", "consume": True},
            ],
            requests[2:],
        )

    def test_bridge_action_invoke_reuses_wait_and_async_lifecycle(self) -> None:
        helper = load_helper_module()
        requests = []

        def fake_request(_pipe_name, request, _timeout_ms):
            # A live named pipe requires a nondeterministic external VCL process; this tests our request boundary.
            payload = json.loads(request)
            requests.append(payload)
            if payload["cmd"] == "hello":
                return {
                    "ok": True,
                    "protocolVersion": 2,
                    "mutationEnabled": True,
                    "capabilities": ["background-command-mode", "action-invoke"],
                }
            if payload["cmd"] == "action.invoke":
                return {
                    "ok": True, "cmd": "action.invoke", "protocolVersion": 2,
                    "driveMode": "background-command", "operationId": "op10", "status": "queued",
                }
            return {
                "ok": True, "cmd": "operation.status", "protocolVersion": 2,
                "driveMode": "background-command", "operationId": "op10", "status": "succeeded",
                "terminal": True, "consumed": True,
            }

        original_request = helper.bridge_request_bounded
        helper.bridge_request_bounded = fake_request
        try:
            output = StringIO()
            with redirect_stdout(output):
                exit_code = helper.main([
                    "bridge-action-invoke", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                    "--component-name", "SaveAction",
                ])
            self.assertEqual(0, exit_code, output.getvalue())
            self.assertEqual("succeeded", json.loads(output.getvalue())["status"])
            self.assertEqual(
                {"cmd": "action.invoke", "target": {"formName": "MainForm", "componentName": "SaveAction"}},
                requests[1],
            )
            self.assertEqual(
                {"cmd": "operation.status", "operationId": "op10", "consume": True}, requests[2],
            )

            requests.clear()
            output = StringIO()
            with redirect_stdout(output):
                exit_code = helper.main([
                    "bridge-action-invoke", "--pipe-name", "Bridge.42", "--data-module-name", "MainData",
                    "--component-name", "RefreshAction", "--async",
                ])
            self.assertEqual(0, exit_code, output.getvalue())
            self.assertEqual(
                {
                    "cmd": "action.invoke",
                    "target": {"dataModuleName": "MainData", "componentName": "RefreshAction"},
                },
                requests[1],
            )
            self.assertEqual(2, len(requests))

            requests.clear()
            output = StringIO()
            with redirect_stdout(output):
                exit_code = helper.main([
                    "bridge-action-invoke", "--pipe-name", "Bridge.42", "--form-hwnd", "501",
                    "--component-name", "ApplyMenu", "--async",
                ])
            self.assertEqual(0, exit_code, output.getvalue())
            self.assertEqual(
                {"cmd": "action.invoke", "target": {"formHandle": 501, "componentName": "ApplyMenu"}},
                requests[1],
            )
        finally:
            helper.bridge_request_bounded = original_request

    def test_bridge_action_invoke_validates_owner_and_capability(self) -> None:
        helper = load_helper_module()
        for values in [
            {"form_name": None, "form_hwnd": None, "data_module_name": None, "component_name": "Save"},
            {"form_name": "Main", "form_hwnd": 501, "data_module_name": None, "component_name": "Save"},
            {"form_name": "Main", "form_hwnd": None, "data_module_name": None, "component_name": ""},
            {"form_name": None, "form_hwnd": 0, "data_module_name": None, "component_name": "Save"},
        ]:
            with self.subTest(values=values):
                with self.assertRaises(ValueError):
                    helper.build_bridge_action_target(SimpleNamespace(**values))

        requests = []

        def fake_request(_pipe_name, request, _timeout_ms):
            # A live named pipe requires a nondeterministic external VCL process; this tests negotiation only.
            requests.append(json.loads(request))
            return {
                "ok": True,
                "protocolVersion": 2,
                "mutationEnabled": True,
                "capabilities": ["background-command-mode"],
            }

        original_request = helper.bridge_request_bounded
        helper.bridge_request_bounded = fake_request
        try:
            output = StringIO()
            with redirect_stdout(output):
                exit_code = helper.main([
                    "bridge-action-invoke", "--pipe-name", "Bridge.42", "--data-module-name", "MainData",
                    "--component-name", "RefreshAction",
                ])
        finally:
            helper.bridge_request_bounded = original_request

        self.assertNotEqual(0, exit_code, output.getvalue())
        self.assertEqual([{"cmd": "hello"}], requests)
        self.assertIn("action-invoke", output.getvalue())

    def test_bridge_invoke_failure_and_timeout_are_nonzero_with_evidence(self) -> None:
        helper = load_helper_module()
        hello = {
            "ok": True,
            "protocolVersion": 2,
            "mutationEnabled": True,
            "capabilities": ["background-command-mode", "atomic-control-targets"],
        }
        original_request = helper.bridge_request_bounded
        original_monotonic = helper.time.monotonic
        original_sleep = helper.time.sleep
        try:
            responses = [
                hello,
                {
                    "ok": True, "cmd": "control.invoke", "protocolVersion": 2,
                    "driveMode": "background-command", "operationId": "op8", "status": "queued",
                },
                {
                    "ok": True,
                    "cmd": "operation.status",
                    "protocolVersion": 2,
                    "driveMode": "background-command",
                    "operationId": "op8",
                    "status": "failed",
                    "terminal": True,
                    "consumed": True,
                    "operationErrorCode": "invoke_failed",
                    "operationMessage": "handler failed",
                },
            ]
            helper.bridge_request_bounded = lambda _pipe, _request, _timeout: responses.pop(0)
            output = StringIO()
            with redirect_stdout(output):
                exit_code = helper.main([
                    "bridge-invoke", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                    "--control-name", "btnApply",
                ])
            payload = json.loads(output.getvalue())
            self.assertEqual(2, exit_code)
            self.assertTrue(payload["ok"])
            self.assertEqual("invoke_failed", payload["operationErrorCode"])

            clock = [0.0]
            requests = []

            def pending_request(_pipe_name, request, timeout_ms):
                payload = json.loads(request)
                requests.append((payload, timeout_ms))
                if payload["cmd"] == "hello":
                    return hello
                if payload["cmd"] == "control.invoke":
                    return {
                        "ok": True, "cmd": "control.invoke", "protocolVersion": 2,
                        "driveMode": "background-command", "operationId": "op9", "status": "queued",
                    }
                return {
                    "ok": True, "cmd": "operation.status", "protocolVersion": 2,
                    "driveMode": "background-command", "operationId": "op9", "status": "running",
                    "terminal": False, "consumed": False,
                }

            helper.bridge_request_bounded = pending_request
            helper.time.monotonic = lambda: clock[0]
            helper.time.sleep = lambda seconds: clock.__setitem__(0, clock[0] + max(seconds, 0.001))
            output = StringIO()
            with redirect_stdout(output):
                exit_code = helper.main([
                    "bridge-invoke", "--pipe-name", "Bridge.42", "--form-name", "MainForm",
                    "--control-name", "btnApply", "--timeout-ms", "25",
                ])
            payload = json.loads(output.getvalue())
            self.assertEqual(2, exit_code)
            self.assertEqual("timeout", payload["reason"])
            self.assertEqual("op9", payload["operationId"])
            self.assertFalse(payload["consumed"])
            self.assertEqual("running", payload["lastStatus"])
            self.assertGreaterEqual(len(requests), 3)
            self.assertTrue(all(0 < timeout_ms <= 25 for _request, timeout_ms in requests))
        finally:
            helper.bridge_request_bounded = original_request
            helper.time.monotonic = original_monotonic
            helper.time.sleep = original_sleep

    def test_screenshot_window_captures_foreground_window(self) -> None:
        foreground = self.run_helper("foreground-window")
        self.assertEqual(0, foreground.returncode, foreground.stderr)
        window = json.loads(foreground.stdout)["window"]
        with tempfile.TemporaryDirectory() as temp_dir:
            output = Path(temp_dir) / "window.bmp"

            result = self.run_helper("screenshot-window", "--hwnd", str(window["hwnd"]), "--output", str(output))

            self.assertEqual(0, result.returncode, result.stderr)
            payload = json.loads(result.stdout)
            self.assertTrue(payload["ok"])
            self.assertEqual(str(output), payload["path"])
            self.assertGreater(os.path.getsize(output), 54)
            self.assertEqual(b"BM", output.read_bytes()[:2])

    def test_win32_map_returns_foreground_hwnd_tree(self) -> None:
        foreground = self.run_helper("foreground-window")
        self.assertEqual(0, foreground.returncode, foreground.stderr)
        window = json.loads(foreground.stdout)["window"]

        result = self.run_helper("win32-map", "--focused", "--max-depth", "1")

        self.assertEqual(0, result.returncode, result.stderr)
        payload = json.loads(result.stdout)
        self.assertTrue(payload["ok"])
        self.assertEqual("win32", payload["source"])
        self.assertEqual(window["hwnd"], payload["root"]["hwnd"])
        self.assertGreaterEqual(payload["nodeCount"], 1)
        self.assertIn("children", payload["root"])

    def test_dialog_list_inspects_classic_file_and_task_dialogs_without_activation(self) -> None:
        helper = load_helper_module()
        # Synthetic tree:
        #   1001: classic #32770 with German &Ja (IDYES=6), &Nein (IDNO=7), Static message
        #   1002: file #32770 with Edit (1148), &Speichern (IDOK=1)
        #   1003: TaskDialog #32770 with DirectUIHWND and no classic buttons
        classes = {
            1001: "#32770",
            1011: "Button",
            1012: "Button",
            1013: "Static",
            1002: "#32770",
            1021: "Edit",
            1022: "Button",
            1003: "#32770",
            1031: "DirectUIHWND",
        }
        texts = {
            1001: "Confirm",
            1011: "&Ja",
            1012: "&Nein",
            1013: "Wirklich speichern?",
            1002: "Save As",
            1021: "report.txt",
            1022: "&Speichern",
            1003: "Task Title",
        }
        ctrl_ids = {1011: 6, 1012: 7, 1013: 65535, 1021: 1148, 1022: 1}
        children = {
            1001: [helper.int_to_hwnd(1011), helper.int_to_hwnd(1012), helper.int_to_hwnd(1013)],
            1002: [helper.int_to_hwnd(1021), helper.int_to_hwnd(1022)],
            1003: [helper.int_to_hwnd(1031)],
        }

        class FakeUser32:
            @staticmethod
            def IsWindowVisible(_hwnd):
                return True

            @staticmethod
            def IsWindowEnabled(_hwnd):
                return True

            @staticmethod
            def GetDlgCtrlID(hwnd):
                return ctrl_ids.get(helper.hwnd_to_int(hwnd), 0)

            @staticmethod
            def GetWindowLongW(_hwnd, _idx):
                return 0  # BS_PUSHBUTTON

            @staticmethod
            def GetAncestor(_hwnd, _flag):
                return 0

        uia_payload = {
            "buttons": [
                {"caption": "Ja", "automationId": "CommandButton_6", "enabled": True},
                {"caption": "Nein", "automationId": "CommandButton_7", "enabled": True},
            ],
            "texts": ["Main instruction", "Details"],
        }

        with (
            mock.patch.object(helper, "user32", FakeUser32()),
            mock.patch.object(
                helper,
                "enum_top_windows",
                return_value=[helper.int_to_hwnd(1001), helper.int_to_hwnd(1002), helper.int_to_hwnd(1003)],
            ),
            mock.patch.object(helper, "get_window_pid_and_thread", return_value=(4242, 1)),
            mock.patch.object(helper, "get_class_name", side_effect=lambda h: classes.get(helper.hwnd_to_int(h), "")),
            mock.patch.object(helper, "get_window_text", side_effect=lambda h: texts.get(helper.hwnd_to_int(h), "")),
            mock.patch.object(helper, "hwnd_child_windows", side_effect=lambda h: children.get(helper.hwnd_to_int(h), [])),
            mock.patch.object(helper, "run_powershell_json", return_value=uia_payload),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-list", "--pid", "4242"])

        self.assertEqual(0, rc)
        payload = json.loads(out.getvalue())
        self.assertTrue(payload["ok"])
        self.assertEqual(3, payload["dialogCount"])

        classic, file_dlg, task_dlg = payload["dialogs"]
        self.assertEqual("dialog", classic["kind"])
        self.assertEqual("Wirklich speichern?", classic["message"])
        self.assertEqual(["yes", "no"], [b["role"] for b in classic["buttons"]])
        self.assertEqual(["Ja", "Nein"], [b["cleanCaption"] for b in classic["buttons"]])
        self.assertFalse(classic["hasFileNameInput"])

        self.assertEqual("file-dialog", file_dlg["kind"])
        self.assertTrue(file_dlg["hasFileNameInput"])
        self.assertEqual(1021, file_dlg["fileNameHwnd"])
        self.assertEqual("ok", file_dlg["buttons"][0]["role"])

        self.assertEqual("task-dialog", task_dlg["kind"])
        self.assertEqual("Main instruction\nDetails", task_dlg["message"])
        self.assertEqual(["yes", "no"], [b["role"] for b in task_dlg["buttons"]])
        self.assertEqual("uia", task_dlg["buttons"][0]["source"])

    def test_dialog_dismiss_uses_bm_click_for_classic_and_uia_invoke_for_task_dialog(self) -> None:
        helper = load_helper_module()
        classic_dialog = {
            "hwnd": 2001,
            "pid": 77,
            "className": "#32770",
            "kind": "dialog",
            "title": "Confirm",
            "message": "Continue?",
            "buttons": [
                {"caption": "&Ja", "cleanCaption": "Ja", "id": 6, "role": "yes", "hwnd": 2011, "source": "win32", "automationId": "", "enabled": True},
                {"caption": "&Nein", "cleanCaption": "Nein", "id": 7, "role": "no", "hwnd": 2012, "source": "win32", "automationId": "", "enabled": True},
            ],
            "hasFileNameInput": False,
            "fileNameHwnd": 0,
        }
        file_dialog = {
            "hwnd": 2002,
            "pid": 77,
            "className": "#32770",
            "kind": "file-dialog",
            "title": "Save",
            "message": "",
            "buttons": [
                {"caption": "&Save", "cleanCaption": "Save", "id": 1, "role": "ok", "hwnd": 2022, "source": "win32", "automationId": "", "enabled": True},
            ],
            "hasFileNameInput": True,
            "fileNameHwnd": 2021,
        }
        task_dialog = {
            "hwnd": 2003,
            "pid": 77,
            "className": "#32770",
            "kind": "task-dialog",
            "title": "Task",
            "message": "Choose",
            "buttons": [
                {"caption": "OK", "cleanCaption": "OK", "id": 1, "role": "ok", "hwnd": 0, "source": "uia", "automationId": "CommandButton_1", "enabled": True},
                {"caption": "Cancel", "cleanCaption": "Cancel", "id": 2, "role": "cancel", "hwnd": 0, "source": "uia", "automationId": "CommandButton_2", "enabled": True},
            ],
            "hasFileNameInput": False,
            "fileNameHwnd": 0,
        }
        ambiguous_dialog = {
            **classic_dialog,
            "buttons": [
                {"caption": "Retry", "cleanCaption": "Retry", "id": 4, "role": "retry", "hwnd": 2031, "source": "win32", "automationId": "", "enabled": True},
                {"caption": "Retry", "cleanCaption": "Retry", "id": 4, "role": "retry", "hwnd": 2032, "source": "win32", "automationId": "", "enabled": True},
            ],
        }

        actions: list[tuple[object, ...]] = []
        with (
            mock.patch.object(helper, "list_native_dialogs", return_value=[classic_dialog]),
            mock.patch.object(helper, "click_classic_dialog_button", side_effect=lambda h: actions.append(("bm_click", h))),
            mock.patch.object(helper, "wait_for_dialog_closed", return_value=True),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-dismiss", "--pid", "77", "--button", "yes"])
        self.assertEqual(0, rc)
        payload = json.loads(out.getvalue())
        self.assertEqual("BM_CLICK", payload["method"])
        self.assertTrue(payload["dismissed"])
        self.assertEqual([("bm_click", 2011)], actions)

        actions.clear()
        with (
            mock.patch.object(helper, "list_native_dialogs", return_value=[file_dialog]),
            mock.patch.object(helper, "set_dialog_file_name", side_effect=lambda h, name: actions.append(("set_file", h, name))),
            mock.patch.object(helper, "click_classic_dialog_button", side_effect=lambda h: actions.append(("bm_click", h))),
            mock.patch.object(helper, "wait_for_dialog_closed", return_value=True),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-dismiss", "--pid", "77", "--file-name", r"C:\tmp\demo.txt", "--button", "ok"])
        self.assertEqual(0, rc)
        self.assertTrue(json.loads(out.getvalue())["dismissed"])
        self.assertEqual([("set_file", 2021, r"C:\tmp\demo.txt"), ("bm_click", 2022)], actions)

        actions.clear()
        with (
            mock.patch.object(helper, "list_native_dialogs", return_value=[task_dialog]),
            mock.patch.object(
                helper,
                "invoke_task_dialog_button_uia",
                side_effect=lambda h, btn, _t: actions.append(("uia_invoke", h, btn["automationId"])),
            ),
            mock.patch.object(helper, "wait_for_dialog_closed", return_value=True),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-dismiss", "--pid", "77", "--button", "cancel"])
        self.assertEqual(0, rc)
        payload = json.loads(out.getvalue())
        self.assertEqual("uia-invoke", payload["method"])
        self.assertTrue(payload["dismissed"])
        self.assertEqual([("uia_invoke", 2003, "CommandButton_2")], actions)

        # Ambiguous button must fail without dispatching any action.
        actions.clear()
        with (
            mock.patch.object(helper, "list_native_dialogs", return_value=[ambiguous_dialog]),
            mock.patch.object(helper, "click_classic_dialog_button", side_effect=lambda h: actions.append(("bm_click", h))),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-dismiss", "--pid", "77", "--button", "retry"])
        self.assertNotEqual(0, rc)
        self.assertEqual([], actions)

        # Multiple dialogs without --hwnd must fail without action.
        actions.clear()
        with (
            mock.patch.object(helper, "list_native_dialogs", return_value=[classic_dialog, file_dialog]),
            mock.patch.object(helper, "click_classic_dialog_button", side_effect=lambda h: actions.append(("bm_click", h))),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-dismiss", "--pid", "77", "--button", "ok"])
        self.assertNotEqual(0, rc)
        self.assertEqual([], actions)

    def test_dialog_dismiss_verifies_handle_closure_and_reports_dismissed_flag(self) -> None:
        helper = load_helper_module()
        classic_dialog = {
            "hwnd": 2101,
            "pid": 77,
            "className": "#32770",
            "kind": "dialog",
            "title": "Confirm",
            "message": "Continue?",
            "buttons": [
                {"caption": "&OK", "cleanCaption": "OK", "id": 1, "role": "ok", "hwnd": 2111, "source": "win32", "automationId": "", "enabled": True},
            ],
            "hasFileNameInput": False,
            "fileNameHwnd": 0,
        }

        open_states = iter([True, False])
        with (
            mock.patch.object(helper, "list_native_dialogs", return_value=[classic_dialog]),
            mock.patch.object(helper, "click_classic_dialog_button"),
            mock.patch.object(helper, "is_dialog_open", side_effect=lambda _h: next(open_states, False)),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-dismiss", "--pid", "77", "--button", "ok", "--timeout-ms", "200"])
        self.assertEqual(0, rc)
        payload = json.loads(out.getvalue())
        self.assertTrue(payload["ok"])
        self.assertTrue(payload["dismissed"])

        with (
            mock.patch.object(helper, "list_native_dialogs", return_value=[classic_dialog]),
            mock.patch.object(helper, "click_classic_dialog_button"),
            mock.patch.object(helper, "is_dialog_open", return_value=True),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-dismiss", "--pid", "77", "--button", "ok", "--timeout-ms", "40"])
        self.assertNotEqual(0, rc)
        payload = json.loads(out.getvalue())
        self.assertFalse(payload["ok"])
        self.assertFalse(payload["dismissed"])

    def test_task_dialog_uia_excludes_title_bar_close_button_and_keeps_command_button_8(self) -> None:
        helper = load_helper_module()
        inspect_script = helper.build_task_dialog_inspect_script(3001)
        invoke_script = helper.build_task_dialog_invoke_script(3001, "CommandButton_8", "Close")
        self.assertIn("ControlType]::TitleBar", inspect_script)
        self.assertIn("ControlType]::TitleBar", invoke_script)
        self.assertIsNone(helper.parse_dialog_button_id_from_automation_id("Close"))
        self.assertEqual(8, helper.parse_dialog_button_id_from_automation_id("CommandButton_8"))

        yes_no_tree = {
            "buttons": [
                {"caption": "Close", "automationId": "Close", "enabled": True},
                {"caption": "Yes", "automationId": "CommandButton_6", "enabled": True},
                {"caption": "No", "automationId": "CommandButton_7", "enabled": True},
            ],
            "texts": ["Proceed?"],
        }
        with mock.patch.object(helper, "run_powershell_json", return_value=yes_no_tree):
            buttons, message = helper.inspect_task_dialog_uia(3001, 2000)
        self.assertEqual("Proceed?", message)
        self.assertEqual([(6, "yes", "Yes"), (7, "no", "No")], [(b["id"], b["role"], b["caption"]) for b in buttons])

        close_btn_tree = {
            "buttons": [
                {"caption": "Close", "automationId": "Close", "enabled": True},
                {"caption": "Close", "automationId": "CommandButton_8", "enabled": True},
            ],
            "texts": ["Done."],
        }
        with mock.patch.object(helper, "run_powershell_json", return_value=close_btn_tree):
            buttons, _ = helper.inspect_task_dialog_uia(3001, 2000)
        self.assertEqual([(8, "close", "CommandButton_8")], [(b["id"], b["role"], b["automationId"]) for b in buttons])

    def test_screenshot_control_resolves_via_bridge_and_crops_window_bitmap(self) -> None:
        helper = load_helper_module()
        # 4x4 synthetic BGRA image where pixel (x, y) is (x, y, 0x80, 0xFF).
        win_pixels = b"".join(bytes([x, y, 0x80, 0xFF]) for y in range(4) for x in range(4))
        win_rect = {"left": 100, "top": 200, "right": 104, "bottom": 204, "width": 4, "height": 4}
        resolve_response = {
            "ok": True,
            "cmd": "control.resolve",
            "control": {
                "ref": "@s1a2",
                "name": "btnSave",
                "rootHandle": 9001,
                "formHandle": 9001,
                "screenRect": {"left": 101, "top": 202, "right": 103, "bottom": 204, "width": 2, "height": 2},
            },
        }

        with tempfile.TemporaryDirectory() as temp_dir:
            output = Path(temp_dir) / "control.bmp"
            with (
                mock.patch.object(helper, "bridge_request_bounded", return_value=resolve_response),
                mock.patch.object(
                    helper,
                    "capture_window_pixels",
                    return_value=(win_rect, 4, 4, win_pixels, "PrintWindow"),
                ),
            ):
                out = StringIO()
                with redirect_stdout(out):
                    rc = helper.main(
                        [
                            "screenshot-control",
                            "--pipe-name",
                            "MaxLogicAccessibilityAgentBridge.100",
                            "--form-name",
                            "MainForm",
                            "--control-name",
                            "btnSave",
                            "--output",
                            str(output),
                        ]
                    )

            self.assertEqual(0, rc)
            payload = json.loads(out.getvalue())
            self.assertTrue(payload["ok"])
            self.assertEqual("screenshot-control", payload["action"])
            self.assertEqual(2, payload["capture"]["width"])
            self.assertEqual(2, payload["capture"]["height"])
            raw = output.read_bytes()
            self.assertEqual(b"BM", raw[:2])
            expected_pixels = b"".join(
                bytes([x, y, 0x80, 0xFF]) for y in (2, 3) for x in (1, 2)
            )
            self.assertEqual(expected_pixels, raw[54:])

    def test_bridge_targets_enumerates_pipes_without_probing_and_supports_optional_probe(self) -> None:
        helper = load_helper_module()
        pipe_entries = [
            "OtherPipe",
            "MaxLogicAccessibilityAgentBridge.notanumber",
            "MaxLogicAccessibilityAgentBridge.500",
            "MaxLogicAccessibilityAgentBridge.600",
        ]
        probe_calls: list[str] = []

        def fake_bridge(pipe_name: str, request_text: str, _timeout: int) -> dict[str, object]:
            probe_calls.append(f"{pipe_name}:{request_text}")
            return {"ok": True, "cmd": "hello", "protocolVersion": 2}

        with (
            mock.patch.object(helper.os, "listdir", return_value=pipe_entries),
            mock.patch.object(helper, "get_process_exe_path", side_effect=lambda pid: f"C:\\App\\app{pid}.exe"),
            mock.patch.object(
                helper,
                "matching_windows",
                side_effect=lambda pid, _t, include_title=True: [{"hwnd": pid * 10, "title": f"Main {pid}"}],
            ),
            mock.patch.object(helper, "bridge_request_bounded", side_effect=fake_bridge),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["bridge-targets"])
            self.assertEqual(0, rc)
            payload = json.loads(out.getvalue())
            self.assertEqual(2, payload["count"])
            self.assertEqual([], probe_calls)
            self.assertEqual(500, payload["targets"][0]["pid"])
            self.assertEqual("C:\\App\\app500.exe", payload["targets"][0]["exePath"])
            self.assertEqual(["Main 500"], payload["targets"][0]["captions"])

            out_probe = StringIO()
            with redirect_stdout(out_probe):
                rc_probe = helper.main(["bridge-targets", "--probe"])
            self.assertEqual(0, rc_probe)
            payload_probe = json.loads(out_probe.getvalue())
            self.assertEqual(2, len(probe_calls))
            self.assertTrue(payload_probe["targets"][0]["probe"]["ok"])

    def test_bridge_property_command_and_checklist_typed_commands_enforce_capabilities(self) -> None:
        helper = load_helper_module()
        sent: list[dict[str, object]] = []
        hello_state = {
            "ok": True,
            "cmd": "hello",
            "protocolVersion": 2,
            "mutationEnabled": False,
            "capabilities": [
                "background-command-mode",
                "snapshot-refs-v2",
                "atomic-control-targets",
                "control-properties",
                "app-commands",
                "checklist-set-checked",
            ],
        }

        def fake_bridge(_pipe: str, request_text: str, _timeout: int) -> dict[str, object]:
            req = json.loads(request_text)
            sent.append(req)
            cmd = req["cmd"]
            if cmd == "hello":
                return dict(hello_state)
            if cmd == "control.getProperty":
                return {"ok": True, "cmd": cmd, "protocolVersion": 2, "name": req["name"], "kind": "integer", "value": 10}
            if cmd == "app.commands":
                return {"ok": True, "cmd": cmd, "protocolVersion": 2, "commands": [{"name": "demo.status", "description": "Status"}]}
            return {"ok": True, "cmd": cmd, "protocolVersion": 2, "driveMode": "background-command"}

        with mock.patch.object(helper, "bridge_request_bounded", side_effect=fake_bridge):
            # Read-only bridge-get-property (form-only target) succeeds even when mutationEnabled is False.
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["bridge-get-property", "--pipe-name", "P", "--form-name", "MainForm", "--name", "Caption"])
            self.assertEqual(0, rc)
            self.assertEqual({"cmd": "control.getProperty", "target": {"formName": "MainForm"}, "name": "Caption"}, sent[-1])

            # Read-only bridge-commands succeeds when mutationEnabled is False.
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["bridge-commands", "--pipe-name", "P"])
            self.assertEqual(0, rc)
            self.assertEqual({"cmd": "app.commands"}, sent[-1])

            # Mutating bridge-set-property fails closed when mutationEnabled is False.
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(
                    ["bridge-set-property", "--pipe-name", "P", "--form-name", "MainForm", "--control-name", "edtQty", "--name", "MaxLength", "--value-json", "10"]
                )
            self.assertNotEqual(0, rc)

            # Enable mutations and test set-property, call, and indexed set-checked.
            hello_state["mutationEnabled"] = True
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(
                    ["bridge-set-property", "--pipe-name", "P", "--form-name", "MainForm", "--control-name", "edtQty", "--name", "MaxLength", "--value-json", "10"]
                )
            self.assertEqual(0, rc)
            self.assertEqual(10, sent[-1]["value"])

            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["bridge-call", "--pipe-name", "P", "--name", "demo.status", "--args-json", '{"x":1}'])
            self.assertEqual(0, rc)
            self.assertEqual({"cmd": "app.call", "name": "demo.status", "args": {"x": 1}}, sent[-1])

            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(
                    ["bridge-set-checked", "--pipe-name", "P", "--form-name", "MainForm", "--control-name", "chkList", "--index", "1", "--state", "grayed"]
                )
            self.assertEqual(0, rc)
            self.assertEqual(
                {"cmd": "control.setChecked", "target": {"formName": "MainForm", "controlName": "chkList"}, "state": "grayed", "index": 1},
                sent[-1],
            )

            # Missing capability fails closed before sending the command.
            hello_state["capabilities"] = ["background-command-mode", "atomic-control-targets"]
            sent.clear()
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(
                    ["bridge-set-checked", "--pipe-name", "P", "--form-name", "MainForm", "--control-name", "chkList", "--index", "1", "--checked"]
                )
            self.assertNotEqual(0, rc)
            self.assertEqual(["hello"], [r["cmd"] for r in sent])

    def test_bridge_layout_check_command_gating_and_payloads(self) -> None:
        helper = load_helper_module()
        sent: list[dict[str, object]] = []
        hello_state: dict[str, object] = {
            "ok": True,
            "cmd": "hello",
            "protocolVersion": 2,
            "mutationEnabled": False,
            "capabilities": [
                "background-command-mode",
                "form-layout-check",
            ],
        }

        def fake_bridge(_pipe: str, request_text: str, _timeout: int) -> dict[str, object]:
            req = json.loads(request_text)
            sent.append(req)
            cmd = req["cmd"]
            if cmd == "hello":
                return dict(hello_state)
            if cmd == "form.layoutCheck":
                mutated = req.get("ppis") != []
                resp: dict[str, object] = {
                    "ok": True,
                    "cmd": "form.layoutCheck",
                    "protocolVersion": 2,
                    "mutated": mutated,
                    "formCount": 1,
                    "forms": [],
                    "findingCount": 0,
                    "findings": [],
                }
                if mutated:
                    resp["driveMode"] = "background-command"
                return resp
            return {"ok": True, "cmd": cmd, "protocolVersion": 2}

        with mock.patch.object(helper, "bridge_request_bounded", side_effect=fake_bridge):
            # Current-only check works even when mutationEnabled is False.
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["bridge-layout-check", "--pipe-name", "P", "--form", "MainForm", "--current-only"])
            self.assertEqual(0, rc)
            self.assertEqual({"cmd": "form.layoutCheck", "form": "MainForm", "ppis": []}, sent[-1])

            # Default PPIs (requires mutation) fails closed when mutationEnabled is False.
            sent.clear()
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["bridge-layout-check", "--pipe-name", "P", "--form", "*"])
            self.assertNotEqual(0, rc)
            self.assertEqual(["hello"], [r["cmd"] for r in sent])

            # Out-of-range PPI is rejected client-side before talking to the bridge.
            sent.clear()
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["bridge-layout-check", "--pipe-name", "P", "--ppis", "72"])
            self.assertNotEqual(0, rc)
            self.assertEqual([], sent)

            # With mutations enabled, wildcard and explicit PPIs succeed.
            hello_state["mutationEnabled"] = True
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["bridge-layout-check", "--pipe-name", "P", "--form", "*", "--ppis", "144", "192"])
            self.assertEqual(0, rc)
            self.assertEqual({"cmd": "form.layoutCheck", "form": "*", "ppis": [144, 192]}, sent[-1])

            # Missing form-layout-check capability fails closed.
            hello_state["capabilities"] = ["background-command-mode"]
            sent.clear()
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["bridge-layout-check", "--pipe-name", "P", "--current-only"])
            self.assertNotEqual(0, rc)
            self.assertEqual(["hello"], [r["cmd"] for r in sent])

    def test_main_configures_dpi_awareness_before_command_dispatch(self) -> None:
        helper = load_helper_module()
        events: list[str] = []

        def fake_dpi() -> str:
            events.append("dpi")
            return "per-monitor-v2"

        def fake_dialog_list(_args) -> int:
            events.append("dispatch")
            return 0

        with (
            mock.patch.object(helper, "configure_dpi_awareness", side_effect=fake_dpi),
            mock.patch.object(helper, "command_dialog_list", side_effect=fake_dialog_list),
        ):
            rc = helper.main(["dialog-list", "--pid", "1234"])

        self.assertEqual(0, rc)
        self.assertEqual(["dpi", "dispatch"], events)

    def test_configure_dpi_awareness_prefers_v2_and_falls_back_cleanly(self) -> None:
        helper = self._load_real_helper_module()

        # 1. Primary path: SetProcessDpiAwarenessContext(PER_MONITOR_AWARE_V2), idempotent.
        v2_calls: list[object] = []

        class FakeUser32V2:
            def SetProcessDpiAwarenessContext(self, ctx):
                v2_calls.append(ctx)
                return 1

        with (
            mock.patch.object(helper, "_DPI_AWARENESS_MODE", None),
            mock.patch.object(helper, "user32", FakeUser32V2()),
        ):
            self.assertEqual("per-monitor-v2", helper.configure_dpi_awareness())
            self.assertEqual("per-monitor-v2", helper.configure_dpi_awareness())
        self.assertEqual(1, len(v2_calls))
        self.assertEqual(helper.DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2.value, v2_calls[0].value)

        # 2. Fallback to shcore.SetProcessDpiAwareness(PROCESS_PER_MONITOR_DPI_AWARE).
        shcore_calls: list[int] = []

        class FakeShcore:
            def SetProcessDpiAwareness(self, mode):
                shcore_calls.append(mode)
                return 0

        class FakeUser32NoV2:
            pass

        with (
            mock.patch.object(helper, "_DPI_AWARENESS_MODE", None),
            mock.patch.object(helper, "user32", FakeUser32NoV2()),
            mock.patch.object(helper.ctypes, "WinDLL", return_value=FakeShcore()),
        ):
            self.assertEqual("per-monitor", helper.configure_dpi_awareness())
        self.assertEqual([helper.PROCESS_PER_MONITOR_DPI_AWARE], shcore_calls)

        # 3. Fallback to user32.SetProcessDPIAware() when v2 and shcore are unavailable.
        legacy_calls: list[bool] = []

        class FakeUser32Legacy:
            def SetProcessDPIAware(self):
                legacy_calls.append(True)
                return 1

        with (
            mock.patch.object(helper, "_DPI_AWARENESS_MODE", None),
            mock.patch.object(helper, "user32", FakeUser32Legacy()),
            mock.patch.object(helper.ctypes, "WinDLL", side_effect=OSError("no shcore")),
        ):
            self.assertEqual("system", helper.configure_dpi_awareness())
        self.assertEqual([True], legacy_calls)

    def test_dialog_list_enriches_directui_task_dialog_win32_buttons_with_uia_ids_roles_and_message(self) -> None:
        helper = load_helper_module()
        inspect_script = helper.build_task_dialog_inspect_script(5001)
        self.assertIn("CCPushButton", inspect_script)
        self.assertIn("CommandButton_", inspect_script)
        self.assertIn("NativeWindowHandle", inspect_script)

        # Mirrors Delphi MessageDlg / ShowMessage on ComCtl32 v6:
        # #32770 -> DirectUIHWND -> CtrlNotifySink -> Button with GetDlgCtrlID == 0
        # and localized captions (&Tak / &Nie) that do NOT match English role names.
        classes = {
            5001: "#32770",
            5010: "DirectUIHWND",
            5011: "CtrlNotifySink",
            5012: "Button",
            5013: "CtrlNotifySink",
            5014: "Button",
        }
        texts = {
            5001: "Potwierdzenie",
            5012: "&Tak",
            5014: "&Nie",
        }
        children = {
            5001: [helper.int_to_hwnd(5010)],
            5010: [helper.int_to_hwnd(5011), helper.int_to_hwnd(5013)],
            5011: [helper.int_to_hwnd(5012)],
            5013: [helper.int_to_hwnd(5014)],
        }

        class FakeUser32:
            @staticmethod
            def IsWindowVisible(_hwnd):
                return True

            @staticmethod
            def IsWindowEnabled(_hwnd):
                return True

            @staticmethod
            def GetDlgCtrlID(_hwnd):
                return 0

            @staticmethod
            def GetWindowLongW(_hwnd, _idx):
                return 0  # BS_PUSHBUTTON

            @staticmethod
            def GetAncestor(_hwnd, _flag):
                return 0

        # Include a duplicate Button entry with empty automationId for the same HWND to test dedup.
        uia_payload = {
            "buttons": [
                {"caption": "Tak", "automationId": "CommandButton_6", "enabled": True, "hwnd": 5012},
                {"caption": "Tak", "automationId": "", "enabled": True, "hwnd": 5012},
                {"caption": "Nie", "automationId": "CommandButton_7", "enabled": True, "hwnd": 5014},
            ],
            "texts": ["Usunąć wybrane zamówienie?"],
        }

        with (
            mock.patch.object(helper, "user32", FakeUser32()),
            mock.patch.object(helper, "enum_top_windows", return_value=[helper.int_to_hwnd(5001)]),
            mock.patch.object(helper, "get_window_pid_and_thread", return_value=(8181, 1)),
            mock.patch.object(helper, "get_class_name", side_effect=lambda h: classes.get(helper.hwnd_to_int(h), "")),
            mock.patch.object(helper, "get_window_text", side_effect=lambda h: texts.get(helper.hwnd_to_int(h), "")),
            mock.patch.object(helper, "hwnd_child_windows", side_effect=lambda h: children.get(helper.hwnd_to_int(h), [])),
            mock.patch.object(helper, "run_powershell_json", return_value=uia_payload),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-list", "--pid", "8181"])

        self.assertEqual(0, rc)
        payload = json.loads(out.getvalue())
        self.assertEqual(1, payload["dialogCount"])
        dlg = payload["dialogs"][0]
        self.assertEqual("task-dialog", dlg["kind"])
        self.assertEqual("Usunąć wybrane zamówienie?", dlg["message"])
        self.assertEqual(2, len(dlg["buttons"]))
        self.assertEqual(
            [
                (6, "yes", 5012, "win32", "CommandButton_6", "&Tak"),
                (7, "no", 5014, "win32", "CommandButton_7", "&Nie"),
            ],
            [(b["id"], b["role"], b["hwnd"], b["source"], b["automationId"], b["caption"]) for b in dlg["buttons"]],
        )
        matched_no = helper.match_dialog_button(dlg["buttons"], "no")
        self.assertEqual(5014, matched_no["hwnd"])
        self.assertEqual("Nie", matched_no["cleanCaption"])

    def test_dialog_list_clears_static_field_labels_for_file_dialog_message(self) -> None:
        helper = load_helper_module()
        classes = {
            6001: "#32770",
            6011: "Static",
            6012: "Edit",
            6013: "Button",
            6014: "Button",
        }
        texts = {
            6001: "Otwieranie",
            6011: "&Nazwa pliku:",
            6012: "",
            6013: "&Otwórz",
            6014: "Anuluj",
        }
        ctrl_ids = {6011: 1090, 6012: 1148, 6013: 1, 6014: 2}
        children = {
            6001: [helper.int_to_hwnd(6011), helper.int_to_hwnd(6012), helper.int_to_hwnd(6013), helper.int_to_hwnd(6014)],
        }

        class FakeUser32:
            @staticmethod
            def IsWindowVisible(_hwnd):
                return True

            @staticmethod
            def IsWindowEnabled(_hwnd):
                return True

            @staticmethod
            def GetDlgCtrlID(hwnd):
                return ctrl_ids.get(helper.hwnd_to_int(hwnd), 0)

            @staticmethod
            def GetWindowLongW(_hwnd, _idx):
                return 0

            @staticmethod
            def GetAncestor(_hwnd, _flag):
                return 0

        with (
            mock.patch.object(helper, "user32", FakeUser32()),
            mock.patch.object(helper, "enum_top_windows", return_value=[helper.int_to_hwnd(6001)]),
            mock.patch.object(helper, "get_window_pid_and_thread", return_value=(9191, 1)),
            mock.patch.object(helper, "get_class_name", side_effect=lambda h: classes.get(helper.hwnd_to_int(h), "")),
            mock.patch.object(helper, "get_window_text", side_effect=lambda h: texts.get(helper.hwnd_to_int(h), "")),
            mock.patch.object(helper, "hwnd_child_windows", side_effect=lambda h: children.get(helper.hwnd_to_int(h), [])),
        ):
            out = StringIO()
            with redirect_stdout(out):
                rc = helper.main(["dialog-list", "--pid", "9191"])

        self.assertEqual(0, rc)
        payload = json.loads(out.getvalue())
        dlg = payload["dialogs"][0]
        self.assertEqual("file-dialog", dlg["kind"])
        self.assertEqual("", dlg["message"])
        self.assertEqual(["ok", "cancel"], [b["role"] for b in dlg["buttons"]])

    def test_powershell_uia_scripts_enable_per_monitor_dpi_awareness_before_uia_calls(self) -> None:
        helper = load_helper_module()
        scripts = {
            "uia-cache-map": helper.build_uia_cache_map_script(1234, False, 2, 20, "full"),
            "task-dialog-inspect": helper.build_task_dialog_inspect_script(5001),
            "task-dialog-invoke": helper.build_task_dialog_invoke_script(5001, "CommandButton_6", "Yes"),
        }
        for name, script in scripts.items():
            with self.subTest(script=name):
                self.assertIn("SetProcessDpiAwarenessContext", script)
                self.assertIn("SetThreadDpiAwarenessContext", script)
                self.assertIn("[IntPtr](-4)", script)
                dpi_idx = script.index("SetProcessDpiAwarenessContext")
                uia_idx = script.index("Add-Type -AssemblyName UIAutomationClient")
                self.assertLess(dpi_idx, uia_idx)

    def test_task_dialog_invoke_script_matches_ccpushbutton_and_commandbutton_like_inspect(self) -> None:
        helper = load_helper_module()
        invoke_script = helper.build_task_dialog_invoke_script(5001, "CommandButton_6", "Yes")
        self.assertIn("[System.Windows.Automation.Condition]::TrueCondition", invoke_script)
        self.assertIn("[System.Windows.Automation.ControlType]::Button", invoke_script)
        self.assertIn("CCPushButton", invoke_script)
        self.assertIn("CommandButton_", invoke_script)
        self.assertNotIn("PropertyCondition(", invoke_script)

    def test_inspect_native_dialog_falls_back_to_win32_and_reports_uia_error_on_uia_failure(self) -> None:
        helper = load_helper_module()
        classes = {
            7001: "#32770",
            7010: "DirectUIHWND",
            7011: "Static",
            7012: "Button",
        }
        texts = {
            7001: "Confirm",
            7011: "Proceed anyway?",
            7012: "&OK",
        }
        children = {
            7001: [helper.int_to_hwnd(7010), helper.int_to_hwnd(7011), helper.int_to_hwnd(7012)],
        }

        class FakeUser32:
            @staticmethod
            def IsWindowVisible(_hwnd):
                return True

            @staticmethod
            def IsWindowEnabled(_hwnd):
                return True

            @staticmethod
            def GetDlgCtrlID(_hwnd):
                return 0

            @staticmethod
            def GetWindowLongW(_hwnd, _idx):
                return 0  # BS_PUSHBUTTON

            @staticmethod
            def GetAncestor(_hwnd, _flag):
                return 0

        for exc in (
            subprocess.TimeoutExpired(cmd="powershell", timeout=1.0),
            RuntimeError("UIA probe crashed"),
        ):
            with self.subTest(exc=type(exc).__name__):
                clicked: list[int] = []
                with (
                    mock.patch.object(helper, "user32", FakeUser32()),
                    mock.patch.object(helper, "enum_top_windows", return_value=[helper.int_to_hwnd(7001)]),
                    mock.patch.object(helper, "get_window_pid_and_thread", return_value=(7171, 1)),
                    mock.patch.object(helper, "get_class_name", side_effect=lambda h: classes.get(helper.hwnd_to_int(h), "")),
                    mock.patch.object(helper, "get_window_text", side_effect=lambda h: texts.get(helper.hwnd_to_int(h), "")),
                    mock.patch.object(helper, "hwnd_child_windows", side_effect=lambda h: children.get(helper.hwnd_to_int(h), [])),
                    mock.patch.object(helper, "run_powershell_json", side_effect=exc),
                    mock.patch.object(helper, "click_classic_dialog_button", side_effect=lambda h: clicked.append(h)),
                    mock.patch.object(helper, "wait_for_dialog_closed", return_value=True),
                ):
                    out_list = StringIO()
                    with redirect_stdout(out_list):
                        rc_list = helper.main(["dialog-list", "--pid", "7171"])
                    out_dismiss = StringIO()
                    with redirect_stdout(out_dismiss):
                        rc_dismiss = helper.main(["dialog-dismiss", "--pid", "7171", "--button", "OK"])

                self.assertEqual(0, rc_list)
                list_payload = json.loads(out_list.getvalue())
                dlg = list_payload["dialogs"][0]
                self.assertEqual("task-dialog", dlg["kind"])
                self.assertEqual("Proceed anyway?", dlg["message"])
                self.assertTrue(dlg["uiaError"])
                self.assertEqual(1, len(dlg["buttons"]))
                self.assertEqual(7012, dlg["buttons"][0]["hwnd"])
                self.assertEqual("win32", dlg["buttons"][0]["source"])

                self.assertEqual(0, rc_dismiss)
                dismiss_payload = json.loads(out_dismiss.getvalue())
                self.assertTrue(dismiss_payload["ok"])
                self.assertEqual("BM_CLICK", dismiss_payload["method"])
                self.assertTrue(dismiss_payload["dismissed"])
                self.assertEqual([7012], clicked)


if __name__ == "__main__":
    unittest.main()
