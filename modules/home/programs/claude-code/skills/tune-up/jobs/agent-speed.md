# compute and tools

Both jobs read the history of agents working in this repo, find what they waited on, and run the win loop on it. They ask different questions:

- **`compute`**: where were agents short of CPU, memory, disk or a free slot? Make the work need less. PR label: `COMPUTE WINS`.
- **`tools`**: which tool calls were slow, and which could be ten times faster? PR label: `TOOL CALL WINS`.

Read [`../references/transcripts.md`](../references/transcripts.md) first. It covers where history lives and the script that ranks calls by time.

## Baseline

Run the script for this repo over the last 30 days, on every machine the user works on. Then:

- **`tools`**: take the labels that cost the most hours, open a few sessions for each, and learn what the call was doing and why the agent needed it.
- **`compute`**: search the transcripts for the signs of a starved machine: out-of-memory kills, timeouts, "too many open files", jobs that queued longer than they ran, the same suite running in several worktrees at once, one command whose time varies several-fold. Then run the heaviest commands three times each and record peak memory and CPU time: `/usr/bin/time -v`, `nix shell nixpkgs#time -c time -v` on NixOS, `/usr/bin/time -l` on macOS.

## Where to hunt

- **Work that need not happen**: full suites where one file changed, a type check of the whole repo per edit, installs in every new worktree, a build repeated because nothing cached it.
- **Work done several times**: the same install, build or download in each worktree. Share a store, a cache or a build.
- **Work that is too heavy**: workers set to the number of cores when five agents run at once, watchers and dev servers left running, a debug build where a check would do.
- **Answers that are too big or too slow to get**: a command that prints thousands of lines, a search without an index, one request per item where one call returns them all, a fixed `sleep` where the tool could wait for the event.
- **Calls that fail first**: a high failure count on one label means agents guess wrong every time. A better error message, a wrapper script or a line in `AGENTS.md` fixes it for all of them.
- **Instructions that cause it**: a rule in `CLAUDE.md`, a skill or a hook that makes every agent run the slow thing.

A win shows up in the history of future sessions too. Name the label and its median today in the PR, so that the next run of this job can check it.
