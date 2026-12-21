#!/usr/bin/env python3
# Contract tests for platform/uninstaller and platform/bluetooth-sleep.
# Run: python3 tests/test_extras.py
import json
import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORM = ROOT / "platform"


class ExtrasTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.env = dict(os.environ)
        self.env["PATH"] = str(self.bin) + os.pathsep + os.environ.get("PATH", "")
        self.env["XDG_CONFIG_HOME"] = str(self.base / "config")
        self.env["XDG_DATA_HOME"] = str(self.base / "data")
        self.env["XDG_CACHE_HOME"] = str(self.base / "cache")
        self.env["XDG_STATE_HOME"] = str(self.base / "state")

    def tearDown(self):
        self.tmp.cleanup()

    def fake(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body, encoding="utf-8")
        path.chmod(path.stat().st_mode | stat.S_IEXEC)

    def run_adapter(self, name, *args, env=None):
        result = subprocess.run([str(PLATFORM / name), *args], capture_output=True, text=True,
                                env=env or self.env, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_uninstaller_lists_and_removes_user_entry_with_leftovers(self):
        apps = self.base / "data" / "applications"
        apps.mkdir(parents=True)
        desktop = apps / "sample-app.desktop"
        desktop.write_text(
            "[Desktop Entry]\nType=Application\nName=Sample App\nExec=sample\n", encoding="utf-8")
        for folder in (self.base / "config" / "sample-app",
                       self.base / "cache" / "sample-app",
                       self.base / "state" / "sample-app"):
            folder.mkdir(parents=True)
            (folder / "junk").write_text("x", encoding="utf-8")
        self.fake("pacman", "exit 1")

        data = self.run_adapter("uninstaller", "list", "Sample")
        matches = [item for item in data["applications"] if item["id"] == "sample-app"]
        self.assertEqual(len(matches), 1)
        self.assertEqual(matches[0]["owner"], "user")
        self.assertEqual(matches[0]["name"], "Sample App")

        removed = self.run_adapter("uninstaller", "remove", str(desktop), "--clean")
        self.assertTrue(removed["ok"])
        self.assertEqual(removed["kind"], "entry")
        self.assertFalse(desktop.exists())
        for folder in (self.base / "config" / "sample-app",
                       self.base / "cache" / "sample-app",
                       self.base / "state" / "sample-app"):
            self.assertFalse(folder.exists(), str(folder))

    def test_uninstaller_reports_package_owner_for_system_entries(self):
        self.fake("pacman", '''for a in "$@"; do
  case "$a" in /*) echo "$a is owned by fakepkg 1.0-1" ;; esac
done''')
        data = self.run_adapter("uninstaller", "list", "")
        self.assertTrue(data["applications"])
        owned = [item for item in data["applications"] if item["owner"] == "package"]
        self.assertTrue(owned)
        self.assertEqual(owned[0]["package"], "fakepkg")

    def test_bluetooth_sleep_blocks_on_sleep_and_restores_on_wake(self):
        rf_log = self.base / "rfkill.log"
        env = dict(self.env, FAKE_RF_LOG=str(rf_log))
        self.fake("rfkill", '''case "$1" in
  list) printf "0: hci0: Bluetooth\\n\\tSoft blocked: no\\n\\tHard blocked: no\\n" ;;
  block) echo "block $2" >> "$FAKE_RF_LOG" ;;
  unblock) echo "unblock $2" >> "$FAKE_RF_LOG" ;;
esac''')
        self.fake("dbus-monitor", '''echo "signal time=1 sender=:1.5 -> destination=(null destination) path=/org/freedesktop/login1; interface=org.freedesktop.login1.Manager; member=PrepareForSleep"
echo "   boolean true"
sleep 0.1
echo "signal time=2 sender=:1.5 -> destination=(null destination) path=/org/freedesktop/login1; interface=org.freedesktop.login1.Manager; member=PrepareForSleep"
echo "   boolean false"''')
        status = self.run_adapter("bluetooth-sleep", "status", env=env)
        self.assertTrue(status["available"])
        self.assertFalse(status["blocked"])
        result = subprocess.run([str(PLATFORM / "bluetooth-sleep"), "watch"],
                                capture_output=True, text=True, env=env, timeout=10)
        self.assertEqual(result.returncode, 0, result.stderr)
        lines = rf_log.read_text(encoding="utf-8").splitlines()
        self.assertEqual(lines, ["block bluetooth", "unblock bluetooth"])


if __name__ == "__main__":
    unittest.main()
