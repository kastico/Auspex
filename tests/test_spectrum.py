#!/usr/bin/env python3
# Contract test for shell/island/spectrum.js (the music visual maths).
# Run: python3 tests/test_spectrum.py  (skipped when node is not installed)
import shutil
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent


class SpectrumTest(unittest.TestCase):
    @unittest.skipUnless(shutil.which("node"), "node is not installed")
    def test_spectrum_helpers(self):
        result = subprocess.run(["node", str(ROOT / "spectrum_check.js")],
                                capture_output=True, text=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("checks passed", result.stdout)


if __name__ == "__main__":
    unittest.main()
