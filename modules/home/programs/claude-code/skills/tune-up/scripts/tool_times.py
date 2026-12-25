#!/usr/bin/env python3
"""Rank the tool calls in local agent transcripts by the time they took.

Reads the JSONL transcripts of Claude Code, Codex and pi. A call's time runs
from the record that made it to the record that answered it, so it includes any
wait for approval, and calls made in parallel each count in full.
"""

import argparse
import json
import re
import statistics
import time
from collections import defaultdict
from collections.abc import Iterator
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path

TRANSCRIPT_ROOTS = (
    ".claude/projects",
    ".codex/sessions",
    ".codex/archived_sessions",
    ".pi/agent/sessions",
)

SECONDS_PER_DAY = 86400

RELEVANT = ("tool_use", "tool_result", "_call", "toolCall", "toolResult", '"cwd"')
"""Substrings of every record this script reads; other lines are skipped unparsed."""

WAITS = re.compile(r"ask_?user|wait|sleep|monitor|wakeup", re.IGNORECASE)
"""Tools that block on a person, another agent or a clock by design."""

CODEX_COMMAND = re.compile(r"""\bcmd:\s*(["'`])(.*?)(?<!\\)\1""", re.DOTALL)
CODEX_FAILURE = re.compile(r'exit_code\\*":\s*[1-9]')
SLEEPS = re.compile(r"\bsleep\s+[\d.$]")
ASSIGNMENT = re.compile(r"^\w+=\S*$")
SUBCOMMAND = re.compile(r"^[a-z][\w:-]*$")


@dataclass(frozen=True)
class Start:
    """A tool call as the agent made it."""

    call_id: str
    label: str


@dataclass(frozen=True)
class End:
    """The answer to a tool call."""

    call_id: str
    failed: bool


@dataclass(frozen=True)
class Call:
    """One finished tool call."""

    label: str
    seconds: float
    failed: bool


def command_head(command: str) -> str:
    """Shorten a shell command to its program and subcommand.

    Args:
        command: The command line as the agent wrote it.

    Returns:
        The first program that is not `cd`, with its subcommand when it has
        one, or an empty string when the line holds no program.
    """
    for part in re.split(r"&&|\|\||[;|\n]", command):
        words = [word for word in part.split() if not ASSIGNMENT.match(word)]
        if not words or words[0] in ("cd", "set", "export") or words[0].startswith("#"):
            continue
        program = words[0].rsplit("/", 1)[-1]
        has_subcommand = len(words) > 1 and SUBCOMMAND.match(words[1])
        return f"{program} {words[1]}" if has_subcommand else program
    return ""


def label_for(name: str, arguments: object) -> str:
    """Name a call by its tool and, for shell tools, the command it ran.

    Args:
        name: The tool's name.
        arguments: The call's input: an object, or Codex's source string.

    Returns:
        A label such as `Bash: git status` or `Read`. One that sleeps along
        the way ends in `(sleeps)`.
    """
    command = ""
    if isinstance(arguments, dict):
        script = arguments.get("code") if arguments.get("language") == "shell" else ""
        command = arguments.get("command") or arguments.get("cmd") or script or ""
    elif isinstance(arguments, str) and (match := CODEX_COMMAND.search(arguments)):
        command = match.group(2)
    if isinstance(command, list):
        command = " ".join(str(word) for word in command)
    if not isinstance(command, str):
        return name
    head = command_head(command)
    label = f"{name}: {head}" if head else name
    return f"{label} (sleeps)" if SLEEPS.search(command) else label


def blocks(message: object) -> list[dict]:
    """List the content blocks of a message.

    Args:
        message: A transcript message, or anything else found in its place.

    Returns:
        The blocks that are objects; empty when the content is plain text.
    """
    content = message.get("content") if isinstance(message, dict) else None
    return [block for block in content if isinstance(block, dict)] if isinstance(content, list) else []


def claude_events(record: dict) -> Iterator[Start | End]:
    """Read the tool calls and answers in a Claude Code record.

    Args:
        record: One parsed transcript line.

    Yields:
        A `Start` per tool call and an `End` per tool result.
    """
    if record.get("type") not in ("assistant", "user"):
        return
    for block in blocks(record.get("message")):
        if block.get("type") == "tool_use":
            yield Start(block["id"], label_for(block["name"], block.get("input")))
        elif block.get("type") == "tool_result":
            yield End(block["tool_use_id"], bool(block.get("is_error")))


def codex_events(record: dict) -> Iterator[Start | End]:
    """Read the tool call or answer in a Codex record.

    Args:
        record: One parsed transcript line.

    Yields:
        At most one `Start` or `End`.
    """
    payload = record.get("payload")
    if record.get("type") != "response_item" or not isinstance(payload, dict):
        return
    kind, call_id = str(payload.get("type")), payload.get("call_id")
    if not call_id:
        return
    if kind.endswith("_call_output"):
        yield End(call_id, bool(CODEX_FAILURE.search(json.dumps(payload.get("output")))))
    elif kind.endswith("_call"):
        arguments = payload.get("input") or payload.get("action") or payload.get("arguments")
        yield Start(call_id, label_for(payload.get("name") or kind, arguments))


