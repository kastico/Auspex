#!/usr/bin/env python3
# Contract tests for the agent session readers in platform/agents.
# Run: python3 tests/test_agents.py
import contextlib
import importlib.machinery
import importlib.util
import io
import json
import os
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AGENTS = ROOT / "platform" / "agents"


def load_agents():
    loader = importlib.machinery.SourceFileLoader("auspex_agents", str(AGENTS))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class AgentsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name)
        self.mod = load_agents()
        self.mod.HOME = str(self.home)
        self.mod.XDG_DATA = str(self.home / ".local" / "share")
        self.now = time.time()
        self.cwd = "/tmp/proj"
        self._old_config = os.environ.get("XDG_CONFIG_HOME")
        os.environ["XDG_CONFIG_HOME"] = str(self.home / "config")

    def tearDown(self):
        if self._old_config is None:
            os.environ.pop("XDG_CONFIG_HOME", None)
        else:
            os.environ["XDG_CONFIG_HOME"] = self._old_config
        self.tmp.cleanup()

    def write_jsonl(self, path, entries, old=False):
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("w", encoding="utf-8") as f:
            for entry in entries:
                f.write(json.dumps(entry) + "\n")
        stamp = self.now - (600 if old else 5)
        os.utime(path, (stamp, stamp))
        return path

    def test_claude_reads_prompt_tool_model_and_tokens(self):
        folder = self.home / ".claude" / "projects" / "-tmp-proj"
        path = self.write_jsonl(folder / "session.jsonl", [
            {"type": "user", "message": {"role": "user", "content": "Please fix the build"}},
            {"type": "assistant", "message": {
                "role": "assistant", "model": "claude-sonnet-4",
                "content": [{"type": "tool_use", "name": "Read", "input": {"file_path": "/tmp/proj/AGENTS.md"}}],
                "usage": {"output_tokens": 12},
            }},
        ])
        detail = self.mod.claude_session(self.cwd, self.now - 120, self.now)
        self.assertIsNotNone(detail)
        self.assertEqual(detail["prompt"], "Please fix the build")
        self.assertEqual(detail["action"], "Read AGENTS.md")
        self.assertEqual(detail["model"], "claude-sonnet-4")
        self.assertEqual(detail["tokens_out"], 12)
        self.assertEqual(detail["status"], "working")
        self.assertEqual(detail["session"], str(path))
        self.assertIn("Read AGENTS.md", detail["activity"])
        self.assertIn("/tmp/proj/AGENTS.md", detail["files"])

        self.write_jsonl(path, [
            {"type": "user", "message": {"role": "user", "content": "Please fix the build"}},
            {"type": "assistant", "message": {
                "role": "assistant", "model": "claude-sonnet-4",
                "stop_reason": "end_turn",
                "content": [{"type": "text", "text": "Fixed the failing test."}],
                "usage": {"output_tokens": 5},
            }},
        ])
        detail = self.mod.claude_session(self.cwd, self.now - 120, self.now)
        self.assertEqual(detail["status"], "done")
        self.assertEqual(detail["action"], "Fixed the failing test.")
        self.assertEqual(detail["summary"], "Fixed the failing test.")

        self.write_jsonl(path, [
            {"type": "user", "message": {"role": "user", "content": "Pick one"}},
            {"type": "assistant", "message": {
                "role": "assistant", "model": "claude-sonnet-4",
                "content": [{"type": "tool_use", "name": "AskUserQuestion", "input": {}}],
            }},
        ])
        detail = self.mod.claude_session(self.cwd, self.now - 120, self.now)
        self.assertEqual(detail["status"], "attention")

    def test_codex_reads_session_meta_shell_call_and_tokens(self):
        path = self.write_jsonl(
            self.home / ".codex" / "sessions" / "2026" / "12" / "21" / "rollout-x.jsonl",
            [
                {"type": "session_meta", "payload": {"id": "x", "cwd": self.cwd}},
                {"type": "turn_context", "payload": {"cwd": self.cwd, "model": "gpt-5-codex"}},
                {"type": "response_item", "payload": {
                    "type": "message", "role": "user",
                    "content": [{"type": "input_text", "text": "list the repo"}]}},
                {"type": "response_item", "payload": {
                    "type": "function_call", "name": "shell",
                    "arguments": "{\"command\":\"ls -la\"}"}},
                {"type": "event_msg", "payload": {
                    "type": "token_count",
                    "info": {"total_token_usage": {"input_tokens": 100, "output_tokens": 77}}}},
            ])
        detail = self.mod.codex_session(self.cwd, self.now - 120, self.now)
        self.assertIsNotNone(detail)
        self.assertEqual(detail["prompt"], "list the repo")
        self.assertEqual(detail["action"], "Run ls -la")
        self.assertEqual(detail["model"], "gpt-5-codex")
        self.assertEqual(detail["tokens_out"], 77)
        self.assertEqual(detail["status"], "working")

        with path.open("a", encoding="utf-8") as f:
            f.write(json.dumps({"type": "event_msg", "payload": {"type": "task_complete"}}) + "\n")
        detail = self.mod.codex_session(self.cwd, self.now - 120, self.now)
        self.assertEqual(detail["status"], "done")

    def test_copilot_and_cursor_generic_jsonl(self):
        self.write_jsonl(
            self.home / ".copilot" / "session-state" / "s1" / "events.jsonl",
            [
                {"role": "user", "content": "Explain this repo", "cwd": self.cwd},
                {"role": "assistant", "model": "gpt-4.1", "tool_calls": [
                    {"function": {"name": "read_file", "arguments": "{\"path\":\"/tmp/proj/README.md\"}"}}]},
                {"role": "assistant", "content": "Here is the summary.", "usage": {"output_tokens": 9}},
            ])
        copilot = self.mod.copilot_session(self.cwd, self.now - 60, self.now)
        self.assertIsNotNone(copilot)
        self.assertEqual(copilot["prompt"], "Explain this repo")
        self.assertEqual(copilot["action"], "Read README.md")
        self.assertEqual(copilot["model"], "gpt-4.1")
        self.assertEqual(copilot["tokens_out"], 9)

        self.write_jsonl(
            self.home / ".cursor" / "chats" / "c1" / "chat.jsonl",
            [
                {"role": "user", "content": [{"type": "text", "text": "Add tests"}], "cwd": self.cwd},
                {"role": "assistant", "content": [
                    {"type": "tool_use", "name": "edit", "input": {"path": "x.py"}}]},
            ])
        cursor = self.mod.cursor_session(self.cwd, self.now - 60, self.now)
        self.assertIsNotNone(cursor)
        self.assertEqual(cursor["prompt"], "Add tests")
        self.assertEqual(cursor["action"], "Edit x.py")
        self.assertEqual(cursor["status"], "working")
        self.assertIsNone(self.mod.cursor_session("/nowhere", self.now - 60, self.now))

    def test_main_reports_claude_and_cursor_processes(self):
        folder = self.home / ".claude" / "projects" / "-tmp-proj"
        self.write_jsonl(folder / "session.jsonl", [
            {"type": "user", "message": {"role": "user", "content": "hello"}},
            {"type": "assistant", "message": {
                "role": "assistant", "model": "claude-opus-4",
                "content": [{"type": "tool_use", "name": "Bash", "input": {"command": "git status"}}],
            }},
        ])
        now = self.now
        procs = {
            1001: {"pid": 1001, "comm": "claude", "state": "S", "ppid": 1,
                   "starttime": 0, "args": ["claude"]},
            1002: {"pid": 1002, "comm": "node", "state": "S", "ppid": 1,
                   "starttime": 0, "args": [os.path.join(str(self.home), "bin", "cursor-agent"), "chat"]},
        }
        self.mod.proc_table = lambda: procs
        self.mod.boot_time = lambda: now
        self.mod.hypr_window_pids = lambda: set()
        self.mod.os.readlink = lambda path: self.cwd
        self.mod.AGENTS["cursor"] = ("cursor", "Cursor")
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            self.mod.main()
        agents = {item["id"]: item for item in json.loads(output.getvalue())["agents"]}
        self.assertIn("claude", agents)
        self.assertEqual(agents["claude"]["action"], "Run git status")
        self.assertEqual(agents["claude"]["model"], "claude-opus-4")
        self.assertIn("cursor", agents)
        self.assertTrue(agents["claude"]["key"].startswith("claude:"))
        self.assertIn("Run git status", agents["claude"]["activity"])
        self.assertTrue(agents["claude"].get("color"))
        self.assertTrue(agents["cursor"].get("color"))
        self.assertNotEqual(agents["claude"]["color"], agents["cursor"]["color"])
        first_colors = {k: agents[k]["color"] for k in agents}
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            self.mod.main()
        again = {item["key"]: item["color"] for item in json.loads(output.getvalue())["agents"]}
        for item in agents.values():
            self.assertEqual(again[item["key"]], first_colors[item["id"]])

    def test_color_override_is_per_instance_and_persists(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.mod.main(["color", "pi:one", "#30d158"])
        self.assertTrue(json.loads(out.getvalue())["ok"])
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.mod.main(["color", "claude:two", "#bf5af2"])
        self.assertTrue(json.loads(out.getvalue())["ok"])
        self.assertEqual(self.mod.load_colors(), {"pi:one": "#30d158", "claude:two": "#bf5af2"})
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.mod.main(["color", "pi:one", "auto"])
        self.assertTrue(json.loads(out.getvalue())["ok"])
        self.assertEqual(self.mod.load_colors(), {"claude:two": "#bf5af2"})
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.mod.main(["color", "pi:one", "not-a-color"])
        self.assertFalse(json.loads(out.getvalue())["ok"])
        self.assertEqual(self.mod.load_colors(), {"claude:two": "#bf5af2"})

    def test_reply_rejects_empty_text_and_bad_pid(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.mod.main(["reply", "1234", "  "])
        data = json.loads(out.getvalue())
        self.assertFalse(data["ok"])
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.mod.main(["reply", "not-a-pid", "hello"])
        self.assertFalse(json.loads(out.getvalue())["ok"])
        self.assertEqual(self.mod.reply(1234, ""), {"ok": False, "error": "empty reply"})
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.mod.main(["interrupt", "not-a-pid"])
        self.assertFalse(json.loads(out.getvalue())["ok"])
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.mod.main(["interrupt"])
        self.assertFalse(json.loads(out.getvalue())["ok"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
