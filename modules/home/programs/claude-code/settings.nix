{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  inherit (config.programs.claude-code) configDir;

  # Claude Code plugins, each linked whole into skills/<name>. They skip
  # programs.claude-code.plugins: that option rebuilds a plugin as a directory
  # of per-entry symlinks, and Claude Code refuses any manifest path (a
  # ./skills/ folder, a hooks module) whose real location falls outside that
  # directory. A single symlink keeps the source tree as the plugin's real root.
  plugins = {
    # Since 2.1 the repo is a marketplace; the built plugin (server.mjs,
    # hooks) lives in plugins/claude-code. Codex loads the same folder.
    context-mode = "${inputs.context-mode}/plugins/claude-code";
    # Cursor's marketplace repo; pstack's Claude Code port is generated here.
    pstack = "${inputs.cursor-plugins}/harness/pstack/claude-code";
    # The repo is a marketplace; the plugin itself lives in plugin/.
    impeccable = "${inputs.impeccable}/plugin";
    i-have-adhd = inputs.i-have-adhd;
    # Also pi's extension of the same name (../pi/default.nix).
    ponytail = inputs.ponytail;
    # Builds a Next.js + Sanity site on psoldunov/sanity-starter.
    sanity-factory = inputs.sanity-factory;
    # Builds and maintains apps with agent teams inside Ensemblr.
    ensemblr-factory = inputs.ensemblr-factory;
    # Local mods: function-hook plugins kept in this repo.
    nix-owned-paths = ./mods/nix-owned-paths;
    # Also pi's extension of the same name (../pi/default.nix).
    humanizer-gate = ./mods/humanizer-gate;
  };
in {
  home.file =
    {
      # Taste v2 has a marketplace manifest, not a plugin manifest; link the skill itself.
      "${configDir}/skills/design-taste-frontend".source = "${inputs.taste-skill}/skills/taste-skill";
      # Codex's standard user skill directory; Pi also discovers this location.
      ".agents/skills/design-taste-frontend".source = "${inputs.taste-skill}/skills/taste-skill";
      # Cloudflare's security-audit skill: a bare skill repo, linked for both locations.
      "${configDir}/skills/security-audit".source = "${inputs.security-audit-skill}/skills/security-audit";
      ".agents/skills/security-audit".source = "${inputs.security-audit-skill}/skills/security-audit";
      # latent-spaces' brag launch-video skills, linked for both locations.
      "${configDir}/skills/brag".source = "${inputs.brag}/skills/brag";
      ".agents/skills/brag".source = "${inputs.brag}/skills/brag";
      "${configDir}/skills/brag-slim".source = "${inputs.brag}/skills/brag-slim";
      ".agents/skills/brag-slim".source = "${inputs.brag}/skills/brag-slim";
      # Longbridge's GPUI Kit coding and design guides. Codex gets them from
      # ../codex/skills.nix.
      "${configDir}/skills/gpui-kit".source = "${inputs.gpui-kit}/skills/gpui-kit";
      "${configDir}/skills/gpui-kit-design-guides".source = "${inputs.gpui-kit}/skills/gpui-kit-design-guides";
      # Google Chrome's Modern Web Guidance; its plugin is only these two skills.
      # Codex gets them from ../codex/skills.nix.
      "${configDir}/skills/modern-web-guidance".source = "${inputs.modern-web-guidance}/skills/modern-web-guidance";
      "${configDir}/skills/chrome-extensions".source = "${inputs.modern-web-guidance}/skills/chrome-extensions";
      # juliobsz's awwwards (build a site) and jury (score a site); its
      # marketplace plugin is only these two. Codex gets them from ../codex/skills.nix.
      "${configDir}/skills/awwwards".source = "${inputs.awwwards}/awwwards";
      "${configDir}/skills/jury".source = "${inputs.awwwards}/jury";
      # Nutlope's hallmark (anti-slop page design); its marketplace plugin is
      # only this skill. Codex gets it from ../codex/skills.nix.
      "${configDir}/skills/hallmark".source = "${inputs.hallmark}/skills/hallmark";
      # heydamir's unslop (redesign AI-looking UI); its marketplace plugin is
      # only this skill. Codex gets it from ../codex/skills.nix.
      "${configDir}/skills/unslop".source = "${inputs.unslop}/skills/unslop";
      # Motion's /motion skill: a router to the skills its MCP server (mcp.nix)
      # serves. Codex gets it from ../codex/skills.nix.
      "${configDir}/skills/motion".source = "${inputs.motion-ai-kit}/plugins/motion/skills/motion";
      # Its MotionScore audit agent, linked next to ./agents. Codex gets it from
      # ../codex/agents.nix.
      "${configDir}/agents/motion-reviewer.md".source = "${inputs.motion-ai-kit}/plugins/motion/agents/motion-reviewer.md";
      # Genealogy research for the former USSR; the repo root is the skill.
      # Codex gets it from ../codex/skills.nix.
      "${configDir}/skills/ex-ussr-kinship-research".source = inputs.ex-ussr-kinship-research;
      # Microsoft's official playwright-cli skill, linked next to ./skills.
      "${configDir}/skills/playwright-cli".source = "${inputs.playwright-cli}/skills/playwright-cli";
      # blader's humanizer: only SKILL.md, since the repo root's .claude-plugin
      # would load it as the plugin skill humanizer:humanizer.
      # shortcut: links SKILL.md alone, link more files if upstream adds references beside it.
      "${configDir}/skills/humanizer/SKILL.md".source = "${inputs.humanizer}/SKILL.md";
      # Opts in to i-have-adhd's always-on mode: its SessionStart hook injects
      # the full ruleset, and hooks/adhd-final-response.sh re-asserts it on
      # every prompt. Remove this entry to switch both off.
      "${configDir}/.i-have-adhd-always".text = "";
    }
    // lib.optionalAttrs (!pkgs.stdenv.hostPlatform.isDarwin) {
      # REA's workflow skill for its rea MCP server (mcp.nix), same release.
      # Linux only, like the server.
      "${configDir}/skills/reverse-engineer-anything".source = "${inputs.rea}/.agents/skills/reverse-engineer-anything";
    }
    // lib.mapAttrs' (name: source: lib.nameValuePair "${configDir}/skills/${name}" {inherit source;}) plugins
    // lib.mapAttrs' (name: source: lib.nameValuePair "${configDir}/skills/${name}" {inherit source;}) (import ./mattpocock-skill-sources.nix {inherit inputs lib pkgs;});

  programs.claude-code = {
    enable = true;
    # The Macs install the binary from the claude-code@latest cask
    # (modules/darwin/homebrew.nix); only Linux uses overlays/claude-code.
    package = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin null;
    enableMcpIntegration = true;
    agentsDir = ./agents;
    rulesDir = ./rules;
    # Loads in every project; ./CLAUDE.md loads only when working in this folder.
    context = ./global-CLAUDE.md;
    skills = ./skills;
    hooks = {
      "adhd-final-response.sh" = builtins.readFile ./hooks/adhd-final-response.sh;
      "block-rm-rf.sh" = builtins.readFile ./hooks/block-rm-rf.sh;
      "context-mode-cache-heal.mjs" = builtins.readFile ./hooks/context-mode-cache-heal.mjs;
    };
    settings = {
      effortLevel = "xhigh";
      # Auto-compact at 750K tokens on every model, not at the 1M context limit.
      # A per-model `/autocompact` value in modelSettings overrides this.
      autoCompactWindow = 750000;
      # Keep transcripts for 180 days instead of the default 30: the tune-up
      # skill reads them. BigMac writes about 11 GB of them a month.
      cleanupPeriodDays = 180;
      skillListingBudgetFraction = 0.02;
      skillListingMaxDescChars = 2048;
      # No Co-Authored-By trailer, "Generated with Claude Code" PR footer, or
      # session link in commits and PRs.
      attribution = {
        commit = "";
        pr = "";
        sessionUrl = false;
      };
      permissions = {
        defaultMode = "auto";
        allow = [
          "mcp__claude_ai_Context7"
          "mcp__plugin_context-mode_context-mode"
        ];
        additionalDirectories = [
          "~/.claude/plans/"
        ];
      };
      hooks = {
        PreToolUse = [
          {
            matcher = "Bash";
            hooks = [
              {
                type = "command";
                command = "bash ~/.claude/hooks/block-rm-rf.sh";
              }
            ];
          }
          {
            # Web search goes through BigTasty's SearXNG (the searxng server in
            # mcp.nix). Exit 2 blocks the call and hands stderr to the agent.
            matcher = "WebSearch";
            hooks = [
              {
                type = "command";
                command = "echo 'WebSearch is disabled here. Search with mcp__plugin_hm_searxng__searxng_web_search instead (load it with ToolSearch \"select:mcp__plugin_hm_searxng__searxng_web_search\" if deferred), and read pages with mcp__plugin_hm_searxng__web_url_read.' >&2; exit 2";
              }
            ];
          }
        ];
        UserPromptSubmit = [
          {
            hooks = [
              {
                type = "command";
                command = "bash ~/.claude/hooks/adhd-final-response.sh";
              }
            ];
          }
        ];
        SessionStart = [
          {
            hooks = [
              {
                type = "command";
                # context-mode rewrites this hook's command to the quoted
                # bare-script form on every MCP boot. Declaring that exact
                # string keeps the array union in mutable-settings.nix from
                # appending a fresh copy on each rebuild.
                command = ''"${configDir}/hooks/context-mode-cache-heal.mjs"'';
              }
            ];
          }
        ];
      };
    };
  };
}
