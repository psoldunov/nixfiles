# evals

Failures that keep happening in real sessions become a test bench, and the prompts, skills and tools get changed until it passes.

## 1. Collect failures

Mine the history of every machine with [`../references/transcripts.md`](../references/transcripts.md). For each pattern write down what the user wanted, what the agent did, what it should have done, how many sessions show it, and which instruction, skill or tool was involved.

Done when the patterns are ranked by sessions affected. Show the user the list and go on with the top ten without waiting for an answer.

## 2. Build the bench

It lives in the repo that owns the prompts and skills, in its `evals/` folder or wherever that repo already keeps such things.

- **The setup under test** is a folder of plain files: system prompt additions, `CLAUDE.md` or `AGENTS.md`, skills, hooks and tool definitions. Editing a file there is all it takes to try a change.
- **A case** is one small file: the starting repo state, the prompt, the check, and where the mistake came from. Three kinds: **bad** reproduces a mistake, **guard** protects behaviour that is right today, **control** is ordinary work.
- **A check** reads what the agent did: which tools it called and with what, which files changed, what the last message says. Use a model as judge only for what code can't check.
- **Scrub** every case. Rebuild the situation with made-up names and files.

Run cases on the agent the failures came from, so that the harness's own prompt and tools are part of the test. For Claude Code:

- `claude -p` uses the user's subscription. `--bare` never reads that login and needs an API key, and its docs announce it as the future default for `-p`, so check which login a run used before you start hundreds.
- Without `--bare`, a run also loads the user's own settings, hooks and memory. Use `--setting-sources`, `--settings` and `--plugin-dir` to load the setup under test and nothing else, and prove it with a case that asks the agent which skills it has.
- Ensemblr refuses `claude -p` in an agent's shell. There, write the runner as a script and give the user the one command that starts it, or run each case as a Session.
- Give each run a throwaway copy of its repo state, with nothing in reach that it could publish or delete.

## 3. Reproduce

Run every bad case at least three times on today's setup. It must fail the way it failed for the user. Fix a case that passes, or drop it: it tests nothing.

Done when each bad case fails in most runs for the recorded reason, and each guard and control passes. That is the baseline score.

## 4. Improve

Set aside a third of the bad cases and don't look at them while you work. On the rest:

1. Pick the failure that affects the most sessions and find the instruction or tool behind it.
2. Change one thing. Removing or sharpening a rule often beats adding one.
3. Run that case, then all guards and controls. Keep the change when the case improves and nothing else gets worse.

When a limit resets at a known time, spend it on the most frequent failures first, with as many runs in parallel as the machine and the rate limit allow.

Stop when two rounds in a row improve nothing. Then run the cases you set aside: a score that rose only on the cases you worked on means the setup learned the test.

## 5. Report

One PR with the bench and the improved setup. Give the score before and after for each case and for the set-aside group, the changes that raised it, the changes that didn't, and the failures that stay open. Name the command that runs the bench.
