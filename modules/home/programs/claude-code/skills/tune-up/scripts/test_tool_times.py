"""Tests for tool_times. Run: python3 -m unittest discover -s <this folder>."""

import json
import tempfile
import unittest
from pathlib import Path

from tool_times import WAITS, Call, collect, command_head, label_for


def write(home: Path, name: str, *records: dict) -> None:
    """Write a transcript under a fake home directory.

    Args:
        home: The fake home directory.
        name: The transcript's path, relative to `home`.
        records: The records to write, one per line.
    """
    path = home / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(json.dumps(record) for record in records))


def at(second: int) -> str:
    """Build a transcript timestamp.

    Args:
        second: Seconds past a fixed minute.

    Returns:
        The timestamp in the transcripts' format.
    """
    return f"2026-12-25T10:00:{second:02d}.000Z"


CLAUDE = (
    {"type": "assistant", "timestamp": at(0), "cwd": "/work/app", "message": {"content": [
        {"type": "tool_use", "id": "a", "name": "Bash", "input": {"command": "cd /work && CI=1 pnpm test --run"}}]}},
    {"type": "user", "timestamp": at(9), "cwd": "/work/app", "message": {"content": [
        {"type": "tool_result", "tool_use_id": "a", "is_error": True}]}},
)
CODEX = (
    {"type": "session_meta", "timestamp": at(0), "payload": {"cwd": "/work/app"}},
    {"type": "response_item", "timestamp": at(1), "payload": {
        "type": "custom_tool_call", "call_id": "b", "name": "exec",
        "input": 'text(await tools.exec_command({cmd:"cargo build --release"}))'}},
    {"type": "response_item", "timestamp": at(21), "payload": {
        "type": "custom_tool_call_output", "call_id": "b", "output": [{"text": '{"exit_code":0}'}]}},
)
PI = (
    {"type": "session", "timestamp": at(0), "cwd": "/work/other"},
    {"type": "message", "timestamp": at(2), "message": {"role": "assistant", "content": [
        {"type": "toolCall", "id": "c", "name": "read", "arguments": {"path": "x"}}]}},
    {"type": "message", "timestamp": at(3), "message": {"role": "toolResult", "toolCallId": "c", "isError": False}},
)


class ToolTimes(unittest.TestCase):
    """Reading the three transcript formats."""

    def setUp(self) -> None:
        """Write one transcript per agent, and a fork that repeats Claude's."""
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.home = Path(folder.name)
        write(self.home, ".claude/projects/app/one.jsonl", *CLAUDE)
        write(self.home, ".claude/projects/app/fork.jsonl", *CLAUDE)
        write(self.home, ".codex/sessions/2026/two.jsonl", *CODEX)
        write(self.home, ".pi/agent/sessions/three.jsonl", *PI)

    def test_reads_every_agent_and_counts_a_forked_call_once(self) -> None:
        self.assertCountEqual(collect(self.home, 3650, ""), [
            Call("Bash: pnpm test", 9.0, True),
            Call("exec: cargo build", 20.0, False),
            Call("read", 1.0, False),
        ])

    def test_folder_keeps_only_matching_calls(self) -> None:
        self.assertEqual(collect(self.home, 3650, "/work/other"), [Call("read", 1.0, False)])

    def test_days_leaves_out_older_calls_in_a_recent_file(self) -> None:
        self.assertEqual(collect(self.home, -1, ""), [])
        old = tuple({**record, "timestamp": record["timestamp"].replace("2026", "2006")} for record in CLAUDE)
        write(self.home, ".claude/projects/app/old.jsonl", *(
            json.loads(json.dumps(record).replace('"a"', '"old"')) for record in old))
        self.assertEqual(len(collect(self.home, 3650, "")), 3)

    def test_a_command_that_sleeps_counts_as_waiting(self) -> None:
        polling = "for i in 1 2; do sleep 30; done"
        self.assertRegex(label_for("Bash", {"command": polling}), WAITS)
        self.assertRegex(label_for("ctx_execute", {"language": "shell", "code": polling}), WAITS)
        self.assertNotRegex(label_for("Bash", {"command": "git status"}), WAITS)

    def test_command_head_drops_paths_and_flags(self) -> None:
        self.assertEqual(command_head("/usr/bin/git -C /x status"), "git")
        self.assertEqual(command_head("cd /x"), "")


if __name__ == "__main__":
    unittest.main()
