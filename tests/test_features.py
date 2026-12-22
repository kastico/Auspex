#!/usr/bin/env python3
# Contract test for platform/features. Run: python3 tests/test_features.py
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FEATURES = ROOT / "platform" / "features"


class FeaturesTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.env = dict(os.environ, XDG_CONFIG_HOME=self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def run_features(self, *args):
        return subprocess.run([str(FEATURES), *args], capture_output=True, text=True, env=self.env)

    def state(self):
        path = Path(self.tmp.name) / "auspex" / "features.json"
        return json.loads(path.read_text())

    def test_set_toggles_one_feature(self):
        self.assertEqual(self.run_features("set", "notchTimer", "off").returncode, 0)
        self.assertFalse(self.state()["installed"]["notchTimer"])
        self.assertEqual(self.run_features("set", "notchTimer", "on").returncode, 0)
        self.assertTrue(self.state()["installed"]["notchTimer"])

    def test_preset_installs_only_listed_features(self):
        self.assertEqual(self.run_features("preset", "essentials").returncode, 0)
        installed = self.state()["installed"]
        self.assertTrue(installed["island"])
        self.assertTrue(installed["notchAgents"])
        self.assertFalse(installed.get("commandBar", False))

    def test_all_toggles_recommended_features(self):
        self.assertEqual(self.run_features("all", "off").returncode, 0)
        self.assertFalse(any(self.state()["installed"].values()))
        self.assertEqual(self.run_features("all", "on").returncode, 0)
        catalog = json.loads((ROOT / "shell" / "features.json").read_text(encoding="utf-8"))
        installed = self.state()["installed"]
        for item in catalog["features"]:
            if item.get("default") is not False:
                self.assertTrue(installed.get(item["id"]), item["id"])
            else:
                self.assertFalse(installed.get(item["id"], False), item["id"])

    def test_unknown_feature_rejected(self):
        self.assertNotEqual(self.run_features("set", "nope", "on").returncode, 0)


if __name__ == "__main__":
    unittest.main()
