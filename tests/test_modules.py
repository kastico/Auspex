#!/usr/bin/env python3
# Contract tests for platform/modules: built-in catalog, presets, reordering,
# extension discovery and island widget mirroring.
# Run: python3 tests/test_modules.py
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODULES = ROOT / "platform" / "modules"


class ModulesTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.config = Path(self.tmp.name) / "auspex"
        self.config.mkdir()
        self.env = dict(os.environ, XDG_CONFIG_HOME=self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def run_mod(self, *args):
        result = subprocess.run([str(MODULES), *args], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_default_simple_view_and_catalog(self):
        data = self.run_mod("list")
        ids = {m["id"] for m in data["catalog"]}
        self.assertIn("music", ids)
        self.assertIn("mixer", ids)
        self.assertIn("widget:System", ids)
        self.assertEqual(next(m for m in data["catalog"] if m["id"] == "agents")["requires"], ["notchAgents"])
        self.assertEqual(data["activeView"], "simple")
        active_ids = [i["module"] for i in data["active"]["modules"]]
        self.assertIn("music", active_ids)
        self.assertIn("mixer", active_ids)
        self.assertNotIn("switcher", active_ids)
        self.assertEqual(data["active"]["buttons"]["rightTop"], "settingsWindow")

    def test_view_selection_add_remove_move(self):
        simple = self.run_mod("list")
        self.assertNotIn("switcher", [i["module"] for i in simple["active"]["modules"]])
        complex_ = self.run_mod("preset", "complex")
        self.assertEqual(complex_["activeView"], "complex")
        self.assertIn("switcher", [i["module"] for i in complex_["active"]["modules"]])
        simple = self.run_mod("preset", "simple")
        simple = self.run_mod("add", "switcher")
        ids = [i["module"] for i in simple["active"]["modules"]]
        self.assertEqual(ids[-1], "switcher")
        inst = next(i for i in simple["active"]["modules"] if i["module"] == "switcher")
        simple = self.run_mod("add", "switcher")
        self.assertEqual(len([i for i in simple["active"]["modules"] if i["module"] == "switcher"]), 2)
        second = [i for i in simple["active"]["modules"] if i["module"] == "switcher"][-1]
        self.assertNotEqual(second["id"], inst["id"])
        simple = self.run_mod("remove", second["id"])
        self.assertEqual(len([i for i in simple["active"]["modules"] if i["module"] == "switcher"]), 1)
        simple = self.run_mod("move", "switcher", "up")
        ids = [i["module"] for i in simple["active"]["modules"]]
        self.assertLess(ids.index("switcher"), len(ids) - 1)
        simple = self.run_mod("toggle", "switcher")
        self.assertNotIn("switcher", [i["module"] for i in simple["active"]["modules"]])

    def test_custom_view_and_configure_and_button(self):
        created = self.run_mod("view", "create", "mine", "My View")
        self.assertEqual(created["activeView"], "mine")
        self.assertTrue(any(v["id"] == "mine" for v in created["views"]))
        added = self.run_mod("add", "music")
        inst = next(i for i in added["active"]["modules"] if i["module"] == "music")
        cfg = self.run_mod("configure", inst["id"], '{"limit": 3}')
        inst = next(i for i in cfg["active"]["modules"] if i["id"] == inst["id"])
        self.assertEqual(inst["config"], {"limit": 3})
        btn = self.run_mod("button", "leftTop", "switcher")
        self.assertEqual(btn["active"]["buttons"]["leftTop"], "switcher")
        selected = self.run_mod("view", "select", "simple")
        self.assertEqual(selected["activeView"], "simple")
        simple = next(v for v in selected["views"] if v["id"] == "simple")
        self.assertFalse(simple["overridden"])

    def test_widget_is_a_module_instance(self):
        data = self.run_mod("toggle", "widget:Clock")
        self.assertTrue(any(i["module"] == "widget:Clock" for i in data["active"]["modules"]))
        data = self.run_mod("toggle", "widget:Clock")
        self.assertFalse(any(i["module"] == "widget:Clock" for i in data["active"]["modules"]))

    def test_discovers_extension_modules(self):
        ext = self.config / "extensions" / "hello"
        ext.mkdir(parents=True)
        (ext / "manifest.json").write_text(json.dumps({
            "name": "Hello Module", "description": "A third party module",
            "glyph": "★", "color": "#ff00aa",
            "entryPoints": {"island": "Module.qml"},
        }), encoding="utf-8")
        (ext / "Module.qml").write_text("import QtQuick\nText { text: 'hello' }\n", encoding="utf-8")
        data = self.run_mod("list")
        entry = next(m for m in data["catalog"] if m["id"] == "ext:hello")
        self.assertEqual(entry["title"], "Hello Module")
        self.assertEqual(entry["category"], "extensions")
        self.assertTrue(entry["module"].endswith("Module.qml"))
        self.assertIn("ext:hello", [m["id"] for m in data["catalog"]])
        added = self.run_mod("add", "ext:hello")
        self.assertTrue(any(i["module"] == "ext:hello" for i in added["active"]["modules"]))

    def test_discovers_calendar_only_extension(self):
        ext = self.config / "extensions" / "agenda"
        ext.mkdir(parents=True)
        (ext / "manifest.json").write_text(json.dumps({
            "name": "Agenda Source",
            "entryPoints": {"calendar": "Calendar.qml"},
        }), encoding="utf-8")
        (ext / "Calendar.qml").write_text("import QtQuick\nItem {}\n", encoding="utf-8")
        data = self.run_mod("list")
        entry = next(m for m in data["catalog"] if m["id"] == "ext:agenda")
        self.assertEqual(entry["title"], "Agenda Source")
        self.assertTrue(entry["calendar"].endswith("Calendar.qml"))
        self.assertNotIn("module", entry)

    def test_discovers_agents_only_extension(self):
        ext = self.config / "extensions" / "providers"
        ext.mkdir(parents=True)
        (ext / "manifest.json").write_text(json.dumps({
            "name": "My Provider",
            "entryPoints": {"agents": "Agents.qml"},
        }), encoding="utf-8")
        (ext / "Agents.qml").write_text("import QtQuick\nItem {}\n", encoding="utf-8")
        data = self.run_mod("list")
        entry = next(m for m in data["catalog"] if m["id"] == "ext:providers")
        self.assertEqual(entry["title"], "My Provider")
        self.assertTrue(entry["agents"].endswith("Agents.qml"))
        self.assertNotIn("module", entry)

    def test_rejects_agents_entry_outside_extension(self):
        ext = self.config / "extensions" / "escape-agents"
        ext.mkdir(parents=True)
        (self.config / "outside.qml").write_text("import QtQuick\nItem {}\n", encoding="utf-8")
        (ext / "manifest.json").write_text(json.dumps({
            "name": "Escape Agents",
            "entryPoints": {"agents": "../outside.qml"},
        }), encoding="utf-8")
        data = self.run_mod("list")
        self.assertNotIn("ext:escape-agents", [m["id"] for m in data["catalog"]])

    def test_rejects_calendar_entry_outside_extension(self):
        ext = self.config / "extensions" / "escape"
        ext.mkdir(parents=True)
        (self.config / "outside.qml").write_text("import QtQuick\nItem {}\n", encoding="utf-8")
        (ext / "manifest.json").write_text(json.dumps({
            "name": "Escape",
            "entryPoints": {"calendar": "../outside.qml"},
        }), encoding="utf-8")
        data = self.run_mod("list")
        self.assertNotIn("ext:escape", [m["id"] for m in data["catalog"]])

    def test_extension_scaffold_is_added_to_simple_view(self):
        tool = ROOT / "platform" / "extension"
        result = subprocess.run([str(tool), "new", "demo", "Demo Module"], capture_output=True, text=True, env=self.env)
        self.assertEqual(result.returncode, 0, result.stderr)
        folder = self.config / "extensions" / "demo"
        self.assertTrue((folder / "Module.qml").is_file())
        self.assertTrue((folder / "BarWidget.qml").is_file())
        data = self.run_mod("list")
        entry = next(m for m in data["catalog"] if m["id"] == "ext:demo")
        self.assertEqual(entry["title"], "Demo Module")
        self.assertTrue(any(i["module"] == "ext:demo" for i in data["active"]["modules"]))


if __name__ == "__main__":
    unittest.main(verbosity=2)
