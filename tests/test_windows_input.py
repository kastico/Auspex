#!/usr/bin/env python3
# Contract tests for platform/windows, platform/autoquit and platform/input.
# Run: python3 tests/test_windows_input.py
import json
import os
import socket
import stat
import subprocess
import tempfile
import threading
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORM = ROOT / "platform"

FAKE_HYPRCTL = """#!/bin/sh
echo "$@" >> "$HYPR_LOG"
case "$1" in
  clients) cat "$FAKE_CLIENTS" ;;
  activewindow) cat "$FAKE_ACTIVE" ;;
  monitors) printf '[{"id":0,"x":0,"y":0,"width":1920,"height":1080,"activeWorkspace":{"id":2}},{"id":1,"x":1920,"y":0,"width":1920,"height":1080,"activeWorkspace":{"id":5}}]' ;;
  dispatch) echo ok ;;
  eval) echo ok ;;
  getoption)
    case "$2" in
      input:follow_mouse) printf 'int: 1\\nset: true\\n' ;;
      input:accel_profile) printf 'str: [[EMPTY]]\\nset: false\\n' ;;
      input:scroll_factor) printf 'float: 1.000000\\nset: false\\n' ;;
      input:kb_options) printf 'str: [[EMPTY]]\\nset: false\\n' ;;
      *) printf '' ;;
    esac
    ;;
  *) echo ok ;;
esac
"""

ZEN_WINDOW = {
    "address": "0x1", "pid": 1234, "class": "zen", "title": "A page",
    "workspace": {"id": 2, "name": "2"}, "floating": True, "fullscreen": 0,
    "monitor": 0, "at": [10, 20], "size": [800, 600],
}
QS_WINDOW = {"address": "0x2", "pid": 9999, "class": "qs", "title": "Auspex", "workspace": {"id": 2}, "at": [0, 0], "size": [100, 100]}


class WindowsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        hypr = self.bin / "hyprctl"
        hypr.write_text(FAKE_HYPRCTL, encoding="utf-8")
        hypr.chmod(hypr.stat().st_mode | stat.S_IEXEC)
        self.log = self.base / "hypr.log"
        self.clients = self.base / "clients.json"
        self.active = self.base / "active.json"
        self.clients.write_text(json.dumps([ZEN_WINDOW, QS_WINDOW]), encoding="utf-8")
        self.active.write_text(json.dumps(ZEN_WINDOW), encoding="utf-8")
        self.env = dict(
            os.environ,
            PATH=str(self.bin) + os.pathsep + os.environ.get("PATH", ""),
            HYPR_LOG=str(self.log),
            FAKE_CLIENTS=str(self.clients),
            FAKE_ACTIVE=str(self.active),
            XDG_CONFIG_HOME=str(self.base / "config"),
        )

    def tearDown(self):
        self.tmp.cleanup()

    def run_adapter(self, name, *args, env=None):
        result = subprocess.run([str(PLATFORM / name), *args], capture_output=True, text=True,
                                env=env or self.env, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def calls(self):
        return self.log.read_text(encoding="utf-8").splitlines() if self.log.exists() else []

    def test_list_filters_own_windows_and_adds_fields(self):
        data = self.run_adapter("windows", "list")
        self.assertTrue(data["available"])
        self.assertEqual(len(data["windows"]), 1)
        window = data["windows"][0]
        self.assertEqual(window["class"], "zen")
        self.assertEqual(window["workspace"], 2)
        self.assertTrue(window["floating"])
        self.assertTrue(window["active"])

    def test_focus_uses_lua_dispatch(self):
        data = self.run_adapter("windows", "focus", "0x1")
        self.assertTrue(data["ok"])
        self.assertIn('dispatch hl.dsp.focus({ window = "address:0x1" })', self.calls())
        rejected = self.run_adapter("windows", "focus", "not-an-address")
        self.assertFalse(rejected["ok"])

    def test_maximize_toggles_mode(self):
        data = self.run_adapter("windows", "maximize")
        self.assertTrue(data["ok"])
        self.assertTrue(data["maximized"])
        self.assertIn("dispatch hl.dsp.window.fullscreen({ mode = 1 })", self.calls())
        self.log.unlink()
        active = dict(ZEN_WINDOW, fullscreen=1)
        self.active.write_text(json.dumps(active), encoding="utf-8")
        data = self.run_adapter("windows", "maximize")
        self.assertFalse(data["maximized"])
        self.assertIn("dispatch hl.dsp.window.fullscreen({ mode = 0 })", self.calls())

    def test_snap_left_resizes_and_saves_geometry(self):
        data = self.run_adapter("windows", "layout", "snap", "left")
        self.assertTrue(data["ok"])
        calls = "\n".join(self.calls())
        self.assertIn("dispatch hl.dsp.window.resize({ x = 960, y = 1080 })", calls)
        self.assertIn("dispatch hl.dsp.window.move({ x = 0, y = 0 })", calls)
        state = json.loads((self.base / "config" / "auspex" / "layout.json").read_text())
        self.assertIn("0x1", state["saved"])

    def test_windows_list_includes_monitors_and_focus_order(self):
        data = self.run_adapter("windows", "list")
        self.assertEqual(len(data["monitors"]), 2)
        self.assertEqual(data["monitors"][0]["id"], 0)
        ordered = dict(ZEN_WINDOW, address="0x5", title="second", focusHistoryID=3)
        first = dict(ZEN_WINDOW, address="0x6", title="recent", focusHistoryID=0)
        self.clients.write_text(json.dumps([ordered, first, QS_WINDOW]), encoding="utf-8")
        self.active.write_text(json.dumps(ordered), encoding="utf-8")
        data = self.run_adapter("windows", "list")
        self.assertEqual([w["address"] for w in data["windows"]], ["0x5", "0x6"])

    def test_corner_snap_named_monitor_and_presets(self):
        data = self.run_adapter("windows", "layout", "snap", "topright")
        self.assertTrue(data["ok"])
        calls = "\n".join(self.calls())
        self.assertIn("dispatch hl.dsp.window.resize({ x = 960, y = 540 })", calls)
        self.assertIn("dispatch hl.dsp.window.move({ x = 960, y = 0 })", calls)
        data = self.run_adapter("windows", "layout", "monitor", "1")
        self.assertTrue(data["ok"])
        self.assertIn('dispatch hl.dsp.window.move({ workspace = "5" })', self.calls()[-1])
        bad = self.run_adapter("windows", "layout", "monitor", "nope")
        self.assertFalse(bad["ok"])
        saved = self.run_adapter("windows", "layout", "preset", "save", "desk")
        self.assertTrue(saved["ok"])
        self.assertEqual(saved["saved"], 1)
        listed = self.run_adapter("windows", "layout", "preset", "list")
        self.assertEqual(listed["presets"], ["desk"])
        restored = self.run_adapter("windows", "layout", "preset", "restore", "desk")
        self.assertTrue(restored["ok"])
        self.assertEqual(restored["restored"], 1)
        missing = self.run_adapter("windows", "layout", "preset", "restore", "nope")
        self.assertFalse(missing["ok"])

    def test_workspace_move_and_monitor_move(self):
        data = self.run_adapter("windows", "layout", "ws", "next")
        self.assertTrue(data["ok"])
        self.assertIn('dispatch hl.dsp.window.move({ workspace = "3" })', self.calls())
        self.log.unlink()
        data = self.run_adapter("windows", "layout", "monitor", "next")
        self.assertTrue(data["ok"])
        self.assertIn('dispatch hl.dsp.window.move({ workspace = "5" })', self.calls())

    def test_autoquit_watch_quits_selected_app_when_last_window_closes(self):
        config = self.base / "config"
        (config / "auspex").mkdir(parents=True)
        (config / "auspex" / "autoquit.json").write_text(json.dumps({"classes": ["zen"]}), encoding="utf-8")
        runtime = self.base / "runtime"
        sock_dir = runtime / "hypr" / "test"
        sock_dir.mkdir(parents=True)
        path = sock_dir / ".socket2.sock"
        server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        server.bind(str(path))
        server.listen(1)
        target = subprocess.Popen(["sleep", "20"])
        try:
            window = dict(ZEN_WINDOW, pid=target.pid)
            self.clients.write_text(json.dumps([window]), encoding="utf-8")
            env = dict(self.env, XDG_CONFIG_HOME=str(config), XDG_RUNTIME_DIR=str(runtime),
                       HYPRLAND_INSTANCE_SIGNATURE="test")
            watcher = subprocess.Popen([str(PLATFORM / "autoquit"), "watch"], env=env)
            server.settimeout(4)
            conn, _ = server.accept()
            time.sleep(0.6)
            self.clients.write_text("[]", encoding="utf-8")
            conn.sendall(b"closewindow>>0x1\n")
            deadline = time.time() + 4
            while time.time() < deadline and target.poll() is None:
                time.sleep(0.1)
            self.assertIsNotNone(target.poll())
            conn.close()
            watcher.terminate()
            watcher.wait(timeout=3)
        finally:
            if target.poll() is None:
                target.kill()
            server.close()

    def test_autoquit_lists_and_toggles_classes(self):
        self.clients.write_text(json.dumps([
            ZEN_WINDOW,
            dict(ZEN_WINDOW, address="0x3"),
            dict(ZEN_WINDOW, address="0x4", pid=4321, **{"class": "foot"}),
        ]), encoding="utf-8")
        data = self.run_adapter("autoquit", "list")
        classes = {item["class"]: item["count"] for item in data["windows"]}
        self.assertEqual(classes, {"zen": 2, "foot": 1})
        self.assertEqual(data["classes"], [])
        toggled = self.run_adapter("autoquit", "toggle", "zen")
        self.assertEqual(toggled["classes"], ["zen"])
        toggled = self.run_adapter("autoquit", "toggle", "zen")
        self.assertEqual(toggled["classes"], [])

    def test_input_sync_applies_and_restores_compositor_settings(self):
        features = self.base / "config" / "auspex" / "features.json"
        features.parent.mkdir(parents=True, exist_ok=True)
        features.write_text(json.dumps({"installed": {
            "focusFollowsMouse": True, "mouseAcceleration": True, "scrollSpeed": True, "superKey": True}}),
            encoding="utf-8")
        self.run_adapter("input", "sync")
        calls = "\n".join(self.calls())
        self.assertIn("follow_mouse = 1", calls)
        self.assertIn('accel_profile = "flat"', calls)
        self.assertIn("scroll_factor = 1.25", calls)
        self.assertIn('kb_options = "caps:super"', calls)
        self.log.unlink()
        features.write_text(json.dumps({"installed": {
            "focusFollowsMouse": False, "mouseAcceleration": False, "scrollSpeed": False, "superKey": False}}),
            encoding="utf-8")
        self.run_adapter("input", "sync")
        calls = "\n".join(self.calls())
        self.assertIn('accel_profile = "adaptive"', calls)
        self.assertIn("scroll_factor = 1.0", calls)
        self.assertIn('kb_options = ""', calls)

    def test_input_selftest(self):
        result = subprocess.run([str(PLATFORM / "input"), "selftest"], capture_output=True, text=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("selftest ok", result.stdout)


if __name__ == "__main__":
    unittest.main()