def pi_events(record: dict) -> Iterator[Start | End]:
    """Read the tool calls or answer in a pi record.

    Args:
        record: One parsed transcript line.

    Yields:
        A `Start` per tool call, or one `End` for a tool result.
    """
    message = record.get("message")
    if record.get("type") != "message" or not isinstance(message, dict):
        return
    if message.get("role") == "toolResult":
        yield End(message["toolCallId"], bool(message.get("isError")))
        return
    for block in blocks(message):
        if block.get("type") == "toolCall":
            yield Start(block["id"], label_for(block["name"], block.get("arguments")))


def records(path: Path) -> Iterator[dict]:
    """Parse the lines of a transcript that can hold a call or a folder.

    Args:
        path: The JSONL transcript.

    Yields:
        Each parsed record. A line cut off by a crash is skipped.
    """
    with path.open(encoding="utf-8", errors="replace") as lines:
        for line in lines:
            if not any(marker in line for marker in RELEVANT):
                continue
            try:
                record = json.loads(line)
            except json.JSONDecodeError:
                continue
            if isinstance(record, dict):
                yield record


def folder_of(record: dict) -> str | None:
    """Find the working directory a record names.

    Args:
        record: One parsed transcript line.

    Returns:
        The directory, or `None` when the record names none.
    """
    payload = record.get("payload")
    return record.get("cwd") or (payload.get("cwd") if isinstance(payload, dict) else None)


def calls_in(path: Path, folder: str, oldest: float, seen: set[str]) -> Iterator[Call]:
    """Pair the calls of one transcript with their answers.

    Args:
        path: The JSONL transcript.
        folder: Text the working directory must contain; empty takes all.
        oldest: Unix time before which records are left out.
        seen: Ids of calls already counted, added to as calls finish. A
            resumed or forked session repeats the calls it started from.

    Yields:
        Each finished call that ran in a matching folder.
    """
    open_calls: dict[str, tuple[str, float]] = {}
    current = ""
    for record in records(path):
        current = folder_of(record) or current
        stamp = record.get("timestamp")
        if folder not in current or not isinstance(stamp, str):
            continue
        at = datetime.fromisoformat(stamp).timestamp()
        if at < oldest:
            continue
        for read in (claude_events, codex_events, pi_events):
            for event in read(record):
                if isinstance(event, Start):
                    open_calls[event.call_id] = (event.label, at)
                elif event.call_id in open_calls and event.call_id not in seen:
                    label, started = open_calls.pop(event.call_id)
                    seen.add(event.call_id)
                    yield Call(label, max(at - started, 0.0), event.failed)


def collect(home: Path, days: float, folder: str) -> list[Call]:
    """Gather the calls of every recent transcript under a home directory.

    Args:
        home: The home directory that holds the agents' folders.
        days: How far back to look.
        folder: Text the working directory must contain; empty takes all.

    Returns:
        The finished calls, each counted once.
    """
    oldest = time.time() - days * SECONDS_PER_DAY
    paths = sorted(
        path
        for root in TRANSCRIPT_ROOTS
        for path in (home / root).rglob("*.jsonl")
        if path.stat().st_mtime >= oldest
    )
    seen: set[str] = set()
    return [call for path in paths for call in calls_in(path, folder, oldest, seen)]


def table(calls: list[Call], top: int) -> str:
    """Rank labels by the total time their calls took.

    Args:
        calls: The calls to rank.
        top: How many labels to show.

    Returns:
        A Markdown table, with a last line for the labels it leaves out.
    """
    groups: dict[str, list[Call]] = defaultdict(list)
    for call in calls:
        groups[call.label].append(call)
    ranked = sorted(groups.items(), key=lambda item: -sum(call.seconds for call in item[1]))
    rows = ["| Hours | Calls | Failed | p50 s | p95 s | Max s | Call |", "|--:|--:|--:|--:|--:|--:|---|"]
    for label, group in ranked[:top]:
        seconds = sorted(call.seconds for call in group)
        p95 = seconds[min(len(seconds) - 1, int(len(seconds) * 0.95))]
        failed = sum(call.failed for call in group)
        rows.append(
            f"| {sum(seconds) / 3600:.2f} | {len(group)} | {failed} | {statistics.median(seconds):.1f} "
            f"| {p95:.1f} | {seconds[-1]:.0f} | `{label}` |"
        )
    rest = [call.seconds for _, group in ranked[top:] for call in group]
    if rest:
        rows.append(f"\n{len(ranked) - top} more labels: {len(rest)} calls, {sum(rest) / 3600:.2f} hours.")
    return "\n".join(rows)


def main() -> None:
    """Parse the arguments and print the two rankings."""
    parser = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    parser.add_argument("--days", type=float, default=30, help="how far back to look (default: 30)")
    parser.add_argument("--folder", default="", help="only calls whose working directory contains this text")
    parser.add_argument("--top", type=int, default=40, help="labels to show per table (default: 40)")
    parser.add_argument("--home", type=Path, default=Path.home(), help="home directory to read (default: yours)")
    options = parser.parse_args()
    calls = collect(options.home, options.days, options.folder)
    waits = [call for call in calls if WAITS.search(call.label)]
    work = [call for call in calls if not WAITS.search(call.label)]
    print(f"## Work: {len(work)} calls\n\n{table(work, options.top)}\n")
    print(f"## Waiting by design: {len(waits)} calls\n\n{table(waits, options.top)}")


if __name__ == "__main__":
    main()
