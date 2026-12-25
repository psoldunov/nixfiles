# Transcripts

Where coding agents keep their history, and how to get answers out of it. Checked 2026-12-25.

| Agent | Transcripts | Kept for |
|---|---|---|
| Claude Code | `~/.claude/projects/<folder>/<session>.jsonl`, sub-agents in `<session>/subagents/` | 30 days, then deleted. `cleanupPeriodDays` in `settings.json` changes it |
| Codex | `~/.codex/sessions/<year>/<month>/<day>/*.jsonl`, archived ones in `~/.codex/archived_sessions/` | no age limit found |
| pi | `~/.pi/agent/sessions/<folder>/*.jsonl` | no age limit found |

For any other agent the user runs, look up its history folder and retention setting in its own docs.

They run to gigabytes, so query them with a script and open single sessions only to understand what a number means. A host that is asleep or offline has history too: name it as missing.

## Slow and failing calls

`scripts/tool_times.py` ranks tool calls by total time across all three agents, with counts, failures, median and 95th percentile:

```bash
python3 <this skill's folder>/scripts/tool_times.py --days 30 --folder my-repo
```

`--folder` keeps the calls whose working directory contains that text. It needs Python 3.11 or later. For another machine, pipe it in: `ssh <host> python3 - --days 30 < <path to the script>`.

Read its numbers with three things in mind:

- A call's time includes any wait for the user's approval. A maximum far above the 95th percentile is usually a person who was away.
- Parallel calls each count in full, so the hours add up to more than the time that passed.
- Calls that block by design, such as waiting for a sub-agent or a command that sleeps, have a table of their own. Look inside them: what were they waiting for? A queued command that outlasts its call's time limit has the rest of its time there too.

## Mistakes that repeat

Signals worth searching for, strongest first:

- The user corrects the agent: "no", "I said", "stop", "again", "why did you", an interrupted turn, or the same request typed twice.
- The same call fails, then runs again with a small change, several times in a row.
- A hook, a permission or a tool refuses the same thing session after session.
- Work is undone: a revert, a `git checkout` of a file just written, a PR closed unmerged.

Group what you find by cause and count sessions, not lines. A mistake in one session is an accident. Three or more sessions make a pattern.
