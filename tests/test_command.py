#!/usr/bin/env python3
# Contract tests for platform/search, platform/scripts and platform/fx.
# Run: python3 tests/test_command.py
import json
import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORM = ROOT / "platform"


class CommandTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.home = self.base / "home"
        self.home.mkdir()
        (self.home / "notes").mkdir()
        (self.home / "notes" / "roadmap.md").write_text("x", encoding="utf-8")
        self.env = dict(os.environ, HOME=str(self.home), XDG_CONFIG_HOME=str(self.base / "config"),
                        XDG_CACHE_HOME=str(self.base / "cache"),
                        PATH=str(self.bin) + os.pathsep + os.environ.get("PATH", ""))

    def tearDown(self):
        self.tmp.cleanup()

    def fake(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body, encoding="utf-8")
        path.chmod(path.stat().st_mode | stat.S_IEXEC)

    def run_tool(self, name, *args):
        result = subprocess.run([str(PLATFORM / name), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_search_files_and_windows(self):
        self.fake("fd", 'shift; echo "$HOME/notes/roadmap.md"')
        data = self.run_tool("search", "files", "road")
        self.assertEqual(data["results"][0]["name"], "roadmap.md")
        self.assertEqual(data["results"][0]["kind"], "file")
        self.fake("hyprctl", '''case "$1" in
  clients) printf '[{"address":"0x1","pid":123,"class":"zen","title":"Roadmap - Zen","workspace":{"id":2}}]' ;;
  activewindow) printf '{}' ;;
  monitors) printf '[]' ;;
esac''')
        windows = self.run_tool("search", "windows", "roadmap")
        self.assertEqual(len(windows["results"]), 1)
        self.assertEqual(windows["results"][0]["address"], "0x1")

    def test_scripts_list_and_run(self):
        scripts_dir = self.base / "config" / "auspex" / "scripts"
        scripts_dir.mkdir(parents=True)
        marker = self.base / "ran.txt"
        script = scripts_dir / "hello.sh"
        script.write_text("#!/bin/sh\necho ok > %s\n" % marker, encoding="utf-8")
        script.chmod(script.stat().st_mode | stat.S_IEXEC)
        listed = self.run_tool("scripts", "list")
        self.assertEqual([s["name"] for s in listed["scripts"]], ["hello.sh"])
        ran = self.run_tool("scripts", "run", "hello.sh")
        self.assertTrue(ran["ok"])
        import time
        deadline = time.time() + 3
        while time.time() < deadline and not marker.exists():
            time.sleep(0.05)
        self.assertTrue(marker.exists())
        missing = self.run_tool("scripts", "run", "nope.sh")
        self.assertFalse(missing["ok"])

    def test_fx_rate_with_fake_curl_and_cache(self):
        log = self.base / "curl.log"
        self.fake("curl", 'printf "%s\\n" "$*" >> "$CURL_LOG"; printf \'{"rates":{"EUR":0.92}}\'')
        env = dict(self.env, CURL_LOG=str(log))
        result = subprocess.run([str(PLATFORM / "fx"), "usd", "eur"], capture_output=True, text=True, env=env)
        data = json.loads(result.stdout)
        self.assertTrue(data["ok"])
        self.assertEqual(data["rate"], 0.92)
        result = subprocess.run([str(PLATFORM / "fx"), "usd", "eur"], capture_output=True, text=True, env=env)
        self.assertTrue(json.loads(result.stdout)["ok"])
        self.assertEqual(len(log.read_text().splitlines()), 1)
        bad = subprocess.run([str(PLATFORM / "fx"), "usd", "xyz"], capture_output=True, text=True, env=env)
        self.assertFalse(json.loads(bad.stdout)["ok"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
