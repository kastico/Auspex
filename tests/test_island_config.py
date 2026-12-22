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
        bad = subprocess.run([str(CONFIG), "set", "tileLayout", "nope"], capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad.returncode, 0)
        data = self.run_cfg("set", "tileOrder", "music, mixer,agents")
        self.assertEqual(data["tileOrder"], ["music", "mixer", "agents"])
        data = self.run_cfg("set", "hiddenTiles", "ports,cleaner")
        self.assertEqual(data["hiddenTiles"], ["ports", "cleaner"])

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
