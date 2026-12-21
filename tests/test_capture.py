#!/usr/bin/env python3
# Contract tests for the capture adapters: screenshot, color-pick, ocr,
# camera, recorder, media (trim/watermark/batch/gif) and action adapter hooks.
# Run: python3 tests/test_capture.py
import json
import os
import stat
import struct
import subprocess
import tempfile
import time
import unittest
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORM = ROOT / "platform"


def make_png(r, g, b):
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body) & 0xffffffff)
    raw = b"\x00" + bytes([r, g, b])
    ihdr = struct.pack(">IIBBBBB", 1, 1, 8, 2, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr)
            + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


class CaptureTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.config = self.base / "config"
        (self.config / "auspex").mkdir(parents=True)
        self.log = self.base / "calls.log"
        self.env = dict(os.environ)
        self.env["PATH"] = str(self.bin) + os.pathsep + os.environ.get("PATH", "")
        self.env["XDG_CONFIG_HOME"] = str(self.config)
        self.env["CALL_LOG"] = str(self.log)
        self.env["WL_COPY_LOG"] = str(self.base / "wl-copy.log")
        self.env["WL_COPY_DATA"] = str(self.base / "wl-copy.data")
        self.env["QS_LOG"] = str(self.base / "qs.log")
        self.env["NOTIFY_LOG"] = str(self.base / "notify.log")
        self.env["FFMPEG_LOG"] = str(self.base / "ffmpeg.log")

    def tearDown(self):
        self.tmp.cleanup()

    def fake(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body, encoding="utf-8")
        path.chmod(path.stat().st_mode | stat.S_IEXEC)

    def run_adapter(self, name, *args, env=None):
        result = subprocess.run([str(PLATFORM / name), *args], capture_output=True, text=True,
                                env=env or self.env, timeout=25)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def standard_fakes(self):
        self.fake("slurp", 'printf "10,20 300x200\\n"')
        self.fake("grim", 'printf "%s\\n" "$*" >> "$CALL_LOG"; for last; do :; done; printf x > "$last"')
        self.fake("wl-copy", 'printf "%s\\n" "$*" >> "$WL_COPY_LOG"; cat > "$WL_COPY_DATA"')
        self.fake("hyprshot", '''printf "%s\\n" "$*" >> "$CALL_LOG"
while [ $# -gt 0 ]; do
  if [ "$1" = "-f" ]; then shift; printf x > "$1"; fi
  shift
done''')
        self.fake("qs", 'printf "%s\\n" "$*" >> "$QS_LOG"')

    def test_screenshot_region_saves_copies_and_opens_editor(self):
        self.standard_fakes()
        shots = self.base / "shots"
        (self.config / "auspex" / "screenshot.json").write_text(json.dumps({
            "copyPath": True, "openEditor": True, "dir": str(shots), "watermark": "Auspex",
        }), encoding="utf-8")
        data = self.run_adapter("screenshot", "capture", "region")
        self.assertTrue(data["ok"], data)
        self.assertTrue(Path(data["file"]).is_file())
        self.assertTrue(Path(data["file"]).name.startswith("auspex-"))
        self.assertTrue(data["copied"])
        self.assertTrue(data["editor"])
        self.assertIn("10,20 300x200", self.log.read_text())
        self.assertEqual((self.base / "wl-copy.data").read_text(), data["file"])
        self.assertIn("ipc call auspex editor " + data["file"], (self.base / "qs.log").read_text())

        recent = self.run_adapter("screenshot", "recent", "5")
        self.assertEqual(recent["files"][0]["path"], data["file"])

        copied = self.run_adapter("screenshot", "clipboard", data["file"])
        self.assertTrue(copied["ok"])
        self.assertIn("--type image/png", (self.base / "wl-copy.log").read_text())

    def test_screenshot_cancel_and_screen_output(self):
        self.standard_fakes()
        self.fake("slurp", "exit 1")
        cancelled = self.run_adapter("screenshot", "capture", "region")
        self.assertFalse(cancelled["ok"])
        self.assertTrue(cancelled["cancelled"])

        self.fake("hyprctl", '''printf '[{"name":"DP-1","focused":false},{"name":"HDMI-A-1","focused":true}]' ''')
        self.fake("grim", 'printf "%s\\n" "$*" >> "$CALL_LOG"; for last; do :; done; printf x > "$last"')
        (self.config / "auspex" / "screenshot.json").write_text(json.dumps({
            "copyPath": False, "openEditor": False, "dir": str(self.base / "s"),
        }), encoding="utf-8")
        data = self.run_adapter("screenshot", "capture", "screen")
        self.assertTrue(data["ok"], data)
        self.assertIn("-o HDMI-A-1", self.log.read_text())
        self.assertFalse(data["copied"])
        self.assertFalse(data["editor"])

        cfg = self.run_adapter("screenshot", "config", "get")
        self.assertTrue(cfg["copyPath"] is False)
        self.run_adapter("screenshot", "config", "set", "openEditor", "on")
        self.assertTrue(self.run_adapter("screenshot", "config", "get")["openEditor"])
        bad = subprocess.run([str(PLATFORM / "screenshot"), "config", "set", "nope", "1"],
                             capture_output=True, text=True, env=self.env)
        self.assertNotEqual(bad.returncode, 0)

    def test_action_runs_platform_screenshot_adapter(self):
        self.standard_fakes()
        shots = self.base / "actionshots"
        (self.config / "auspex" / "screenshot.json").write_text(json.dumps({
            "copyPath": False, "openEditor": False, "dir": str(shots),
        }), encoding="utf-8")
        result = subprocess.run([str(PLATFORM / "action"), "run", "capture.region"],
                                capture_output=True, text=True, env=self.env, timeout=10)
        self.assertEqual(result.returncode, 0, result.stderr)
        deadline = time.time() + 4
        files = []
        while time.time() < deadline:
            files = list(shots.glob("*.png"))
            if files:
                break
            time.sleep(0.1)
        self.assertTrue(files, "action did not save a screenshot")

        listed = subprocess.run([str(PLATFORM / "action"), "list"], capture_output=True, text=True,
                                env=self.env, timeout=10)
        groups = json.loads(listed.stdout)["groups"]
        first = groups[0]["actions"][0]
        self.assertEqual(first["adapter"], "screenshot")
        self.assertEqual(first["args"], ["capture", "screen"])

    def test_color_pick_fallback_formats(self):
        pixel = self.base / "red.png"
        pixel.write_bytes(make_png(255, 0, 0))
        self.fake("hyprpicker", "exit 1")
        self.fake("slurp", 'printf "5 5\\n"')
        self.fake("grim", 'cat "$FAKE_PIXEL"')
        self.fake("wl-copy", 'cat > "$WL_COPY_DATA"')
        self.fake("notify-send", 'printf "%s\\n" "$*" >> "$NOTIFY_LOG"')
        env = dict(self.env, FAKE_PIXEL=str(pixel))
        data = self.run_adapter("color-pick", "pick", env=env)
        self.assertTrue(data["ok"], data)
        self.assertEqual(data["hex"], "#ff0000")
        self.assertEqual(data["rgb"], "rgb(255, 0, 0)")
        self.assertEqual(data["hsl"], "hsl(0, 100%, 50%)")
        self.assertEqual(data["value"], "#ff0000")
        self.assertEqual((self.base / "wl-copy.data").read_text(), "#ff0000")
        self.assertIn("Colour copied", (self.base / "notify.log").read_text())

        self.run_adapter("color-pick", "config", "set", "format", "rgb", env=env)
        data = self.run_adapter("color-pick", "pick", env=env)
        self.assertEqual(data["value"], "rgb(255, 0, 0)")
        self.assertEqual((self.base / "wl-copy.data").read_text(), "rgb(255, 0, 0)")

        self.fake("hyprpicker", 'printf "#abcdef\\n"')
        data = self.run_adapter("color-pick", "pick", "hsl", env=env)
        self.assertTrue(data["ok"])
        self.assertEqual(data["hex"], "#abcdef")
        self.assertTrue(data["hsl"].startswith("hsl("))

    def test_ocr_qr_reports_url_and_notifies(self):
        self.fake("slurp", 'printf "0,0 50x50\\n"')
        self.fake("grim", 'for last; do :; done; printf x > "$last"')
        self.fake("zbarimg", 'printf "https://example.com/x\\n"')
        self.fake("wl-copy", 'cat > "$WL_COPY_DATA"')
        self.fake("notify-send", 'printf "%s\\n" "$*" >> "$NOTIFY_LOG"')
        data = self.run_adapter("ocr", "qr")
        self.assertTrue(data["ok"], data)
        self.assertEqual(data["url"], "https://example.com/x")
        self.assertEqual((self.base / "wl-copy.data").read_text(), "https://example.com/x")
        self.assertIn("Copied QR code", (self.base / "notify.log").read_text())

        self.fake("slurp", "exit 1")
        cancelled = self.run_adapter("ocr", "qr")
        self.assertFalse(cancelled["ok"])
        self.assertTrue(cancelled["cancelled"])

    def test_camera_list_and_config(self):
        listed = self.run_adapter("camera", "list")
        self.assertTrue(listed["ok"])
        self.assertIsInstance(listed["devices"], list)
        bad = self.run_adapter("camera", "config", "set", "device", "/dev/video999")
        self.assertFalse(bad["ok"])
        self.assertTrue(self.run_adapter("camera", "config", "set", "device", "auto")["ok"])
        if listed["devices"]:
            path = listed["devices"][0]["path"]
            self.assertTrue(self.run_adapter("camera", "config", "set", "device", path)["ok"])
            self.assertEqual(self.run_adapter("camera", "config", "get")["device"], path)
        else:
            missing = self.run_adapter("camera", "start")
            self.assertFalse(missing["ok"])

    def test_recorder_config_and_toggle_region_audio(self):
        self.fake("slurp", 'printf "0,0 400x300\\n"')
        wf_log = self.base / "wf.log"
        self.fake("wf-recorder", '''printf "%s\\n" "$*" > "$WF_LOG"
trap 'exit 0' INT TERM
while true; do sleep 0.1; done''')
        env = dict(self.env, WF_LOG=str(wf_log), XDG_VIDEOS_DIR=str(self.base / "videos"))
        cfg = self.run_adapter("recorder", "config", "get", env=env)
        self.assertEqual(cfg["fps"], 30)
        self.assertFalse(cfg["audio"])
        self.run_adapter("recorder", "config", "set", "audio", "on", env=env)
        self.run_adapter("recorder", "config", "set", "fps", "60", env=env)
        self.run_adapter("recorder", "config", "set", "codec", "libvpx-vp9", env=env)
        data = self.run_adapter("recorder", "toggle", "region", env=env)
        self.assertTrue(data["ok"])
        self.assertTrue(data["recording"])
        self.assertTrue(data["file"].endswith(".webm"))
        time.sleep(0.2)
        args = wf_log.read_text()
        self.assertIn("-c libvpx-vp9", args)
        self.assertIn("-r 60", args)
        self.assertIn("-a", args)
        self.assertIn("-g 0,0 400x300", args)
        status = self.run_adapter("recorder", "status", env=env)
        self.assertTrue(status["recording"])
        stopped = self.run_adapter("recorder", "toggle", "region", env=env)
        self.assertFalse(stopped["recording"])
        bad = subprocess.run([str(PLATFORM / "recorder"), "config", "set", "fps", "999"],
                             capture_output=True, text=True, env=env)
        self.assertNotEqual(bad.returncode, 0)

    def test_media_trim_watermark_gif_and_batch(self):
        self.fake("ffmpeg", 'printf "%s\\n" "$*" >> "$FFMPEG_LOG"; for last; do :; done; printf x > "$last"')
        clip = self.base / "clip.mp4"
        clip.write_bytes(b"x")
        env = dict(self.env, FFMPEG_LOG=str(self.base / "ffmpeg.log"))
        trimmed = self.run_adapter("media", "trim", str(clip), "0:01", "0:05", env=env)
        self.assertTrue(trimmed["ok"], trimmed)
        self.assertTrue(trimmed["output"].endswith("clip.trimmed.mp4"))
        self.assertIn("-ss 1.0 -to 5.0", (self.base / "ffmpeg.log").read_text())
        bad = self.run_adapter("media", "trim", str(clip), "10", "5", env=env)
        self.assertFalse(bad["ok"])

        image = self.base / "pic.png"
        image.write_bytes(b"x")
        marked = self.run_adapter("media", "watermark", str(image), "Auspex test", env=env)
        self.assertTrue(marked["ok"], marked)
        self.assertTrue(marked["output"].endswith("pic.watermarked.png"))
        self.assertIn("drawtext=textfile=", (self.base / "ffmpeg.log").read_text())

        gif = self.run_adapter("media", "gif", str(clip), "20", "640", env=env)
        self.assertTrue(gif["ok"], gif)
        self.assertIn("fps=20,scale=640:-1", (self.base / "ffmpeg.log").read_text())

        second = self.base / "other.jpg"
        second.write_bytes(b"x")
        batch = self.run_adapter("media", "batch", str(image), str(second), env=env)
        self.assertTrue(batch["ok"], batch)
        self.assertEqual(len(batch["results"]), 2)
        self.assertEqual(batch["results"][0]["output"], str(self.base / "pic.compressed.jpg"))

        self.fake("tesseract", 'printf "hello from image\n"')
        self.fake("wl-copy", 'cat > "$WL_COPY_DATA"')
        extracted = self.run_adapter("media", "extract", str(image), env=env)
        self.assertTrue(extracted["ok"], extracted)
        self.assertEqual(extracted["text"], "hello from image")
        self.assertEqual((self.base / "wl-copy.data").read_text(), "hello from image")


if __name__ == "__main__":
    unittest.main(verbosity=2)
