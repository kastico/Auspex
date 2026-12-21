#!/usr/bin/env python3
# Contract test for platform/audio with a fake pactl.
# Run: python3 tests/test_audio.py
import json
import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "platform" / "audio"

FAKE_PACTL = """#!/bin/sh
echo "$@" >> "$FAKE_PACTL_LOG"
case "$*" in
  *"--format=json list sinks"*) echo '[{"index":56,"name":"speaker","description":"Speakers","mute":false,"volume":{"front-left":{"value_percent":"50%"}}},{"index":57,"name":"speaker2","description":"Speakers 2","mute":false,"volume":{"front-left":{"value_percent":"100%"}}}]' ;;
  *"--format=json list sources"*) echo '[{"index":60,"name":"mic","description":"Mic","mute":false,"volume":{"mono":{"value_percent":"80%"}}},{"index":61,"name":"spk.monitor","description":"Monitor","mute":false,"volume":{"mono":{"value_percent":"100%"}}}]' ;;
  *"--format=json list sink-inputs"*) echo '[{"index":340,"sink":56,"mute":false,"volume":{"front-left":{"value_percent":"100%"}},"properties":{"application.name":"music","media.name":"song"}}]' ;;
  *"get-default-sink"*) echo speaker ;;
  *"get-default-source"*) echo mic ;;
  *) exit 0 ;;
esac
"""


class AudioTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        base = Path(self.tmp.name)
        (base / "bin").mkdir()
        pactl = base / "bin" / "pactl"
        pactl.write_text(FAKE_PACTL, encoding="utf-8")
        pactl.chmod(pactl.stat().st_mode | stat.S_IEXEC)
        self.log = base / "calls.log"
        self.env = dict(
            os.environ,
            XDG_CONFIG_HOME=str(base / "config"),
            PATH=str(base / "bin") + os.pathsep + os.environ.get("PATH", ""),
            FAKE_PACTL_LOG=str(self.log),
        )

    def tearDown(self):
        self.tmp.cleanup()

    def audio(self, *args):
        result = subprocess.run([str(AUDIO), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def calls(self):
        return self.log.read_text(encoding="utf-8").splitlines() if self.log.exists() else []

    def test_state_exposes_sinks_sources_and_skips_monitors(self):
        state = self.audio("state")
        self.assertEqual(state["sinks"][0]["name"], "speaker")
        self.assertTrue(state["sinks"][0]["default"])
        self.assertEqual([s["name"] for s in state["sources"]], ["mic"])
        self.assertEqual(state["sources"][0]["volume"], 80)

    def test_volume_is_clamped_to_boost_range(self):
        self.audio("source", "60", "volume", "999")
        self.assertIn("set-source-volume 60 150%", self.calls())
        self.audio("source", "60", "volume", "-5")
        self.assertIn("set-source-volume 60 0%", self.calls())

    def test_mic_mute_round_trip_restores_volume(self):
        muted = self.audio("mic-mute", "on")
        self.assertTrue(muted["micMuted"])
        self.assertIn("set-source-mute 60 1", self.calls())
        self.assertIn("set-source-volume 60 0%", self.calls())
        unmuted = self.audio("mic-mute", "off")
        self.assertFalse(unmuted["micMuted"])
        self.assertIn("set-source-mute 60 0", self.calls())
        self.assertIn("set-source-volume 60 80%", self.calls())

    def test_stream_sink_next_moves_stream_to_next_output(self):
        data = self.audio("stream", "340", "sink", "next")
        self.assertIn("move-sink-input 340 speaker2", self.calls())
        self.assertEqual(data["streams"][0]["app"], "music")

    def test_prefer_and_pin_toggle_in_state_file(self):
        self.assertEqual(self.audio("prefer", "speaker")["priority"], ["speaker"])
        self.assertEqual(self.audio("prefer", "speaker")["priority"], [])
        self.assertEqual(self.audio("pin", "music")["pinned"], ["music"])
        self.assertEqual(self.audio("pin", "music")["pinned"], [])


if __name__ == "__main__":
    unittest.main()
