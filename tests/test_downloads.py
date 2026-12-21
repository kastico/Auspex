#!/usr/bin/env python3
# Contract test for platform/downloads. Run: python3 tests/test_downloads.py
import json
import os
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOWNLOADS = ROOT / "platform" / "downloads"


class DownloadsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        folder = Path(self.tmp.name)
        older = folder / "older.zip"
        newer = folder / "newer.iso"
        older.write_bytes(b"a" * 2048)
        newer.write_bytes(b"b" * 1024)
        os.utime(older, (time.time() - 7200, time.time() - 7200))
        (folder / "partial.crdownload").write_bytes(b"x")
        (folder / ".hidden").write_bytes(b"x")
        self.env = dict(os.environ, AUSPEX_DOWNLOADS_DIR=str(folder))

    def tearDown(self):
        self.tmp.cleanup()

    def test_lists_newest_first_and_skips_partial_files(self):
        result = subprocess.run([str(DOWNLOADS)], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        data = json.loads(result.stdout)
        names = [item["name"] for item in data["files"]]
        self.assertEqual(names, ["newer.iso", "older.zip"])
        self.assertEqual(data["files"][1]["size"], 2048)
        self.assertGreaterEqual(data["files"][1]["age"], 7000)


if __name__ == "__main__":
    unittest.main()
