# Claude Code — Declarative Configuration

This installation is managed **declaratively** via home-manager, on NixOS
(Whopper, BigTasty) and nix-darwin (BigMac, MacFlurry). Do not
hand-edit files under `~/.claude/` that this setup owns — your changes will be
overwritten on the next system rebuild.

## Where config lives

All Claude Code state that's declaratively managed lives in:

```
~/.nixfiles/modules/home/programs/claude-code/
├── default.nix          # imports the modules below
├── mattpocock-skills.nix # Matt Pocock skills to link (Claude Code, pi, Codex)
├── mcp.nix              # sops secrets, env wiring, programs.mcp servers
├── mutable-settings.nix # merges settings.nix into a writable settings.json
├── settings.nix         # programs.claude-code settings, plugins, hooks
├── global-CLAUDE.md     # rendered to ~/.claude/CLAUDE.md (every project)
├── CLAUDE.md            # this file (loads only when working in this folder)
├── agents/              # symlinked to ~/.claude/agents/
├── hooks/               # symlinked to ~/.claude/hooks/
├── mods/                # local function-hook plugins
├── rules/               # symlinked to ~/.claude/rules/
└── skills/              # symlinked to ~/.claude/skills/
```

The nix module that wires it: `home-manager`'s `programs.claude-code`
([options reference](https://home-manager-options.extranix.com/?query=claude-code&release=master)).

## Workflow

To change anything Claude Code-related:

1. Edit files under `~/.nixfiles/modules/home/programs/claude-code/`.
2. Rebuild: `rebuild_system` (or `sudo nixos-rebuild switch --flake ~/.nixfiles#Whopper`;
   on a Mac `sudo darwin-rebuild switch --flake ~/.nixfiles#<BigMac|MacFlurry>`).
3. On conflict with an existing real file at `~/.claude/<path>`, home-manager
   renames it to `<path>.hm-backup` (configured via
   `home-manager.backupFileExtension = "hm-backup"` in `~/.nixfiles/flake.nix`)
   and writes the new symlink. Inspect and delete the backup once verified.

## What's NOT declarative

Some `~/.claude/` paths remain user-mutable across rebuilds — don't worry about
them:

- `~/.claude/projects/` — per-project session memory.
- `~/.claude/history.jsonl`, `~/.claude/sessions/` — conversation history.
- `~/.claude/plans/` — plans written in plan mode.
- `~/.claude/plugins/cache/` — installed plugin payloads (the *which plugins
  are enabled* lives in nix; the cached payloads themselves don't).
- `~/.claude/.credentials.json` — auth tokens.
- `~/.claude/telemetry/`, `~/.claude/file-history/`, `~/.claude/backups/` — runtime data.
- `~/.impeccable/` — the Impeccable engine binary cache.

Anything else under `~/.claude/` is fair game to be replaced by nix on next rebuild.

## settings.json is writable

`~/.claude/settings.json` is a real file, not a nix-store symlink, so `/model`,
`/plugin`, `/permissions`, `/hooks` and `/statusline` can save their changes.
On each rebuild, `mutable-settings.nix` deep-merges the declared
`programs.claude-code.settings` into it:

- Scalar keys declared in nix win over the live file.
- Arrays (permissions, hooks) are unioned, so entries the CLI added survive.
  Duplicate entries collapse to their first occurrence.
- Keys only the CLI set are left alone.

Removing an array entry from nix does not remove it from the live file. Delete
it from `~/.claude/settings.json` by hand as well. To make a CLI change
permanent, copy it into `settings.nix`.

## Package version

The `claude-code` binary tracks Anthropic's `latest` release channel, not
nixpkgs.

- **Macs:** the `claude-code@latest` Homebrew cask
  (`~/.nixfiles/modules/darwin/homebrew.nix`); `programs.claude-code.package`
  is `null` there. `update_system` upgrades it with `brew upgrade`.
- **Linux:** `~/.nixfiles/overlays/claude-code/` swaps the pinned release
  manifest into nixpkgs' package; nixpkgs' own version wins if it is newer.
  Bump it:

  ```bash
  update_claude_code            # or: update_claude_code <version>
  rebuild_system
  ```

  `update_system` runs `update_claude_code` on its own.

## Plugins

The `context-mode` plugin is installed via a flake input pinned in
`~/.nixfiles/flake.nix`. Since 2.1 its repo is a marketplace, so the
`plugins` set in `settings.nix` links its `plugins/claude-code/` folder (the
built plugin: `server.mjs`, `hook.mjs`, hooks) into
`~/.claude/skills/context-mode/`, where Claude Code loads it as a
skills-directory plugin. Linking the repo root loads only its skills: the
root manifest points at a `start.mjs` that no longer exists, and its
`hooks/hooks.json` is Gemini's. Updating it:

```bash
nix flake update context-mode
rebuild_system
```

`pstack`, `impeccable`, `i-have-adhd`, `ponytail` and `sanity-factory` are
wired the same way. `sanity-factory` (the private repo
github.com/psoldunov/sanity-factory) builds a Next.js + Sanity site on
psoldunov/sanity-starter from a Figma file or Linear ticket; its
`scripts/preflight.sh` checks for `gh`, `bun`, `sanity`, `vercel` and
`infisical` on `PATH`. Update with `nix flake update sanity-factory`.
The `impeccable` repo is a marketplace, so `settings.nix` points at its
`plugin/` subdirectory.

The plugins deliberately skip `programs.claude-code.plugins`. That option
rebuilds each plugin as a directory of per-entry symlinks, and Claude Code
refuses any manifest path (`./skills/`, a hooks module) whose real location
falls outside the plugin directory. Check that every plugin loads with
`claude plugin list`.

Never install a marketplace copy of one of these plugins. An installed
marketplace plugin takes the name, and the nix copy then does not load. Its hooks run a launcher that downloads the matching engine
binary into `~/.impeccable/bin/<version>/` on first use; that cache is not
declarative.

`taste-skill` v2 provides one skill, `design-taste-frontend`, with no hooks or
MCP servers. Its repo has a marketplace manifest but no plugin manifest, so
`settings.nix` links `skills/taste-skill/` directly into both
`~/.claude/skills/design-taste-frontend/` (Claude Code and pi's claude-bridge)
and `~/.agents/skills/design-taste-frontend/` (Codex and Pi's native discovery).
Both links preserve its scripts, references and assets. Linking the whole
repo hides the nested skill from Claude Code and pi's claude-bridge. Update
it with `nix flake update taste-skill` and `rebuild_system`.

Cloudflare's `security-audit` skill (github.com/cloudflare/security-audit-skill)
is wired the same way from the `security-audit-skill` input: its
`skills/security-audit/` is linked into `~/.claude/skills/security-audit/` and
`~/.agents/skills/security-audit/`. It is guidance by default; the full
six-phase audit (which writes report files and runs its `validate-*.cjs`
checks with `node`) runs only when asked for an audit or pen test. Update it
with `nix flake update security-audit-skill` and `rebuild_system`.

latent-spaces' `brag` and `brag-slim` skills (github.com/latent-spaces/brag)
come from the `brag` input the same way: `skills/brag/` and `skills/brag-slim/`
are linked into `~/.claude/skills/` and `~/.agents/skills/`. Skip the repo's
marketplace plugin, which would shadow these copies. Both turn a project or
site into a short launch video in `brag-output/` and need `node`, `npx` and
`ffmpeg` on `PATH`. On Opus 5.5, `/brag` hands off to its bundled copy of
`/brag-slim`; on other models it runs the full workflow through `npx
hyperframes`, whose helper skills (`npx hyperframes skills`) are not wired
here. Update with `nix flake update brag` and `rebuild_system`.

The `ex-ussr-kinship-research` skill
(github.com/DenisSergeevitch/ex-ussr-kinship-research) does evidence-first
genealogy across the former USSR. Its repo root is the skill, so `settings.nix`
links the whole `ex-ussr-kinship-research` input into
`~/.claude/skills/ex-ussr-kinship-research/` (Claude Code and pi), and
`../codex/skills.nix` links it for Codex. `SKILL.md` is in Russian; the
skill replies in the user's language. Its scripts need `python3`; cases go in a
folder outside the skill (`scripts/init_case.py` refuses the skill dir). At the
start of a case it checks the upstream repo and offers to update itself: the
nix store copy is read-only, so update with
`nix flake update ex-ussr-kinship-research` and `rebuild_system`.

Longbridge's GPUI Kit (github.com/longbridge/gpui-kit) ships two skills in
`skills/`: `gpui-kit` (the framework, its components and the Coding Guides)
and `gpui-kit-design-guides` (the Design Guides for UI work). `settings.nix`
links both from the `gpui-kit` input into `~/.claude/skills/` (Claude Code and
pi), and `../codex/skills.nix` links them for Codex. They sit beside the local
`gpui` skill, which logs runtime quirks; `rules/rust/gpui.md` points at all
three. Update with `nix flake update gpui-kit` and `rebuild_system`.

Google Chrome's Modern Web Guidance (github.com/GoogleChrome/modern-web-guidance)
ships two skills in `skills/`: `modern-web-guidance` (web platform best
practices for HTML, CSS and client-side JS) and `chrome-extensions` (Manifest
V3). `settings.nix` links both from the `modern-web-guidance` input into
`~/.claude/skills/` (Claude Code and pi), and `../codex/skills.nix` links them
for Codex. Skip the repo's marketplace plugin and its `npx modern-web-guidance
install`, which would shadow these copies. The skill fetches its guides at run
time with `npx -y modern-web-guidance@latest search|retrieve`, so it needs
`node` and network; Codex asks to run that outside its sandbox. Update with
`nix flake update modern-web-guidance` and `rebuild_system`.

juliobsz's skills repo (github.com/juliobsz/skills, the `awwwards` input)
holds two skills at its root: `awwwards` builds a showcase site from a
one-line brief, and `jury` scores any site the way an Awwwards jury would.
`settings.nix` links both into `~/.claude/skills/` (Claude Code and pi), and
`../codex/skills.nix` links them for Codex. Skip the repo's marketplace plugin
and `npx skills add`, which would shadow these copies. Their scripts run with
`node` from the skill folder (`$SKILL/scripts/*.mjs`) and write only into the
site's project: `awwwards` adds `playwright` and `axe-core` there as dev
dependencies, while `jury` installs them once into `~/.cache/jury`. `awwwards`
overlaps `design-taste-frontend` and `impeccable` on landing pages; name the
skill when it matters. Update with `nix flake update awwwards` and
`rebuild_system`.

Nutlope's `hallmark` (github.com/Nutlope/hallmark, the `hallmark` input)
designs new pages against a fixed floor of anti-slop rules and a dealt theme.
`settings.nix` links `skills/hallmark` into `~/.claude/skills/` (Claude Code
and pi), and `../codex/skills.nix` links it for Codex. Skip the repo's
marketplace plugin, `npx skills add` and `scripts/install.mjs`, which would
shadow this copy, and `scripts/install-hook.mjs`, which writes a lint hook
into `~/.claude/settings.json` outside nix. Its scripts run with `node` from
the skill folder and write only into the project's `.hallmark/`;
`picture.mjs` and `theme.mjs index` edit the skill's own themes and are for
upstream maintainers. `sloplint --render` also wants `puppeteer-core` and a
Chrome at `CHROME_PATH`; without them only the static checks run. It
overlaps `awwwards`, `design-taste-frontend` and `impeccable` on new pages;
name the skill when it matters. Update with `nix flake update hallmark` and
`rebuild_system`.

heydamir's `unslop` (github.com/heydamir/unslop, the `unslop` input) redesigns
an existing screen that looks AI-generated: an audit against its list of
signs, a five-line direction it confirms with the user, then nine fix passes.
`settings.nix` links `skills/unslop` into `~/.claude/skills/` (Claude Code and
pi), and `../codex/skills.nix` links it for Codex. Skip the repo's marketplace
plugin (`claude plugin install unslop`) and Codex's `$skill-installer`, which
would shadow this copy. Its scripts run with `node` from the skill folder and
write only into the project: `snapshot.mjs` saves a live page as HTML and
`story.mjs` renders a before-and-after video. Both need `playwright` installed
in the project (`npm install -D playwright`, then
`npx playwright install chromium`, or a Chrome at `CHROME_PATH`), and
`story.mjs` also needs `ffmpeg` on `PATH`. It overlaps `impeccable` on
polishing existing UI and `hallmark` on anti-slop rules; `hallmark` is for new
pages. Update with `nix flake update unslop` and `rebuild_system`.

Motion's AI Kit (github.com/motiondivision/ai-kit, the `motion-ai-kit` input)
is one small `motion` skill that routes to the skills the `motion` MCP server
serves (see [MCP servers](#mcp-servers)), so those stay current without a
rebuild. `settings.nix` links `plugins/motion/skills/motion` into
`~/.claude/skills/` (Claude Code and pi). Claude Code lists the served skills
itself on a personal plan; on a Team or Enterprise plan it does not, and would
need the stubs below. Codex never lists them, so `../codex/skills.nix` also
links a `motion-<name>` stub per served skill, written by upstream's own
`sync-content.mjs`. Skip `npx motion-ai`, which writes the same skills and
server into files nix owns, and ignore the skill's advice to re-run it. The
kit's `motion-reviewer` agent runs MotionScore audits across a directory or
project: `settings.nix` links it into `~/.claude/agents/` (Claude Code and pi)
and `../codex/agents.nix` converts it for Codex. It needs the `Agent` tool,
which Ensemblr sessions lack; there `/motion` audits inline. Update with
`nix flake update motion-ai-kit` and `rebuild_system`.

`i-have-adhd` shapes answers for an ADHD reader: next action first, numbered
steps, one closing next action. Its SessionStart hook injects the full ruleset
only when `~/.claude/.i-have-adhd-always` exists, and `settings.nix` declares
that flag file. `hooks/adhd-final-response.sh` re-asserts the rules on every
prompt so they shape each turn's final message, and takes precedence over
other style skills on structure. Delete the flag entry in `settings.nix` to switch both
hooks off; "stop adhd mode" switches it off for one session.

`ponytail` (github.com/DietrichGebert/ponytail) steers code toward the
smallest change that works: reuse what exists, stdlib before new code, one
small test for risky logic. Its SessionStart hook injects the ruleset at the
default level (`full`) and a short map of the repo; SubagentStart gives
subagents the ruleset too. `/ponytail lite|full|ultra|off` changes the level,
`/ponytail-review` and `/ponytail-audit` review a diff or the whole repo. The
hooks run `node` from `PATH`. It also registers a band above the prompt (cost,
tokens, tests) and writes one CSV row per task to `~/.config/ponytail/band/`;
`/ponytail band` hides the band. Nothing leaves the machine unless a webhook
URL is set in its plugin config. The same checkout is pi's `ponytail`
extension (`../pi/default.nix`). Update both with `nix flake update ponytail`.

`pstack` (github.com/cursor/plugins/tree/main/pstack) comes from the
`cursor-plugins` input. `settings.nix` links its generated Claude Code port,
`harness/pstack/claude-code/`, as the `pstack` plugin, so Claude Code and pi's
claude-bridge load it from `~/.claude/skills/pstack/`. Every skill except
`setup-pstack` sets `disable-model-invocation`, so nothing runs until you type
`/pstack:<name>`, usually `/pstack:poteto-mode <task>`. Its skills load one
another by reading `<pstack>/skills/<name>/SKILL.md`, as the plugin's
`docs/harness/claude-code.md` explains. Without a model rule, judgment roles
run on `opus xhigh` and code roles on the session model.
`/pstack:setup-pstack` writes `~/.claude/rules/pstack-models.md`, which nix
does not own; copy it into this module to keep it. Delegates spawn
`pstack:poteto-agent` through the `Agent` tool, which Ensemblr sessions lack,
so `arena`, `swarm`, `interrogate` and `reflect` fan out only in plain `claude`
and pi. `statechart` installs Java and TLC through mise on first use. Codex
skips the plugin (`../codex/skills.nix`). Update with
`nix flake update cursor-plugins`.

Local mods (Claude Code function-hook plugins) live in `mods/<name>/` and are
linked through the same `plugins` set. Each one has
`.claude-plugin/plugin.json`, `hooks/hooks.json` naming its module, and tests
under `tests/`. Check one with `claude plugin validate mods/<name>` and
`claude plugin test mods/<name>`. `nix-owned-paths` refuses Edit, Write and
NotebookEdit calls on files that resolve into `/nix/store`, and names the
source under this module to edit instead.

`humanizer-gate` enforces `rules/common/human-facing-text.md`. It refuses the
first human-facing write or send in each loop (the main conversation and each
subagent) until the `humanizer` skill is loaded, and again after a compaction
drops the skill. That covers docs, READMEs, `gh pr`/`gh issue` bodies, and
Slack, Linear and Sanity calls. `hooks/policy.ts` decides what counts. The
same folder is also pi's `humanizer-gate` extension: pi loads its root
`index.ts`, which imports the same policy. `claude plugin test` skips the pi
side; test that with
`node --test modules/home/programs/claude-code/mods/humanizer-gate/tests/pi-extension.node.ts`.

Both mods also carry a root `codex.ts`, the same check as a Codex command
hook (`../codex/default.nix` registers them). Codex hooks see neither the
model's context nor an engine state store, so the Codex `humanizer-gate`
reads the session transcript: a tool call that mentions `humanizer/SKILL.md`,
or the user's own `$humanizer` prompt, since the last compaction. Test them
with `node --test 'modules/home/programs/claude-code/mods/*/tests/codex.node.ts'`.

Microsoft's official `playwright-cli` skill comes from the `playwright-cli`
flake input too. `settings.nix` links its `skills/playwright-cli/` directory
into `~/.claude/skills/playwright-cli/`, next to the local skills. Update it
with `nix flake update playwright-cli`.

The `humanizer` skill comes from blader's repo (github.com/blader/humanizer),
the `humanizer` input. Its root is the skill, but it also holds a
`.claude-plugin` manifest that would load it as `humanizer:humanizer`, so
`settings.nix` links only `SKILL.md` into `~/.claude/skills/humanizer/`
(Claude Code and pi's claude-bridge). `../codex/skills.nix` links the whole
root, which adds the `agents/openai.yaml` Codex reads. Keep the name plain
`humanizer`: `rules/common/human-facing-text.md` and `humanizer-gate` load it
by that name. `update_system` refreshes it with the other inputs; on its own,
`nix flake update humanizer` and `rebuild_system`.

Matt Pocock's skills come from the `mattpocock-skills` input, linked the
same way. `mattpocock-skills.nix` lists each one (name -> folder), and both
`settings.nix` and `../codex/skills.nix` link from that list, so a skill is
added in one place. Some only call the Skill tool on another (`grill-me` ->
`grilling`, `tdd` -> `codebase-design`), so keep a target listed with its
caller. Skip the repo's marketplace plugin and his issue-tracker pipeline
(`to-spec`, `to-tickets`, `implement*`, `wayfinder`, `triage`): they expect
a per-repo GitHub or GitLab setup, and his `code-review` collides with the
local one. Update with `nix flake update mattpocock-skills`.

To extend one of his skills without forking it, write
`skill-addons/<name>.md`: `mattpocock-skill-sources.nix` appends it to that
skill's `SKILL.md` at build time, for all three agents. `grilling.md` there
makes `grill-me` and `grill-with-docs` ask each round through Ensemblr's
`ensemblr_ask_user_question` tool when it is available.

Where his skills overlap ours, his won and ours went:

- `tdd` replaced the `tdd-guide` agent; the testing and workflow rules point
  at the skill. The 80% coverage target stays.
- `improve-codebase-architecture` and `codebase-design` replaced the local
  `code-review` skill's codebase mode. `code-review` now reads that skill's
  `SKILL.md` from the sibling folder, since a user-invoked skill cannot be
  called through the Skill tool.
- `retro` replaced the `harness-optimizer` agent.
- `pr` sets the PR body shape that `rules/common/git-workflow.md` asks for.

## MCP servers

User-level MCP servers are declared in `programs.mcp.servers` in `mcp.nix`.
Playwright lives in `../../workstation/` (Whopper and the Macs), with macOS
paths for Chrome on the Macs. Mailspring in that directory is Whopper-only;
the Macs use the `mail-app` stdio server from `../../darwin/default.nix`,
through the `mail-app-mcp` input's Home Manager module. Open Mail and grant
the launcher's macOS Automation permission on first use. Moves and Trash
stay disabled until account mailbox policy is configured. BigTasty imports
`playwright.nix` alone (`hosts/bigtasty/home/agents.nix`) and gets only the
headless `playwright` server: the Chrome-profile servers load where there is
a Chrome, the Macs' cask or `programs.google-chrome`. `rules/common/browser.md`
sends visual reviews to the `agent-browser` CLI (`../agent-browser.nix`) and
keeps these servers for the signed-in Chrome profiles and as a fallback.
`enableMcpIntegration` feeds them to Claude Code. `figma-almost-always` and
`figma-personal` are two remote Figma servers, one per Figma account.
`linear-swiss-cheese` and `linear-almost-always` do the same for the two
Linear workspaces. Sign in to each one separately through `/mcp`.
`clockify` is Clockify's hosted server, authenticated with the personal API
key in `CLOCKIFY_API_KEY` (`secrets/shared.yaml`); no sign-in needed.
`clokkr` is the local Clokkr time tracker's `clokkr mcp` stdio server. It is
declared per host, next to Clokkr itself: Whopper runs the flake package
(`hosts/whopper/home/programs/clokkr.nix`), BigMac the CLI inside
`Clokkr.app` (`hosts/bigmac/home/programs/clokkr.nix`).

`cloudflare-api` is Cloudflare's remote API server
(`https://mcp.cloudflare.com/mcp`). It has three tools: `search()` and
`execute()` run code against the whole Cloudflare API, Zero Trust tunnels
included, and `docs()` searches the developer docs. Sign in through `/mcp`;
the OAuth screen chooses which permissions the agent gets.
`CFD_MAIN_TUNNEL`'s public hostnames are managed in the dashboard, so add
them there or through this server; Nix `ingress` entries have no effect.

`resend` is Resend's remote server (`https://mcp.resend.com/mcp`), for its
email API. Sign in through `/mcp` (OAuth, no key in sops).
Resend documents a `claude plugin install resend@claude-plugins-official`
route; skip it, since a marketplace copy would add this server a second time.

`laravel-cloud` is Laravel Cloud's remote server
(`https://cloud.laravel.com/mcp`). OAuth only, with the `mcp:use` scope and
dynamic client registration, so nothing goes in sops: sign in through `/mcp`.

`insane-forms` and `insane-forms-admin` are the two remote servers of Insane
Forms, the user's own form backend (github.com/psoldunov/insane-forms; ADR
`docs/adr/0005-admins-have-their-own-portal-and-mcp.md` there). `insane-forms`
(`https://app.insaneforms.com/mcp`) works on the user's own Workspaces, Sites,
Forms and Submissions, with the `submissions` and `manage` scopes.
`insane-forms-admin` (`https://app.insaneforms.com/mcp/admin`) is the platform
admin portal: people, Workspaces, failed Deliveries and server logs, never
Submission content. Its `admin` scope is granted only to an Admin with
two-factor authentication on, and a token for one server does not work on the
other. Both are OAuth only: sign in to each through `/mcp`.

`kaneo` is Almost Always' Kaneo project management
(`https://kaneo.almostalways.dev/api/mcp`; the site root's `/mcp` is the web
app, not the server). OAuth only, with dynamic client registration and PKCE,
so nothing goes in sops: sign in through `/mcp`.

`motion` is Motion's hosted server (`https://mcp.motion.dev/plus`): docs and
example search, CSS springs, MotionScore audits, the transition editor and
Motion+ source. It answers 401 until you sign in through `/mcp` with the
Motion+ account; the old `motion-plus` API key flow is retired, so nothing goes
in sops. The free server at `https://mcp.motion.dev` is a subset of it, so do
not add both. Keep the name `motion`: the skill looks the server up by it.

`product-hunt` is Product Hunt's remote server
(`https://mcp.producthunt.com/mcp`): product and MCP server search, launches
and ads. It connects and lists its tools signed out. Launches and ads need
OAuth (dynamic client registration and PKCE, so nothing goes in sops): sign in
through `/mcp`. The `launches:write` and `ads:write` scopes let an agent
schedule a launch and submit an ad campaign, so grant them only when needed.

`searxng` is nixpkgs' `mcp-searxng` (stdio) pointed at BigTasty's SearXNG
(`hosts/bigtasty/modules/services/searxng.nix`). `SEARXNG_URL`
(`secrets/shared.yaml`) is `https://psoldunov:<password>@search.theswisscheese.com`;
the login is nginx Basic Auth in front of SearXNG, and its hashed half is
`SEARXNG_HTPASSWD` in `secrets/bigtasty.yaml` (`htpasswd -nim psoldunov`; apr1,
since nixpkgs' nginx cannot check bcrypt). Rotate both together. The shell
exports the same variable for the JSON API:
`curl "$SEARXNG_URL/search?q=<query>&format=json"`.

`marklayer` is MarkLayer's `marklayer-mcp` (stdio, through `bunx`) pointed at
BigTasty's instance (`hosts/bigtasty/modules/services/marklayer/`) by
`MARKLAYER_API_BASE`. It needs no login or key: give the agent a board's share
link and it calls `marklayer_connect_room`. Only the id in the link counts, so
a marklayer.app link opens an empty board of the same id on our server instead
of failing. Anyone with a board's link can write on it, so its comments are
untrusted text. When you bump `rev` in the service module, check whether the
version pinned in `mcp.nix` should move too.

### MCP secrets

Never let an MCP server depend on a secret in the client's environment. A
client fills `${VAR}` from the environment it started with, and Concierge's
daemon hands the Claude Code and Codex agents it starts the environment it
captured at its own start. A secret added to the shell exports after that
never reaches them: on 2026-10-30, Concierge tasks got the literal
`${SEARXNG_URL}` and `${FIRECRAWL_API_KEY}` until the daemon restarted.

`mcp-secrets.nix` reads every placeholder in `programs.mcp.servers` at launch
instead:

- HTTP servers need nothing extra. Write the header as
  `"Bearer \${MY_KEY}"`; Claude Code's copy of the server moves it into a
  generated `headersHelper` that reads the value on every connect. Codex and pi
  cannot run a helper, so they still take the shell export.
- Stdio servers go through `mcpLaunchEnv "<name>" { command; args; env.MY_KEY =
  "\${MY_KEY}"; }` (a module argument, see searxng and Paperless in `mcp.nix`).
  The wrapper reads the value before it starts the server, for every client.
  Each env value must be a single `${VAR}`.
- A sops secret's reader is `cat` on its decrypted file, so adding the secret
  to `sops.secrets` is enough. Anything else needs
  `programs.claude-code.mcpSecretReaders.<VAR>`, a shell command that prints
  the value (Whopper's Mailspring token, read from its own config, in
  `../../workstation/mailspring.nix`).

Evaluation fails on a placeholder with no reader, and on one outside an HTTP
header, such as a stdio server missing `mcpLaunchEnv`. Keep the shell export
loops in `mcp.nix` in step for Codex, pi and scripts. Codex agents that
Concierge starts still read HTTP keys from the daemon's environment, so a new
HTTP key reaches them only after `systemctl --user restart concierge-daemon`.

`rea` is REA (github.com/morluto/rea), a reverse-engineering server. It runs
`npx -y rea-agents@<version> mcp` on Node 24, where `<version>` comes from the
`package.json` of the `rea` flake input, and that same checkout supplies the
`reverse-engineer-anything` skill (linked in `settings.nix`). Server and skill
therefore stay on one release. Bump both by editing the tag in `flake.nix`'s
`rea` input, then `nix flake update rea` and `rebuild_system`. Native targets
use nixpkgs' Ghidra (`GHIDRA_INSTALL_DIR`, JDK 21 as `JAVA_HOME`); REA accepts
Ghidra 12.1.x only, so check `pkgs.ghidra.version` after a nixpkgs bump.
Hopper is not wired: its Linux installer only handles deb, rpm and Arch
packages. Never run `rea setup` or `rea uninstall`: they rewrite agent
configs and skills that nix owns. `npx -y rea-agents@<version> doctor
--provider ghidra --json`, run with the same two variables set, is safe. The
first start downloads the package into `~/.npm/_npx`; a cold cache can outlast
Claude Code's MCP startup timeout, so reconnect through `/mcp` if it fails
once. The skill is excluded from pi, which has no MCP.

The `context-mode` MCP server comes
from its plugin. Context7, Vercel, Claude Docs and the other `claude.ai`
servers are connectors on the claude.ai account, managed at claude.ai →
Settings → Connectors rather than in nix.

## Hooks

Hook scripts live in `hooks/` and are linked into `~/.claude/hooks/` by
`programs.claude-code.hooks`. Their registration (which event triggers which
command) lives in `settings.hooks` in `settings.nix`.

A PreToolUse entry on `WebSearch`, inline in `settings.nix`, blocks the
built-in search (exit 2) and tells the agent to use the `searxng` MCP
server's `searxng_web_search` instead. Subagents hit the same hook. Codex
turns its built-in search off (`../codex/default.nix`) and pi blocks
pi-web-access's search tools (`../pi/extensions/searxng-search.ts`).

`adhd-final-response.sh` (UserPromptSubmit) prints the i-have-adhd reminder
when the plugin's opt-in flag exists, and stays silent otherwise.

`clokkr-gate.mjs` (UserPromptSubmit, Stop) comes from `../clokkr-gate/`,
which links and registers it on hosts with Clokkr: root agents log their
client-repo turns to Clokkr. See `../clokkr-gate/CLAUDE.md`.

`context-mode-cache-heal.mjs` is a vendored copy of the script context-mode
deploys for its marketplace install. context-mode rewrites the hook's command
in `settings.json` to the quoted bare-script form on every boot, so
`settings.nix` declares that exact string. Any other spelling makes the array
union append a fresh copy on each rebuild.

## Shared with pi and Codex

pi reads the same `CLAUDE.md`, rules, skills and agents through its
claude-bridge extension (`../pi/`). A change here reaches pi after the same
rebuild. Skills and agents that need Claude-only features (hooks, MCP tools)
are excluded or tuned in `../pi/default.nix`.

Codex gets the MCP servers, rules, agents, `block-rm-rf.sh`,
`adhd-final-response.sh` and both mods from this folder through `../codex/`,
which converts them at build time. Skills are
listed one by one in `../codex/skills.nix`, so add a new skill there too
(Matt Pocock's come from `mattpocock-skills.nix` instead).

GPUI knowledge is shared the same way. `skills/gpui/` holds the versioned
quirk log pooled from the Concierge, Clokkr and Numero apps: a short
`SKILL.md` index and one reference file per area. `rules/rust/gpui.md` is a
path-scoped rule (`*.rs`, `Cargo.toml`) that tells Claude Code and pi to load
that skill in a GPUI crate. Codex has no path-scoped rules, and
`../codex/instructions.nix` leaves `rules/rust/` out, so Codex finds the skill
by its description. Add new generic quirks to the matching reference file,
with the versions they were seen on.

`skills/council/` is a local rewrite of tstack's `council` skill
(github.com/t3dotgg/tstack, MIT; its `LICENSE` sits in the folder). Upstream
seats three providers through T3 Code's `delegate_task`; this copy seats two,
Claude and Codex, so it is kept here rather than linked from a flake input.
Its routes, CLI flags and the reason for each live in its `SKILL.md`. `codex`
ships on the workstations and BigTasty. Codex gets the skill from `../codex/skills.nix` and pi through claude-bridge.

`skills/delete-comment/` comes from a prompt Matt Pocock posted on X. The
prompt bans every comment; the skill bans only what the repo's comment
convention or `rules/common/comments.md` bans, so doc comments survive it. It
runs only when typed: `disable-model-invocation` covers Claude Code and pi,
and `agents/openai.yaml` covers Codex.

`skills/tune-up/` comes from a thread of ten prompts Theo posted on X
(x.com/theo/status/2136193752117252340), one job each: `/tune-up slop`,
`/tune-up ci` and so on. `SKILL.md` holds the job table, the rules every job
shares and the loop that ships one pull request per win; each job is a file in
`jobs/`. It is typed only, like `delete-comment`. Where it differs from the
thread:

- Merging, closing items and machine config changes always wait for the user.
- The LLM junk the slop prompt looks up on each run is stored in
  `references/slop-catalog.md`, with its sources and the date they were read.
- `perf` states the 10x win as a working premise; the thread has one agent lie
  to another about it.
- `scripts/tool_times.py` ranks tool calls by time across Claude Code, Codex
  and pi transcripts. Its test runs with `python3 -m unittest discover -s
  modules/home/programs/claude-code/skills/tune-up/scripts`.

`ponytail-audit` stays the quick, ranked look at a repo; `/tune-up slop` reads
every file.

## Notes for future Claude sessions

If you're editing Claude Code config: edit the nix module, not `~/.claude/`.
If a setting doesn't survive a rebuild, that's the signal to declare it
declaratively rather than tweak it imperatively.
