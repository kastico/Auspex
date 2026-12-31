#!/usr/bin/env python3
# Contract test for platform/calendar. Run: python3 tests/test_calendar.py
import json
import os
import subprocess
import tempfile
import time
import unittest
from datetime import datetime, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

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
        self.env = dict(os.environ,
                        AUSPEX_CALENDAR_DIR=str(folder),
                        XDG_CONFIG_HOME=str(Path(self.tmp.name) / "config"))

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

    def run_cal(self, *args, env=None):
        result = subprocess.run([str(CALENDAR), *args], capture_output=True, text=True, env=env or self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_recurrence_exdate_and_count(self):
        folder = Path(self.tmp.name) / "recurring"
        folder.mkdir()
        now = int(time.time())
        start = datetime.fromtimestamp(now - 1800).strftime("%Y%m%dT%H%M%S")
        ex = start
        (folder / "daily.ics").write_text(
            "BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Standup\n"
            "DTSTART:%s\nDURATION:PT30M\n"
            "RRULE:FREQ=DAILY;COUNT=3\nEXDATE:%s\nEND:VEVENT\nEND:VCALENDAR\n" % (start, ex),
            encoding="utf-8")
        env = dict(self.env, AUSPEX_CALENDAR_DIR=str(folder))
        data = self.run_cal(env=env)
        events = [e for e in data["events"] if e["summary"] == "Standup"]
        self.assertEqual(len(events), 2)
        self.assertAlmostEqual(events[1]["start"] - events[0]["start"], 86400, delta=120)
        self.assertEqual(events[0]["end"] - events[0]["start"], 1800)

    def test_weekly_byday_and_tzid(self):
        folder = Path(self.tmp.name) / "tz"
        folder.mkdir()
        (folder / "tz.ics").write_text(
            "BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Lisbon call\n"
            "DTSTART;TZID=Europe/Lisbon:20990601T120000\n"
            "DTEND;TZID=Europe/Lisbon:20990601T130000\nEND:VEVENT\n"
            "BEGIN:VEVENT\nSUMMARY:UTC call\n"
            "DTSTART;TZID=UTC:20990101T120000\nEND:VEVENT\nEND:VCALENDAR\n",
            encoding="utf-8")
        env = dict(self.env, AUSPEX_CALENDAR_DIR=str(folder))
        events = {e["summary"]: e for e in self.run_cal(env=env)["events"]}
        expected = int(datetime(2099, 6, 1, 12, 0, tzinfo=ZoneInfo("Europe/Lisbon")).timestamp())
        self.assertEqual(events["Lisbon call"]["start"], expected)
        utc_expected = int(datetime(2099, 1, 1, 12, 0, tzinfo=timezone.utc).timestamp())
        self.assertEqual(events["UTC call"]["start"], utc_expected)

        now = int(time.time())
        monday = datetime.fromtimestamp(now - 86400 * 7).date()
        monday = monday.replace(day=monday.day)
        dtstart = datetime.combine(monday, datetime.min.time()).strftime("%Y%m%dT080000")
        (folder / "weekly.ics").write_text(
            "BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Weekday sync\n"
            "DTSTART:%s\nDURATION:PT1H\n"
            "RRULE:FREQ=WEEKLY;INTERVAL=1;COUNT=4;BYDAY=MO,WE\nEND:VEVENT\nEND:VCALENDAR\n" % dtstart,
            encoding="utf-8")
        data = self.run_cal(env=env)
        weekly = [e for e in data["events"] if e["summary"] == "Weekday sync"]
        self.assertGreaterEqual(len(weekly), 1)
        for item in weekly:
            weekday = datetime.fromtimestamp(item["start"]).weekday()
            self.assertIn(weekday, (0, 2))

    def test_parse_command_reads_only_requested_folder(self):
        other = Path(self.tmp.name) / "other"
        other.mkdir()
        (other / "other.ics").write_text(
            "BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Other\n"
            "DTSTART:20990707T090000\nEND:VEVENT\nEND:VCALENDAR\n",
            encoding="utf-8")
        data = self.run_cal("parse", str(other))
        self.assertEqual([e["summary"] for e in data["events"]], ["Other"])

    def test_local_event_add_remove_and_reminder_once(self):
        now = int(time.time())
        added = self.run_cal("add", json.dumps({
            "summary": "Dentist",
            "start": now + 600,
            "end": now + 2700,
            "location": "Clinic",
            "description": "Bring the form",
            "reminder": 30,
        }))
        event = added["event"]
        self.assertTrue(event["id"].startswith("local-"))
        data = self.run_cal()
        local = next(item for item in data["events"] if item["id"] == event["id"])
        self.assertEqual(local["summary"], "Dentist")
        self.assertEqual(local["location"], "Clinic")
        self.assertEqual(local["description"], "Bring the form")
        self.assertEqual(local["source"], "local")
        self.assertEqual(local["reminder"], 30)
        due = self.run_cal("due")
        self.assertEqual([item["id"] for item in due["due"]], [event["id"]])
        self.assertEqual(self.run_cal("due")["due"], [])
        removed = self.run_cal("remove", event["id"])
        self.assertTrue(removed["ok"])
        self.assertNotIn(event["id"], [item["id"] for item in self.run_cal()["events"]])

    def test_local_event_rejects_bad_input(self):
        now = int(time.time())
        for payload in (
            {"summary": "", "start": now},
            {"summary": "No start"},
            {"summary": "Backwards", "start": now + 100, "end": now},
            {"summary": "Bad reminder", "start": now + 100, "reminder": -1},
        ):
            result = subprocess.run([str(CALENDAR), "add", json.dumps(payload)],
                                    capture_output=True, text=True, env=self.env)
            self.assertNotEqual(result.returncode, 0)


    def test_multiple_sources_config(self):
        base = Path(self.tmp.name)
        second = base / "second"
        second.mkdir()
        (second / "extra.ics").write_text(
            "BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Second source\n"
            "DTSTART:20990505T100000\nEND:VEVENT\nEND:VCALENDAR\n",
            encoding="utf-8")
        env = dict(os.environ, XDG_CONFIG_HOME=str(base / "config"))
        added = self.run_cal("add-dir", str(second), env=env)
        self.assertIn(str(second), added["dirs"])
        data = self.run_cal(env=env)
        self.assertIn("Second source", [e["summary"] for e in data["events"]])
        self.assertEqual(data["events"][0]["source"], "extra.ics")
        removed = self.run_cal("remove-dir", str(second), env=env)
        self.assertNotIn(str(second), removed["dirs"])


if __name__ == "__main__":
    unittest.main()
