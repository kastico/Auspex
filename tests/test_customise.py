#!/usr/bin/env python3
# Contract tests for platform/quick and platform/radial.
# Run: python3 tests/test_customise.py
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORM = ROOT / "platform"


class CustomiseTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.env = dict(os.environ, XDG_CONFIG_HOME=self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def run_tool(self, name, *args):
        result = subprocess.run([str(PLATFORM / name), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_quick_favourites_toggle_and_reorder(self):
        self.assertEqual(self.run_tool("quick", "list")["favourites"], [])
        self.run_tool("quick", "toggle", "capture")
        self.run_tool("quick", "toggle", "timer")
        data = self.run_tool("quick", "list")
        self.assertEqual(data["favourites"], ["capture", "timer"])
        moved = self.run_tool("quick", "move", "timer", "up")
        self.assertEqual(moved["favourites"], ["timer", "capture"])
        removed = self.run_tool("quick", "toggle", "capture")
        self.assertEqual(removed["favourites"], ["timer"])

    def test_radial_order_toggle_reset(self):
        defaults = self.run_tool("radial", "list")["items"]
        self.assertIn("island", defaults)
        off = self.run_tool("radial", "toggle", "lock")
        self.assertNotIn("lock", off["items"])
        moved = self.run_tool("radial", "move", "island", "up")
        self.assertEqual(moved["items"][-2], "island")
        reset = self.run_tool("radial", "reset")
        self.assertEqual(reset["items"], defaults)
        unknown = self.run_tool("radial", "toggle", "nope")
        self.assertFalse(unknown["ok"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
