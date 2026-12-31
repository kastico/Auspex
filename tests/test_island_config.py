#!/usr/bin/env python3
# Contract test for platform/island-config layout, theme and tile keys.
# Run: python3 tests/test_island_config.py
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "platform" / "island-config"


class IslandConfigTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.env = dict(os.environ, XDG_CONFIG_HOME=self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def run_cfg(self, *args):
        result = subprocess.run([str(CONFIG), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_layout_keys_validation_and_lists(self):
        data = self.run_cfg("set", "width", "600")
        self.assertEqual(data["width"], 600)
        data = self.run_cfg("set", "cornerRadius", "999")
        self.assertEqual(data["cornerRadius"], 40)
        data = self.run_cfg("set", "tileLayout", "list")
        self.assertEqual(data["tileLayout"], "list")
        data = self.run_cfg("set", "badgeStyle", "gradient")
        self.assertEqual(data["badgeStyle"], "gradient")
        bad_style = subprocess.run([str(CONFIG), "set", "badgeStyle", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad_style.returncode, 0)
        data = self.run_cfg("set", "agentsLayout", "grid")
        self.assertEqual(data["agentsLayout"], "grid")
        data = self.run_cfg("set", "agentsLayout", "compact")
        self.assertEqual(data["agentsLayout"], "compact")
        bad_layout = subprocess.run([str(CONFIG), "set", "agentsLayout", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad_layout.returncode, 0)
        data = self.run_cfg("set", "compactShape", "notch")
        self.assertEqual(data["compactShape"], "notch")
        bad_shape = subprocess.run([str(CONFIG), "set", "compactShape", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad_shape.returncode, 0)
        data = self.run_cfg("set", "musicVisual", "oscilloscope")
        self.assertEqual(data["musicVisual"], "oscilloscope")
        data = self.run_cfg("set", "musicVisual", "round-scope")
        self.assertEqual(data["musicVisual"], "round-scope")
        bad_visual = subprocess.run([str(CONFIG), "set", "musicVisual", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad_visual.returncode, 0)
        bad = subprocess.run([str(CONFIG), "set", "tileLayout", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad.returncode, 0)
        data = self.run_cfg("set", "tileOrder", "music, mixer,agents")
        self.assertEqual(data["tileOrder"], ["music", "mixer", "agents"])
        data = self.run_cfg("set", "hiddenTiles", "ports,cleaner")
        self.assertEqual(data["hiddenTiles"], ["ports", "cleaner"])
        data = self.run_cfg("set", "favorites", "calendar,music,calendar")
        self.assertEqual(data["favorites"], ["calendar", "music"])
        data = self.run_cfg("set", "translucent", "off")
        self.assertFalse(data["translucent"])
        data = self.run_cfg("set", "showOutline", "false")
        self.assertFalse(data["showOutline"])
        data = self.run_cfg("set", "openMode", "click")
        self.assertEqual(data["openMode"], "click")
        bad_mode = subprocess.run([str(CONFIG), "set", "openMode", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad_mode.returncode, 0)
        data = self.run_cfg("set", "attachTop", "off")
        self.assertFalse(data["attachTop"])
        data = self.run_cfg("set", "leftTopPage", "tools")
        self.assertEqual(data["leftTopPage"], "tools")
        data = self.run_cfg("set", "leftBottomPage", "caffeine")
        self.assertEqual(data["leftBottomPage"], "caffeine")
        bad_page = subprocess.run([str(CONFIG), "set", "leftTopPage", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad_page.returncode, 0)

    def test_size_presets(self):
        data = self.run_cfg("preset", "compact")
        self.assertEqual(data["width"], 480)
        self.assertEqual(data["maxHeight"], 560)
        self.assertEqual(data["cornerRadius"], 22)
        self.assertEqual(data["tileColumns"], 4)
        data = self.run_cfg("preset", "spacious")
        self.assertEqual(data["width"], 540)
        self.assertEqual(data["tileColumns"], 5)
        bad = subprocess.run([str(CONFIG), "preset", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad.returncode, 0)

    def test_theme_presets_write_accent_colors(self):
        data = self.run_cfg("theme", "orange")
        self.assertEqual(data["width"], 540)
        tokens = json.loads((Path(self.tmp.name) / "auspex" / "tokens.json").read_text())
        self.assertEqual(tokens["colors"]["accent"], "#ff9f0a")
        self.assertTrue(tokens["colors"]["selectedFill"].endswith("ff9f0a"))
        self.assertEqual(tokens["island"]["theme"], "orange")
        bad = subprocess.run([str(CONFIG), "theme", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad.returncode, 0)


if __name__ == "__main__":
    unittest.main(verbosity=2)
