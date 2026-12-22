#!/usr/bin/env python3
# Contract tests for platform/queue (TrackList + fallback).
# Run: python3 tests/test_island_tools.py
import json
import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
QUEUE = ROOT / "platform" / "queue"
LYRICS = ROOT / "platform" / "lyrics"


class QueueTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.bin = Path(self.tmp.name) / "bin"
        self.bin.mkdir()
        self.env = dict(os.environ, PATH=str(self.bin) + os.pathsep + os.environ.get("PATH", ""))

    def tearDown(self):
        self.tmp.cleanup()

    def fake(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body, encoding="utf-8")
        path.chmod(path.stat().st_mode | stat.S_IEXEC)

    def run_queue(self, *args):
        result = subprocess.run([str(QUEUE), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_tracklist_marks_current_track(self):
        self.fake("playerctl", '''case "$*" in
  *"xesam:title"*) printf "Song B\\n" ;;
  *"xesam:artist"*) printf "Band\\n" ;;
  *) printf "player\\n" ;;
esac''')
        self.fake("busctl", '''case "$*" in
  *GetTracksMetadata*) printf '{"data":[[{"xesam:title":{"data":"Song A"},"xesam:artist":{"data":["Band"]}},{"xesam:title":{"data":"Song B"},"xesam:artist":{"data":["Band"]}}]]}' ;;
  *GetTracks*) printf '{"data":["/t1","/t2"]}' ;;
esac''')
        data = self.run_queue("player")
        self.assertTrue(data["available"])
        self.assertEqual([t["title"] for t in data["tracks"]], ["Song A", "Song B"])
        self.assertFalse(data["tracks"][0]["current"])
        self.assertTrue(data["tracks"][1]["current"])
        self.assertEqual(data["current"]["title"], "Song B")

    def test_tracklist_missing_falls_back_to_current_metadata(self):
        self.fake("playerctl", '''case "$*" in
  *"xesam:title"*) printf "Only Song\\n" ;;
  *"xesam:artist"*) printf "Solo Artist\\n" ;;
  *) printf "player\\n" ;;
esac''')
        self.fake("busctl", 'printf \'{"data":null}\'')
        data = self.run_queue("player")
        self.assertFalse(data["available"])
        self.assertEqual(data["tracks"], [])
        self.assertEqual(data["current"], {"title": "Only Song", "artist": "Solo Artist"})


class LyricsCacheTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.env = dict(os.environ, XDG_CACHE_HOME=str(Path(self.tmp.name) / "cache"))

    def tearDown(self):
        self.tmp.cleanup()

    def run_lyrics(self, *args):
        result = subprocess.run([str(LYRICS), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_cache_stats_and_clear(self):
        cache_dir = Path(self.tmp.name) / "cache" / "auspex" / "lyrics"
        cache_dir.mkdir(parents=True)
        (cache_dir / "abc.json").write_text(json.dumps({"synced": [{"t": 1, "text": "hi"}], "plain": ""}))
        stats = self.run_lyrics("cache")
        self.assertEqual(stats["files"], 1)
        self.assertGreater(stats["bytes"], 0)
        cleared = self.run_lyrics("clear")
        self.assertEqual(cleared["removed"], 1)
        self.assertEqual(self.run_lyrics("cache")["files"], 0)


if __name__ == "__main__":
    unittest.main(verbosity=2)
