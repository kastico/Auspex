#!/usr/bin/env python3
# Contract test for platform/scratchpad. Run: python3 tests/test_scratchpad.py
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRATCH = ROOT / "platform" / "scratchpad"


class ScratchpadTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.config = self.base / "config"
        (self.config / "auspex").mkdir(parents=True)
        (self.config / "auspex" / "scratchpad.md").write_text("# Legacy\n\nhello\n", encoding="utf-8")
        self.env = dict(os.environ, XDG_CONFIG_HOME=str(self.config))

    def tearDown(self):
        self.tmp.cleanup()

    def run_pad(self, *args):
        result = subprocess.run([str(SCRATCH), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_migrates_legacy_and_lists(self):
        data = self.run_pad("list")
        self.assertEqual(data["current"], "main")
        self.assertEqual(data["notes"][0]["title"], "Legacy")
        self.assertTrue(Path(data["notes"][0]["path"]).is_file())

    def test_create_select_export_delete(self):
        self.run_pad("list")
        created = self.run_pad("create", "Ideas")
        new_id = created["current"]
        self.assertNotEqual(new_id, "main")
        self.assertEqual(len(created["notes"]), 2)
        note = next(n for n in created["notes"] if n["id"] == new_id)
        self.assertEqual(note["title"], "Ideas")
        dest = self.base / "exported.md"
        exported = self.run_pad("export", new_id, str(dest))
        self.assertTrue(exported["ok"])
        self.assertIn("# Ideas", dest.read_text(encoding="utf-8"))
        selected = self.run_pad("select", "main")
        self.assertEqual(selected["current"], "main")
        deleted = self.run_pad("delete", new_id)
        self.assertNotIn(new_id, [n["id"] for n in deleted["notes"]])
        missing = self.run_pad("select", "../etc")
        self.assertFalse(missing["ok"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
