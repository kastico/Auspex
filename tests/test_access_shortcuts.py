#!/usr/bin/env python3
# Contract tests for platform/access, platform/shortcuts and platform/tray-icon.
# Run: python3 tests/test_access_shortcuts.py
import json
import os
import stat
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORM = ROOT / "platform"


class AccessTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        os.symlink(sys.executable, self.bin / "python3")
        self.env = dict(
            os.environ,
            PATH=str(self.bin),
            HYPRLAND_INSTANCE_SIGNATURE="test",
            WAYLAND_DISPLAY="wayland-test",
            XDG_CONFIG_HOME=str(self.base / "config"),
        )

    def tearDown(self):
        self.tmp.cleanup()

    def fake(self, name):
        path = self.bin / name
        path.write_text("#!/bin/sh\nexit 0\n", encoding="utf-8")
        path.chmod(path.stat().st_mode | stat.S_IEXEC)

    def test_report_flags_missing_capability_for_installed_feature(self):
        for tool in ("wl-paste", "wl-copy", "grim", "slurp", "hyprctl"):
            self.fake(tool)
        features = self.base / "config" / "auspex" / "features.json"
        features.parent.mkdir(parents=True, exist_ok=True)
        features.write_text(json.dumps({"installed": {"screenOCR": True, "clipboardHistory": True}}),
                            encoding="utf-8")
        result = subprocess.run([str(PLATFORM / "access"), "report"],
                                capture_output=True, text=True, env=self.env, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        data = json.loads(result.stdout)
        caps = {cap["id"]: cap for cap in data["capabilities"]}
        self.assertTrue(caps["clipboard"]["available"])
        self.assertTrue(caps["compositor-control"]["available"])
        self.assertFalse(caps["ocr-text"]["available"])
        fix = caps["ocr-text"]["fix"]
        self.assertIn("tesseract", fix)
        self.assertTrue(any(pm in fix for pm in ("pacman", "apt", "dnf")), fix)
        needed = {item["id"]: item for item in data["features"]}
        self.assertIn("screenOCR", needed)
        self.assertIn("ocr-text", [cap["id"] for cap in needed["screenOCR"]["capabilities"]])
        self.assertIn("ocr-text", data["missing"])
        missing_by_feature = {item["id"]: item["missing"] for item in data["allFeatures"]}
        self.assertIn("Text OCR", missing_by_feature["screenOCR"])


class ShortcutsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        hypr = self.bin / "hyprctl"
        hypr.write_text('#!/bin/sh\necho "$@" >> "$HYPR_LOG"\necho ok\n', encoding="utf-8")
        hypr.chmod(hypr.stat().st_mode | stat.S_IEXEC)
        self.log = self.base / "hypr.log"
        self.config = self.base / "config"
        self.env = dict(
            os.environ,
            PATH=str(self.bin) + os.pathsep + os.environ.get("PATH", ""),
            HYPR_LOG=str(self.log),
            HYPRLAND_INSTANCE_SIGNATURE="test",
            XDG_CONFIG_HOME=str(self.config),
        )

    def tearDown(self):
        self.tmp.cleanup()

    def shortcuts(self, *args):
        result = subprocess.run([str(PLATFORM / "shortcuts"), *args],
                                capture_output=True, text=True, env=self.env, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_set_binding_writes_lua_and_applies_live(self):
        data = self.shortcuts("set", "island", "SUPER + SHIFT + I")
        action = next(item for item in data["actions"] if item["id"] == "island")
        self.assertEqual(action["binding"], "SUPER + SHIFT + I")
        lua = (self.config / "auspex" / "hyprland-binds.lua").read_text(encoding="utf-8")
        self.assertIn('hl.bind("SUPER + SHIFT + I", hl.dsp.exec_cmd("auspex ipc call auspex toggle"), '
                      '{ description = "Auspex: Toggle Island" })', lua)
        log = self.log.read_text(encoding="utf-8")
        self.assertIn("eval hl.bind(", log)
        self.assertIn("hl.dsp.window.drag()", lua)
        off = self.shortcuts("mouse-drag", "off")
        self.assertFalse(off["mouseDrag"])
        self.assertNotIn("hl.dsp.window.drag()", (self.config / "auspex" / "hyprland-binds.lua").read_text())
        on = self.shortcuts("mouse-drag", "on")
        self.assertTrue(on["mouseDrag"])

    def test_autostart_toggles_desktop_file_and_lua_line(self):
        data = self.shortcuts("autostart", "on")
        self.assertTrue(data["autostart"])
        desktop = self.config / "autostart" / "auspex.desktop"
        self.assertTrue(desktop.exists())
        self.assertIn("Exec=auspex", desktop.read_text(encoding="utf-8"))
        lua = (self.config / "auspex" / "hyprland-binds.lua").read_text(encoding="utf-8")
        self.assertIn('hl.exec_cmd("auspex")', lua)
        data = self.shortcuts("autostart", "off")
        self.assertFalse(data["autostart"])
        self.assertFalse(desktop.exists())
        lua = (self.config / "auspex" / "hyprland-binds.lua").read_text(encoding="utf-8")
        self.assertNotIn('hl.exec_cmd("auspex")', lua)

    def test_included_detection_in_hyprland_config(self):
        config = self.config / "hypr"
        config.mkdir(parents=True)
        (config / "hyprland.lua").write_text(
            'dofile(os.getenv("HOME") .. "/.config/auspex/hyprland-binds.lua")\n', encoding="utf-8")
        data = self.shortcuts("list")
        self.assertTrue(data["included"])

    def test_invalid_binding_rejected(self):
        result = subprocess.run([str(PLATFORM / "shortcuts"), "set", "island", "SUPER + ;rm"],
                                capture_output=True, text=True, env=self.env, timeout=20)
        self.assertNotEqual(result.returncode, 0)


class TrayTest(unittest.TestCase):
    def test_status_reports_watcher_bool(self):
        result = subprocess.run([str(PLATFORM / "tray-icon"), "status"],
                                capture_output=True, text=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        data = json.loads(result.stdout)
        self.assertIsInstance(data["watcher"], bool)


if __name__ == "__main__":
    unittest.main()
