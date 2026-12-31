#!/usr/bin/env python3
# Contract test for platform/cover-colors. Run: python3 tests/test_colors.py
import json
import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
COLORS = ROOT / "platform" / "cover-colors"


class CoverColorsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        base = Path(self.tmp.name)
        self.bin = base / "bin"
        self.bin.mkdir()
        self.fake = self.bin / "ffmpeg"
        self.fake.write_text(
            "#!/usr/bin/env python3\n"
            "import os, sys\n"
            "sys.stdout.buffer.write(bytes.fromhex(os.environ['FAKE_FFMPEG_OUT']))\n",
            encoding="utf-8")
        self.fake.chmod(self.fake.stat().st_mode | stat.S_IEXEC)
        self.env = dict(os.environ, PATH=str(self.bin) + ":" + os.environ.get("PATH", ""))

    def tearDown(self):
        self.tmp.cleanup()

    def run_colors(self, url, raw_hex, env=None):
        env = dict(env or self.env, FAKE_FFMPEG_OUT=raw_hex)
        result = subprocess.run([str(COLORS), url], capture_output=True, text=True, env=env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_extracts_two_distinct_colors(self):
        # 24x24 image: mostly red with a blue block.
        red = "dc1e28" * (576 - 144)
        blue = "1e5adc" * 144
        data = self.run_colors("file:///tmp/cover.png", red + blue)
        self.assertTrue(data["ok"])
        self.assertNotEqual(data["primary"], data["secondary"])
        for key in ("primary", "secondary"):
            self.assertRegex(data[key], r"^#[0-9a-f]{6}$")
        r, g, b = (int(data["primary"][i:i + 2], 16) for i in (1, 3, 5))
        self.assertGreater(r, g)
        self.assertGreater(r, b)

    def test_dark_neutral_image_has_no_palette(self):
        data = self.run_colors("/tmp/black.png", "000000" * 576)
        self.assertFalse(data["ok"])

    def test_missing_ffmpeg_reports_not_ok(self):
        empty = Path(self.tmp.name) / "emptybin"
        empty.mkdir()
        python3 = Path("/usr/bin/python3")
        if not python3.exists():
            self.skipTest("python3 not in /usr/bin")
        (empty / "python3").symlink_to(python3)
        env = dict(self.env, PATH=str(empty))
        result = subprocess.run([str(COLORS), "/tmp/cover.png"], capture_output=True, text=True, env=env)
        self.assertEqual(result.returncode, 0)
        self.assertFalse(json.loads(result.stdout)["ok"])


if __name__ == "__main__":
    unittest.main()
