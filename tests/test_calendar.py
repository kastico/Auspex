#!/usr/bin/env python3
# Contract test for platform/calendar. Run: python3 tests/test_calendar.py
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CALENDAR = ROOT / "platform" / "calendar"


class CalendarTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        folder = Path(self.tmp.name)
        future = Path("/tmp/auspex-future.ics")
        (folder / "sample.ics").write_text(
            "BEGIN:VCALENDAR\n"
            "BEGIN:VEVENT\n"
            "SUMMARY:Team sync\\, weekly\n"
            "DTSTART:20990102T090000\n"
            "DTEND:20990102T100000\n"
            "END:VEVENT\n"
            "BEGIN:VEVENT\n"
            "SUMMARY:All day thing\n"
            "DTSTART:20990103\n"
            "END:VEVENT\n"
            "BEGIN:VEVENT\n"
            "SUMMARY:Old event\n"
            "DTSTART:20000101T090000\n"
            "END:VEVENT\n"
            "END:VCALENDAR\n",
            encoding="utf-8",
        )
        future.unlink(missing_ok=True)
        self.env = dict(os.environ, AUSPEX_CALENDAR_DIR=str(folder))

    def tearDown(self):
        self.tmp.cleanup()

    def test_lists_upcoming_events_skipping_past_ones(self):
        result = subprocess.run([str(CALENDAR)], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        data = json.loads(result.stdout)
        summaries = [event["summary"] for event in data["events"]]
        self.assertEqual(summaries, ["Team sync, weekly", "All day thing"])
        self.assertFalse(data["events"][0]["allday"])
        self.assertTrue(data["events"][1]["allday"])


if __name__ == "__main__":
    unittest.main()
