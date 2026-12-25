# history

Every coding agent the user runs, on every machine they run it on, keeps at least 180 days of transcripts.

1. **List** the machines and the agents on each. Read [`../references/transcripts.md`](../references/transcripts.md) for where the known ones keep history, and look for others (Antigravity, Gemini CLI, Cursor, OpenCode) by their config folders. Done when every machine is checked or named as unreachable.
2. **Read** each agent's retention setting, the date of its oldest main session and the size of its folder. Leave out sub-agent files, which can outlive the session they belong to. An unset value means the default applies, and Claude Code's default deletes after 30 days.
3. **Check the disk.** Take what the last 30 days added, times six, and compare it with the free space plus what the folder holds now. When it doesn't fit, offer a shorter period for that machine or something to clear.
4. **Propose** the change at its source. When a dotfiles repo, Nix or another tool writes the config, edit it there: a hand edit is lost at the next deploy. Set 180 days or more, and leave agents that never delete as they are.
5. **Apply** after the user's yes, then read the setting back on each machine.

Done when every reachable machine reports the new value. The report is one table: machine, agent, before, after, oldest main session, size. Transcripts that were already deleted are gone; say from which date history is complete.
