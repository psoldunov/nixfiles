# Claude Code config is declarative

NixOS and home-manager own `~/.claude/`. Never hand-edit nix-managed files
there: the next rebuild overwrites them.

- Edit `~/.nixfiles/modules/home/programs/claude-code/` instead, then run
  `rebuild_system`. The `CLAUDE.md` in that folder has the full details.
- Still writable: `~/.claude/settings.json`, which each rebuild deep-merges
  the nix settings into (copy a CLI change into `settings.nix` to keep it),
  plus `projects/`, `plans/`, `plugins/cache/`, sessions, history and
  credentials.

# Cloudflare

MCP IS AVAILABLE FOR ALL CLOUDFLARE NEEDS. The `cloudflare-api` server
(`search()`, `execute()`, `docs()`) reaches the whole Cloudflare API: DNS,
Zero Trust tunnels, Workers, R2 and the rest. Use it instead of asking the
user to click through the dashboard or hunting for tokens on the hosts.

- Its tools load only in sessions started after the `/mcp` OAuth sign-in. If
  they are missing, spawn a fresh agent for the Cloudflare work; if that one
  lacks them too, ask the user to re-authenticate through `/mcp`.
- BigTasty's `CFD_MAIN_TUNNEL` is remotely managed, so its public hostnames
  are changed through this server, not through Nix `ingress`.
