#!/usr/bin/env python3
# Contract test for platform/monitor and platform/watch.
# Run: python3 tests/test_monitor.py
import json
import os
import stat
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
        self.assertIsInstance(data["cpu"]["corePercent"], list)
        self.assertIn("ioReadBps", data["disk"][0])

    def test_history_section_and_energy(self):
        data = self.run_monitor("cpu,memory,network,history,energy")
        self.assertIn("history", data)
        for key in ("cpu", "memory", "netRx", "netTx"):
            self.assertIsInstance(data["history"][key], list)
        self.assertIsInstance(data["energy"]["apps"], list)

    def test_config_round_trip_and_validation(self):
        with tempfile.TemporaryDirectory() as tmp:
            env = dict(os.environ, XDG_CONFIG_HOME=tmp)
            def run(*args):
                result = subprocess.run([str(MONITOR), *args], capture_output=True, text=True, env=env)
                return result
            defaults = json.loads(run("config", "get").stdout)
            self.assertEqual(defaults["cpuPercent"], 90)
            self.assertEqual(defaults["pillReadout"], "off")
            changed = json.loads(run("config", "set", "cpuPercent", "80").stdout)
            self.assertEqual(changed["cpuPercent"], 80)
            enabled = json.loads(run("config", "set", "enabled", "cpu,memory").stdout)
            self.assertEqual(enabled["enabled"], ["cpu", "memory"])
            readout = json.loads(run("config", "set", "pillReadout", "cpu").stdout)
            self.assertEqual(readout["pillReadout"], "cpu")
            self.assertNotEqual(run("config", "set", "pillReadout", "nope").returncode, 0)
            self.assertNotEqual(run("config", "set", "unknown", "1").returncode, 0)

    def test_speedtest_with_fake_curl(self):
        with tempfile.TemporaryDirectory() as tmp:
            bin_dir = Path(tmp) / "bin"
            bin_dir.mkdir()
            curl = bin_dir / "curl"
            curl.write_text("#!/bin/sh\nprintf '12500000'\n", encoding="utf-8")
            curl.chmod(curl.stat().st_mode | stat.S_IEXEC)
            env = dict(os.environ, PATH=str(bin_dir) + os.pathsep + os.environ.get("PATH", ""))
            result = subprocess.run([str(MONITOR), "speedtest"], capture_output=True, text=True, env=env)
            self.assertEqual(result.returncode, 0, result.stderr)
            data = json.loads(result.stdout)
            self.assertTrue(data["ok"])
            self.assertEqual(data["mbps"], 100.0)


class WatchTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        bin_dir = self.base / "bin"
        bin_dir.mkdir()
        self.bin = bin_dir
        self.env = dict(os.environ, XDG_CONFIG_HOME=self.tmp.name,
                        PATH=str(bin_dir) + os.pathsep + os.environ.get("PATH", ""))

    def tearDown(self):
        self.tmp.cleanup()

    def fake(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body, encoding="utf-8")
        path.chmod(path.stat().st_mode | stat.S_IEXEC)

    def run_watch(self, *args, env=None):
        result = subprocess.run([str(WATCH), *args], capture_output=True, text=True, env=env or self.env)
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

    def test_set_window_config_and_history(self):
        self.fake("hyprctl", '''case "$1" in
  clients) printf '[{"address":"0x1","class":"zen","title":"Page","at":[100,120],"size":[800,600]}]' ;;
  activewindow) printf '{"address":"0x1","class":"zen","title":"Page","at":[100,120],"size":[800,600]}' ;;
esac''')
        data = self.run_watch("set-window")
        self.assertEqual(data["geometry"], "100,120 800x600")
        data = self.run_watch("set-window", "zen")
        self.assertTrue(data.get("ok"))
        changed = self.run_watch("config", "set", "intervalMs", "1500")
        self.assertEqual(changed["intervalMs"], 1500)
        off = self.run_watch("config", "set", "notify", "off")
        self.assertFalse(off["notify"])
        bad = subprocess.run([str(WATCH), "config", "set", "intervalMs", "10"],
                             capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad.returncode, 0)
        self.fake("grim", '''if [ -f "$GATE" ]; then printf changed; exit 0; fi
if [ -f "$FIRST" ]; then printf changed; exit 0; fi
: > "$FIRST"; printf first''')
        gate = self.base / "gate"
        first = self.base / "first"
        env = dict(self.env, GATE=str(gate), FIRST=str(first))
        self.run_watch("set", "0,0 100x100", env=env)
        first_check = json.loads(subprocess.run([str(WATCH), "check"], capture_output=True, text=True, env=env).stdout)
        self.assertFalse(first_check["changed"])
        gate.write_text("1", encoding="utf-8")
        second = json.loads(subprocess.run([str(WATCH), "check"], capture_output=True, text=True, env=env).stdout)
        self.assertTrue(second["changed"])
        self.assertEqual(second["history"][-1]["kind"], "change")


if __name__ == "__main__":
    unittest.main()
