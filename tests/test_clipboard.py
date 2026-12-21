#!/usr/bin/env python3
# Contract test for platform/clipboard and platform/shelf with fake wl tools.
# Run: python3 tests/test_clipboard.py
import json
import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CLIPBOARD = ROOT / "platform" / "clipboard"
SHELF = ROOT / "platform" / "shelf"

FAKE_WL_PASTE = """#!/bin/sh
if [ -f "$FAKE_CLIP" ]; then cat "$FAKE_CLIP"; exit 0; fi
exit 1
"""

FAKE_WL_COPY = """#!/bin/sh
cat > "$FAKE_CLIP"
"""


class ClipboardTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        base = Path(self.tmp.name)
        bin_dir = base / "bin"
        bin_dir.mkdir()
        paste = bin_dir / "wl-paste"
        copy = bin_dir / "wl-copy"
        paste.write_text(FAKE_WL_PASTE, encoding="utf-8")
        copy.write_text(FAKE_WL_COPY, encoding="utf-8")
        for path in (paste, copy):
            path.chmod(path.stat().st_mode | stat.S_IEXEC)
        self.clip = base / "clipboard.txt"
        self.config = base / "config"
        self.features = self.config / "auspex" / "features.json"
        self.env = dict(
            os.environ,
            XDG_CONFIG_HOME=str(self.config),
            PATH=str(bin_dir) + os.pathsep + os.environ.get("PATH", ""),
            FAKE_CLIP=str(self.clip),
        )

    def tearDown(self):
        self.tmp.cleanup()

    def set_features(self, installed):
        self.features.parent.mkdir(parents=True, exist_ok=True)
        self.features.write_text(json.dumps({"installed": installed}), encoding="utf-8")

    def set_clip(self, text):
        self.clip.write_text(text, encoding="utf-8")

    def clip_text(self):
        return self.clip.read_text(encoding="utf-8")

    def run_clip(self, *args):
        result = subprocess.run([str(CLIPBOARD), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_ingest_records_and_dedupes(self):
        self.set_features({"clipboardHistory": True, "urlCleaner": False})
        self.set_clip("hello")
        data = self.run_clip("ingest")
        self.assertEqual([e["text"] for e in data["entries"]], ["hello"])
        self.set_clip("hello")
        data = self.run_clip("ingest")
        self.assertEqual(len(data["entries"]), 1)
        self.set_clip("second")
        data = self.run_clip("ingest")
        self.assertEqual([e["text"] for e in data["entries"]], ["second", "hello"])

    def test_url_cleaner_cleans_clipboard_when_installed(self):
        self.set_features({"clipboardHistory": True, "urlCleaner": True})
        self.set_clip("https://example.com/page?utm_source=x&id=2")
        data = self.run_clip("ingest")
        self.assertEqual(self.clip_text(), "https://example.com/page?id=2")
        self.assertEqual(data["entries"][0]["text"], "https://example.com/page?id=2")
        self.set_clip("https://youtu.be/abc?si=tracking")
        data = self.run_clip("ingest")
        self.assertEqual(self.clip_text(), "https://youtu.be/abc")

    def test_clean_only_leaves_history_alone(self):
        self.set_features({"clipboardHistory": False, "urlCleaner": True})
        self.set_clip("https://example.com/a?utm_medium=mail")
        data = self.run_clip("ingest", "clean-only")
        self.assertEqual(self.clip_text(), "https://example.com/a")
        self.assertEqual(data["entries"], [])

    def test_pin_clear_and_delete(self):
        self.set_features({"clipboardHistory": True, "urlCleaner": False})
        self.set_clip("keep me")
        first = self.run_clip("ingest")["entries"][0]
        self.set_clip("drop me")
        data = self.run_clip("ingest")
        self.run_clip("pin", first["id"])
        data = self.run_clip("clear")
        self.assertEqual([e["text"] for e in data["entries"]], ["keep me"])
        other = data["entries"][0]["id"]
        data = self.run_clip("delete", other)
        self.assertEqual(data["entries"], [])

    def test_plain_reports_ok(self):
        self.set_features({"clipboardHistory": True, "urlCleaner": False})
        self.set_clip("plain text")
        data = self.run_clip("plain")
        self.assertTrue(data["ok"])
        self.assertEqual(self.clip_text(), "plain text")

    def test_shelf_add_classifies_and_removes(self):
        config = self.config
        env = dict(os.environ, XDG_CONFIG_HOME=str(config), FAKE_CLIP=str(self.clip))
        state = os.environ.get("PATH", "")
        env["PATH"] = state

        def shelf(*args):
            result = subprocess.run([str(SHELF), *args], capture_output=True, text=True, env=env)
            self.assertEqual(result.returncode, 0, result.stderr)
            return json.loads(result.stdout)

        parked = Path(self.tmp.name) / "report.pdf"
        parked.write_text("x", encoding="utf-8")
        shelf("add", str(parked))
        shelf("add", "https://example.com/page")
        shelf("add", "some idea")
        items = shelf("list")["items"]
        self.assertEqual([item["kind"] for item in items], ["text", "link", "file"])
        self.assertEqual(items[2]["name"], "report.pdf")
        removed = shelf("remove", items[0]["id"])["items"]
        self.assertEqual(len(removed), 2)
        self.assertEqual(shelf("clear")["items"], [])


if __name__ == "__main__":
    unittest.main()
