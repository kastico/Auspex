#!/usr/bin/env python3
# Contract tests for platform/compositor and Sway/Niri windows backends.
# Run: python3 tests/test_compositor.py
import json
import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORM = ROOT / "platform"

SWAY_TREE = {
    "type": "root", "nodes": [{
        "type": "output", "name": "DP-1", "nodes": [{
            "type": "workspace", "name": "2", "nodes": [
                {"type": "con", "id": 10, "pid": 123, "app_id": "zen", "name": "Page",
                 "window": 1, "focused": True, "fullscreen_mode": 0, "output": "DP-1",
                 "rect": {"x": 0, "y": 0, "width": 800, "height": 600}, "nodes": [], "floating_nodes": []},
                {"type": "con", "id": 11, "pid": 456, "app_id": "foot", "name": "Shell",
                 "window": 2, "focused": False, "fullscreen_mode": 0, "output": "DP-1",
                 "rect": {"x": 800, "y": 0, "width": 800, "height": 600}, "nodes": [], "floating_nodes": []},
            ], "floating_nodes": []
        }]
    }]
}
SWAY_OUTPUTS = [
    {"name": "DP-1", "focused": True, "rect": {"x": 0, "y": 0, "width": 1920, "height": 1080}},
    {"name": "HDMI-A-1", "focused": False, "rect": {"x": 1920, "y": 0, "width": 1920, "height": 1080}},
]


class CompositorTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.log = self.base / "calls.log"
        self.env = dict(os.environ, PATH=str(self.bin) + os.pathsep + os.environ.get("PATH", ""),
                        XDG_CONFIG_HOME=str(self.base / "config"), CALL_LOG=str(self.log))
        for key in ("HYPRLAND_INSTANCE_SIGNATURE", "SWAYSOCK", "NIRI_SOCKET"):
            self.env.pop(key, None)

    def tearDown(self):
        self.tmp.cleanup()

    def fake(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body, encoding="utf-8")
        path.chmod(path.stat().st_mode | stat.S_IEXEC)

    def run_tool(self, name, *args, env=None):
        result = subprocess.run([str(PLATFORM / name), *args], capture_output=True, text=True,
                                env=env or self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout) if result.stdout.strip().startswith("{") else result.stdout.strip()

    def test_detect_tiers(self):
        env = dict(self.env, HYPRLAND_INSTANCE_SIGNATURE="x")
        self.fake("hyprctl", "exit 0")
        env["PATH"] = str(self.bin) + os.pathsep + os.environ.get("PATH", "")
        info = self.run_tool("compositor", "info", env=env)
        self.assertEqual(info["compositor"], "hyprland")
        self.assertEqual(info["tier"], 1)
        self.assertTrue(info["capabilities"]["windows"])
        self.fake("swaymsg", "exit 0")
        sway_env = dict(self.env, SWAYSOCK="/run/sway.sock")
        info = self.run_tool("compositor", "info", env=sway_env)
        self.assertEqual(info["compositor"], "sway")
        self.assertEqual(info["tier"], 2)
        self.assertEqual(info["capabilities"]["windowAdapter"], "sway")
        self.assertTrue(info["capabilities"]["input"])
        x11 = self.run_tool("compositor", "tier",
                            env=dict(self.env, XDG_SESSION_TYPE="x11", XDG_CURRENT_DESKTOP="XFCE"))
        self.assertEqual(x11, "3")

    def test_sway_windows_focus_maximize_and_snap(self):
        tree = self.base / "tree.json"
        outputs = self.base / "outputs.json"
        tree.write_text(json.dumps(SWAY_TREE), encoding="utf-8")
        outputs.write_text(json.dumps(SWAY_OUTPUTS), encoding="utf-8")
        self.fake("swaymsg", '''echo "$@" >> "$CALL_LOG"
case "$1" in
  -t)
    case "$2" in
      get_tree) cat "%s" ;;
      get_outputs) cat "%s" ;;
    esac
    ;;
esac
exit 0''' % (tree, outputs))
        env = dict(self.env, SWAYSOCK="/run/sway.sock")
        data = self.run_tool("windows", "list", env=env)
        self.assertTrue(data["available"])
        self.assertEqual(len(data["windows"]), 2)
        zen = data["windows"][0]
        self.assertEqual(zen["address"], "sway:10")
        self.assertEqual(zen["class"], "zen")
        self.assertTrue(zen["active"])
        self.assertEqual([m["name"] for m in data["monitors"]], ["DP-1", "HDMI-A-1"])
        focused = self.run_tool("windows", "focus", "sway:11", env=env)
        self.assertTrue(focused["ok"])
        self.assertIn("-- [con_id=11] focus", self.log.read_text())
        maximized = self.run_tool("windows", "maximize", "sway:10", env=env)
        self.assertTrue(maximized["ok"])
        self.assertTrue(maximized["maximized"])
        self.assertIn("[con_id=10] fullscreen toggle", self.log.read_text())
        snapped = self.run_tool("windows", "layout", "snap", "left", env=env)
        self.assertTrue(snapped["ok"])
        log = self.log.read_text()
        self.assertIn("[con_id=10] floating enable", log)
        self.assertIn("[con_id=10] resize set width 960 px height 1080 px", log)
        self.assertIn("[con_id=10] move position 0 px 0 px", log)

    def test_sway_workspace_mode_and_input_sync(self):
        spaces = self.base / "spaces.json"
        tree = self.base / "tree.json"
        spaces.write_text(json.dumps([{"name": "2", "num": 2, "id": 22, "focused": True,
                                       "layout": "splith"}]), encoding="utf-8")
        tree.write_text(json.dumps(SWAY_TREE), encoding="utf-8")
        self.fake("swaymsg", '''echo "$@" >> "$CALL_LOG"
if [ "$1" = "-t" ] && [ "$2" = "get_workspaces" ]; then cat "%s"; exit 0; fi
if [ "$1" = "-t" ] && [ "$2" = "get_tree" ]; then cat "%s"; exit 0; fi
exit 0''' % (spaces, tree))
        env = dict(self.env, SWAYSOCK="/run/sway.sock", XDG_STATE_HOME=str(self.base / "state"))
        current = subprocess.run([str(PLATFORM / "workspace-mode"), "current"], capture_output=True, text=True, env=env)
        self.assertEqual(current.stdout.strip(), "dwindle")
        cycled = subprocess.run([str(PLATFORM / "workspace-mode"), "cycle"], capture_output=True, text=True, env=env)
        self.assertEqual(cycled.stdout.strip(), "floating")
        log = self.log.read_text()
        self.assertIn("[con_id=10] floating enable", log)
        self.assertIn("[con_id=11] floating enable", log)

        config = self.base / "config2"
        (config / "auspex").mkdir(parents=True)
        (config / "auspex" / "features.json").write_text(json.dumps({"installed": {
            "focusFollowsMouse": True, "mouseAcceleration": True, "scrollSpeed": True}}), encoding="utf-8")
        env2 = dict(env, XDG_CONFIG_HOME=str(config))
        status = subprocess.run([str(PLATFORM / "input"), "sync"], capture_output=True, text=True, env=env2)
        self.assertEqual(status.returncode, 0, status.stderr)
        calls = self.log.read_text()
        self.assertIn("focus_follows_mouse yes", calls)
        self.assertIn("input type:mouse accel_profile adaptive", calls)
        self.assertIn("input type:mouse scroll_factor 1.25", calls)

    def test_niri_windows_list_focus_and_layout_guard(self):
        self.fake("niri", '''if [ "$1" = "msg" ] && [ "$2" = "-j" ] && [ "$3" = "windows" ]; then
printf '[{"id":7,"pid":99,"app_id":"zen","title":"Page","workspace_id":1,"is_floating":false,"is_focused":true,"is_fullscreen":false}]'
else
echo "$@" >> "$CALL_LOG"; fi''')
        env = dict(self.env, NIRI_SOCKET="/run/niri.sock")
        data = self.run_tool("windows", "list", env=env)
        self.assertEqual(data["windows"][0]["address"], "niri:7")
        self.assertTrue(data["windows"][0]["active"])
        focused = self.run_tool("windows", "focus", "niri:7", env=env)
        self.assertTrue(focused["ok"])
        self.assertIn("action focus-window --id 7", self.log.read_text())
        guard = self.run_tool("windows", "layout", "snap", "left", env=env)
        self.assertFalse(guard["ok"])
        self.assertIn("niri", guard["error"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
