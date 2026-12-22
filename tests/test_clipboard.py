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
if [ "$1" = "--list-types" ] && [ -n "$FAKE_TYPES" ] && [ -f "$FAKE_TYPES" ]; then
  cat "$FAKE_TYPES"; exit 0
fi
if [ "$1" = "-t" ] && [ -n "$FAKE_TYPE_DATA" ] && [ -f "$FAKE_TYPE_DATA" ]; then
  cat "$FAKE_TYPE_DATA"; exit 0
fi
if [ -f "$FAKE_CLIP" ]; then cat "$FAKE_CLIP"; exit 0; fi
exit 1
"""

FAKE_WL_COPY = """#!/bin/sh
if [ "$1" = "--type" ]; then
  printf "%s" "$2" > "$FAKE_MIME_TYPE"
  cat > "$FAKE_MIME_DATA"
  exit 0
fi
if [ "$1" = "--clear" ]; then : > "$FAKE_CLIP"; exit 0; fi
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
            FAKE_MIME_TYPE=str(base / "mime-type.txt"),
            FAKE_MIME_DATA=str(base / "mime-data.bin"),
        )
        self.bin_dir = bin_dir
        self.base = base

    def set_types(self, types):
        path = self.base / "types.txt"
        path.write_text("\n".join(types) + "\n", encoding="utf-8")
        self.env["FAKE_TYPES"] = str(path)

    def set_type_data(self, data):
        path = self.base / "type-data"
        if isinstance(data, bytes):
            path.write_bytes(data)
        else:
            path.write_text(data, encoding="utf-8")
        self.env["FAKE_TYPE_DATA"] = str(path)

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

    def test_plain_reports_ok_and_restores_rich(self):
        self.set_features({"clipboardHistory": True, "urlCleaner": False})
        self.set_clip("plain text")
        data = self.run_clip("plain")
        self.assertTrue(data["ok"])
        self.assertEqual(self.clip_text(), "plain text")

        self.set_types(["text/html", "text/plain"])
        self.set_type_data("<b>rich</b>")
        backed = self.run_clip("plain")
        self.assertTrue(backed["backed"])
        self.assertTrue(backed["backup"])
        restored = self.run_clip("restore")
        self.assertTrue(restored["ok"])
        self.assertEqual(restored["restored"], "text/html")
        self.assertEqual((self.base / "mime-type.txt").read_text(), "text/html")
        self.assertEqual((self.base / "mime-data.bin").read_text(), "<b>rich</b>")
        self.assertFalse(self.run_clip("list")["backup"])

    def test_image_and_file_history_and_copy(self):
        self.set_features({"clipboardHistory": True, "urlCleaner": False})
        png = b"\x89PNG\r\n\x1a\n" + b"fakepngdata"
        self.set_types(["image/png"])
        self.set_type_data(png)
        data = self.run_clip("ingest")
        entry = data["entries"][0]
        self.assertEqual(entry["kind"], "image")
        self.assertTrue(Path(entry["file"]).is_file())
        self.assertEqual(Path(entry["file"]).read_bytes(), png)
        self.run_clip("copy", entry["id"])
        self.assertEqual((self.base / "mime-type.txt").read_text(), "image/png")
        self.assertEqual((self.base / "mime-data.bin").read_bytes(), png)

        self.set_types(["text/uri-list", "text/plain"])
        self.set_type_data("file:///tmp/my%20file.txt\r\n")
        data = self.run_clip("ingest")
        filed = data["entries"][0]
        self.assertEqual(filed["kind"], "file")
        self.assertEqual(filed["files"], ["/tmp/my file.txt"])
        self.run_clip("copy", filed["id"])
        self.assertEqual((self.base / "mime-type.txt").read_text(), "text/uri-list")
        self.assertIn("file:///tmp/my%20file.txt", (self.base / "mime-data.bin").read_text())

        self.set_types([])
        self.set_clip("text after")

    def test_settings_ignored_apps_retention_and_auto_clear(self):
        self.set_features({"clipboardHistory": True, "urlCleaner": False})
        result = subprocess.run([str(CLIPBOARD), "config", "set", "ignoredApps", "firefox, zen"],
                                capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        cfg = self.run_clip("config", "get")["config"]
        self.assertEqual(cfg["ignoredApps"], ["firefox", "zen"])
        self.assertEqual(cfg["retentionDays"], 0)

        hypr = self.bin_dir / "hyprctl"
        hypr.write_text('#!/bin/sh\nprintf \'{"class":"zen"}\'\n', encoding="utf-8")
        hypr.chmod(hypr.stat().st_mode | stat.S_IEXEC)
        self.set_clip("hidden from history")
        data = self.run_clip("ingest")
        self.assertEqual(data["entries"], [])

        hypr.write_text('#!/bin/sh\nprintf \'{"class":"ghostty"}\'\n', encoding="utf-8")
        hypr.chmod(hypr.stat().st_mode | stat.S_IEXEC)
        self.set_clip("kept entry")
        data = self.run_clip("ingest")
        self.assertEqual(data["entries"][0]["text"], "kept entry")
        self.assertEqual(data["entries"][0]["app"], "ghostty")

        self.run_clip("config", "set", "autoClearMinutes", "5")
        self.run_clip("config", "set", "retentionDays", "1")
        state_path = self.base / "config" / "auspex" / "clipboard.json"
        state = json.loads(state_path.read_text(encoding="utf-8"))
        state["entries"][0]["at"] = 0
        state_path.write_text(json.dumps(state), encoding="utf-8")
        self.run_clip("prune")
        self.assertEqual(self.run_clip("list")["entries"], [])

        self.set_clip("lock this")
        self.run_clip("ingest")
        self.set_clip("mostly old")
        self.run_clip("ingest")
        state = json.loads(state_path.read_text(encoding="utf-8"))
        for entry in state["entries"]:
            entry["at"] = __import__("time").time() - 600
        state_path.write_text(json.dumps(state), encoding="utf-8")
        self.run_clip("config", "set", "retentionDays", "0")
        cleared = self.run_clip("auto-clear", "timer")
        self.assertEqual(cleared["cleared"], 2)
        self.assertEqual(cleared["entries"], [])

        self.set_clip("on lock")
        self.run_clip("ingest")
        cleared = self.run_clip("auto-clear", "lock")
        self.assertEqual(cleared["entries"], [])
        self.assertEqual(self.clip_text(), "")

        bad = subprocess.run([str(CLIPBOARD), "config", "set", "nope", "1"],
                             capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad.returncode, 0)

    def test_url_cleaner_custom_params_and_manual_mode(self):
        self.set_features({"clipboardHistory": True, "urlCleaner": True})
        self.run_clip("config", "set", "trackingParams", "utm_source,myref")
        self.set_clip("https://example.com/a?utm_source=x&myref=1&keep=2&fbclid=3")
        data = self.run_clip("ingest")
        self.assertEqual(self.clip_text(), "https://example.com/a?keep=2&fbclid=3")
        self.assertEqual(data["entries"][0]["text"], "https://example.com/a?keep=2&fbclid=3")

        self.run_clip("config", "set", "urlCleanerAuto", "off")
        self.set_clip("https://example.com/b?utm_source=x")
        self.run_clip("ingest")
        self.assertEqual(self.clip_text(), "https://example.com/b?utm_source=x")
        self.run_clip("clean")
        self.assertEqual(self.clip_text(), "https://example.com/b")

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
