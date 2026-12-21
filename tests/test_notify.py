#!/usr/bin/env python3
# Contract test for platform/notify-watch dbus-monitor parsing.
# Run: python3 tests/test_notify.py
import json
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WATCH = ROOT / "platform" / "notify-watch"

SAMPLE = '''method call time=1 sender=:1.5 -> destination=org.freedesktop.Notifications serial=2 path=/org/freedesktop/Notifications; interface=org.freedesktop.Notifications; member=Notify
   string "Firefox"
   uint32 0
   string "firefox"
   string "Download complete"
   string "auspex-1.0.tar.gz saved to Downloads"
   array [
   ]
   dictionary [
   ]
   int32 -1
method call time=2 sender=:1.6 -> destination=org.freedesktop.Notifications serial=3 path=/org/freedesktop/Notifications; interface=org.freedesktop.Notifications; member=Notify
   string "Terminal"
   uint32 4
   string ""
   string "Build finished"
   string "0 errors"
   array [
   ]
   int32 5000
'''


class NotifyTest(unittest.TestCase):
    def test_parse_emits_notifications(self):
        result = subprocess.run([str(WATCH), "parse"], input=SAMPLE, capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, 0, result.stderr)
        lines = [json.loads(line) for line in result.stdout.splitlines() if line.strip()]
        self.assertEqual(len(lines), 2)
        self.assertEqual(lines[0], {"appName": "Firefox", "summary": "Download complete",
                                    "body": "auspex-1.0.tar.gz saved to Downloads"})
        self.assertEqual(lines[1]["appName"], "Terminal")
        self.assertEqual(lines[1]["summary"], "Build finished")

    def test_ignore_other_messages(self):
        sample = "signal time=1 sender=:1.5 -> destination=(null) member=NameAcquired\n   string \":1.5\"\n"
        result = subprocess.run([str(WATCH), "parse"], input=sample, capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, 0)
        self.assertEqual(result.stdout.strip(), "")


if __name__ == "__main__":
    unittest.main(verbosity=2)
