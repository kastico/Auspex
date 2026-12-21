#!/usr/bin/env python3
# Contract test for platform/monitor and platform/watch.
# Run: python3 tests/test_monitor.py
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MONITOR = ROOT / "platform" / "monitor"
WATCH = ROOT / "platform" / "watch"


class MonitorTest(unittest.TestCase):
    def run_monitor(self, *args):
        result = subprocess.run([str(MONITOR), *args], capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_requested_sections_only(self):
        data = self.run_monitor("cpu,memory")
        self.assertEqual(sorted(data.keys()), ["cpu", "memory"])
        self.assertIsInstance(data["cpu"]["percent"], int)
        self.assertGreater(data["memory"]["totalMb"], 0)

    def test_all_sections_have_shapes(self):
        data = self.run_monitor()
        for key in ("cpu", "gpu", "memory", "network", "disk", "power", "devices", "fans"):
            self.assertIn(key, data)
        self.assertIsInstance(data["disk"], list)
        self.assertIsInstance(data["devices"]["count"], int)
        self.assertIsInstance(data["fans"], list)
        self.assertIn("present", data["power"])


class WatchTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.env = dict(os.environ, XDG_CONFIG_HOME=self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def run_watch(self, *args):
        result = subprocess.run([str(WATCH), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_set_match_clear_round_trip(self):
        self.assertEqual(self.run_watch("get")["geometry"], "")
        self.assertEqual(self.run_watch("set", "0,0 100x50")["geometry"], "0,0 100x50")
        self.assertEqual(self.run_watch("match", "waiting for")["match"], "waiting for")
        state = self.run_watch("get")
        self.assertEqual(state["geometry"], "0,0 100x50")
        self.assertEqual(state["match"], "waiting for")
        self.assertEqual(self.run_watch("clear")["geometry"], "")

    def test_check_without_region_is_quiet(self):
        data = self.run_watch("check")
        self.assertFalse(data["changed"])
        self.assertFalse(data["matched"])


if __name__ == "__main__":
    unittest.main()
