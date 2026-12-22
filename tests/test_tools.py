#!/usr/bin/env python3
# Contract test for the Tools adapters (cleaner, processes, ports, updates,
# wallpaper, toggles) with fake command-line tools.
# Run: python3 tests/test_tools.py
import json
import os
import stat
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLATFORM = ROOT / "platform"


class ToolsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)
        self.bin = self.base / "bin"
        self.bin.mkdir()
        self.env = dict(os.environ)
        self.env["PATH"] = str(self.bin) + os.pathsep + os.environ.get("PATH", "")

    def tearDown(self):
        self.tmp.cleanup()

    def fake(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\n" + body, encoding="utf-8")
        path.chmod(path.stat().st_mode | stat.S_IEXEC)

    def run_adapter(self, name, *args, env=None):
        result = subprocess.run([str(PLATFORM / name), *args], capture_output=True, text=True, env=env or self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_cleaner_scans_and_clears_a_cache_folder(self):
        cache = self.base / "cache"
        (cache / "big").mkdir(parents=True)
        (cache / "small").mkdir(parents=True)
        (cache / "big" / "blob").write_bytes(b"x" * (2 * 1024 * 1024))
        (cache / "small" / "tiny").write_bytes(b"x" * 1024)
        env = dict(self.env, XDG_CACHE_HOME=str(cache))
        data = self.run_adapter("cleaner", "scan", env=env)
        names = [entry["name"] for entry in data["entries"]]
        self.assertIn("big", names)
        self.assertIn("small", names)
        self.assertGreaterEqual(data["entries"][0]["mb"], 2)
        cleaned = self.run_adapter("cleaner", "clean", "big", env=env)
        self.assertTrue(cleaned["ok"])
        self.assertEqual(os.listdir(cache / "big"), [])
        self.assertNotIn("big", [entry["name"] for entry in cleaned["entries"]])

    def test_updates_parses_checkupdates_lines(self):
        self.fake("checkupdates", 'printf "pkg 1.0-1 -> 2.0-1\\nother 3 -> 4\\n"')
        data = self.run_adapter("updates", "list")
        self.assertEqual(data["manager"], "pacman")
        self.assertEqual(data["updates"][0], {"name": "pkg", "old": "1.0-1", "new": "2.0-1"})
        self.assertEqual(data["updates"][1]["name"], "other")

    def test_ports_parses_ss_output(self):
        self.fake("ss", 'printf \'tcp LISTEN 0 4096 127.0.0.1:8080 0.0.0.0:* users:(("python3",pid=1234,fd=3))\\nudp UNCONN 0 0 0.0.0.0:5353 0.0.0.0:*\\n\'')
        data = self.run_adapter("ports", "list")
        by_port = {item["port"]: item for item in data["ports"]}
        self.assertEqual(by_port[8080]["pid"], 1234)
        self.assertEqual(by_port[8080]["process"], "python3")
        self.assertEqual(by_port[5353]["pid"], 0)

    def test_processes_parses_ps_and_refuses_pid_one(self):
        self.fake("ps", 'printf " 1234 python3 12.5 1.2 python3 app.py\\n 2222 zen 3.0 2.0 /usr/bin/zen\\n"')
        data = self.run_adapter("processes", "list")
        self.assertEqual([item["pid"] for item in data["processes"]], [1234, 2222])
        self.assertEqual(data["processes"][0]["cpu"], 12.5)
        refused = self.run_adapter("processes", "kill", "1")
        self.assertFalse(refused["ok"])

    def test_wallpaper_lists_only_images_and_rejects_missing(self):
        images = self.base / "walls"
        images.mkdir()
        (images / "a.png").write_bytes(b"x")
        (images / "b.jpg").write_bytes(b"x")
        (images / "notes.txt").write_text("x", encoding="utf-8")
        env = dict(
            self.env,
            AUSPEX_WALLPAPER_DIR=str(images),
            XDG_CONFIG_HOME=str(self.base / "config"),
        )
        data = self.run_adapter("wallpaper", "list", env=env)
        self.assertEqual([item["name"] for item in data["images"]], ["a.png", "b.jpg"])
        missing = self.run_adapter("wallpaper", "set", str(images / "nope.png"), env=env)
        self.assertFalse(missing["ok"])

    def test_packages_parses_pacman_search(self):
        self.fake("pacman", '''case "$1" in
  -Qq) printf "querypkg\\n" ;;
  -Ss) printf "extra/querypkg 1.2-1 [installed]\\n    A test package\\nextra/other 2.0-1\\n    Another one\\n" ;;
  *) exit 1 ;;
esac''')
        env = dict(self.env, XDG_CONFIG_HOME=str(self.base / "config"))
        data = self.run_adapter("packages", "search", "query", env=env)
        self.assertEqual(data["results"][0]["name"], "querypkg")
        self.assertEqual(data["results"][0]["version"], "1.2-1")
        self.assertTrue(data["results"][0]["installed"])
        self.assertEqual(data["results"][0]["description"], "A test package")
        self.assertFalse(data["results"][1]["installed"])

    def test_updates_apt_and_flatpak_and_packages_apt(self):
        self.fake("apt", 'printf "pkg/jammy-updates 2.0 amd64 [upgradable from: 1.0]\npkg2/jammy 3.0 amd64 [upgradable from: 2.0]\n"')
        self.fake("flatpak", 'if [ "$1" = "remote-ls" ]; then printf "Example App\t1.5\n"; fi')
        py = self.bin / "python3"
        if not py.exists():
            os.symlink(sys.executable, py)
        env = dict(self.env, PATH=str(self.bin), XDG_CONFIG_HOME=str(self.base / "config"))
        data = self.run_adapter("updates", "list", env=env)
        self.assertEqual(data["manager"], "apt")
        names = {item["name"]: item for item in data["updates"]}
        self.assertEqual(names["pkg"]["old"], "1.0")
        self.assertEqual(names["pkg"]["new"], "2.0")
        self.assertEqual(names["Example App"]["source"], "flatpak")

        self.fake("apt-cache", 'printf "querypkg - A test package\n"')
        self.fake("dpkg-query", 'printf "install ok installed querypkg\n"')
        packages = self.run_adapter("packages", "search", "query", env=env)
        self.assertEqual(packages["helper"], "apt")
        self.assertEqual(packages["results"][0]["name"], "querypkg")
        self.assertTrue(packages["results"][0]["installed"])

    def test_wallpaper_per_monitor_and_config_dir(self):
        images = self.base / "walls"
        images.mkdir()
        (images / "a.png").write_bytes(b"x")
        self.fake("hyprctl", '''case "$1 $2" in
  "monitors -j") printf '[{"name":"DP-1"},{"name":"HDMI-A-1"}]' ;;
  "hyprpaper listactive") printf "DP-1: %s\n" "$FAKE_ACTIVE_WALL" ;;
  "hyprpaper wallpaper") exit 0 ;;
esac''')
        env = dict(self.env, XDG_CONFIG_HOME=str(self.base / "config"),
                   PATH=str(self.bin) + os.pathsep + os.environ.get("PATH", ""),
                   FAKE_ACTIVE_WALL=str(images / "a.png"))
        added = json.loads(subprocess.run([str(PLATFORM / "wallpaper"), "config", "set", "dir", str(images)],
                                          capture_output=True, text=True, env=env).stdout)
        self.assertEqual(added["dir"], str(images))
        result = json.loads(subprocess.run([str(PLATFORM / "wallpaper"), "set", str(images / "a.png"), "HDMI-A-1"],
                                           capture_output=True, text=True, env=env).stdout)
        self.assertTrue(result["ok"])
        self.assertEqual(len(result["monitors"]), 2)
        state = json.loads((self.base / "config" / "auspex" / "wallpaper.json").read_text())
        self.assertEqual(state["perMonitor"]["HDMI-A-1"], str(images / "a.png"))

    def test_recorder_reports_missing_wf_recorder(self):
        py = self.bin / "python3"
        if not py.exists():
            os.symlink(sys.executable, py)
        env = dict(self.env, PATH=str(self.bin), XDG_CONFIG_HOME=str(self.base / "config"))
        data = self.run_adapter("recorder", "toggle", env=env)
        self.assertFalse(data["ok"])
        self.assertIn("wf-recorder", data["error"])

    def test_windows_lists_clients_and_hides_own_windows(self):
        self.fake("hyprctl", '''case "$1" in
  clients) printf '[{"address":"0x1","pid":1234,"class":"zen","title":"A page"},{"address":"0x2","pid":5678,"class":"qs","title":"Auspex"}]' ;;
  activewindow) printf '{"address":"0x1"}' ;;
  *) exit 1 ;;
esac''')
        env = dict(self.env, XDG_CONFIG_HOME=str(self.base / "config"))
        data = self.run_adapter("windows", "list", env=env)
        self.assertTrue(data["available"])
        self.assertEqual(len(data["windows"]), 1)
        self.assertEqual(data["windows"][0]["class"], "zen")
        self.assertTrue(data["windows"][0]["active"])

    def test_media_compresses_with_ffmpeg(self):
        self.fake("ffmpeg", 'for last; do :; done; touch "$last"')
        source = self.base / "clip.mp4"
        source.write_bytes(b"x")
        env = dict(self.env, XDG_CONFIG_HOME=str(self.base / "config"))
        data = self.run_adapter("media", "video", str(source), env=env)
        self.assertTrue(data["ok"])
        self.assertTrue(data["output"].endswith("clip.compressed.mp4"))
        self.assertTrue(Path(data["output"]).exists())
        missing = self.run_adapter("media", "video", str(self.base / "nope.mp4"), env=env)
        self.assertFalse(missing["ok"])

    def test_toggles_list_dnd_and_appearance(self):
        self.fake("gsettings", 'case "$*" in *get*) printf "\'prefer-dark\\n\'" ;; *set*) echo "$*" >> "$GSET_LOG" ;; esac')
        env = dict(self.env, XDG_CONFIG_HOME=str(self.base / "config"), GSET_LOG=str(self.base / "gset.log"))
        listed = self.run_adapter("toggles", "list", env=env)
        self.assertFalse(listed["dnd"])
        self.assertEqual(listed["appearance"], "dark")
        on = self.run_adapter("toggles", "dnd", env=env)
        self.assertTrue(on["dnd"])
        off = self.run_adapter("toggles", "dnd", "toggle", env=env)
        self.assertFalse(off["dnd"])
        switched = self.run_adapter("toggles", "appearance", env=env)
        self.assertTrue(switched["ok"])
        self.assertIn("org.gnome.desktop.interface color-scheme default", (self.base / "gset.log").read_text())

    def test_toggles_empty_trash_falls_back_without_gio(self):
        self.fake("gio", "exit 1")
        data_home = self.base / "data"
        files = data_home / "Trash" / "files"
        info = data_home / "Trash" / "info"
        files.mkdir(parents=True)
        info.mkdir(parents=True)
        (files / "junk.txt").write_text("x", encoding="utf-8")
        (info / "junk.trashinfo").write_text("x", encoding="utf-8")
        env = dict(self.env, XDG_DATA_HOME=str(data_home))
        data = self.run_adapter("toggles", "empty-trash", env=env)
        self.assertTrue(data["ok"])
        self.assertEqual(os.listdir(files), [])
        self.assertEqual(os.listdir(info), [])


if __name__ == "__main__":
    unittest.main()
