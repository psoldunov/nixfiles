# Codex skills, linked into ~/.codex/skills/. That root is Codex's alone:
# ~/.agents/skills would reach pi too, which already gets these through
# claude-bridge. Left out on purpose:
#   - design-taste-frontend, security-audit, brag and brag-slim: settings.nix
#     already links them into ~/.agents/skills, which Codex reads.
#   - context-mode's and ponytail's skills: they come with the plugins
#     (./default.nix).
#   - codex-imagegen: Codex has its own imagegen skill.
#   - pstack: Codex lists every skill to the model, and pstack's adapter only
#     maps Cursor names to Claude Code.
# ./instructions.nix adds `tailwind`, ../unifi/ adds `unifi-readonly`.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  local = ../claude-code/skills;

  # Motion's MCP server serves its skills, and Codex does not list MCP skills.
  # Upstream's build script writes a motion-<name> stub for each one, the same
  # stubs `npx motion-ai` installs for Codex.
  motionKit = inputs.motion-ai-kit;
  motionContent = pkgs.runCommand "motion-ai-content" {nativeBuildInputs = [pkgs.nodejs];} ''
    cp -r ${motionKit} src
    chmod -R u+w src
    node src/packages/motion-ai/scripts/sync-content.mjs
    mv src/packages/motion-ai/content $out
  '';
  motionServed =
    lib.attrNames (builtins.readDir "${motionKit}/skills")
    ++ map (skill: skill.name) (lib.importJSON "${motionKit}/plugins/motion/server-skills.json").skills;
in {
  config = lib.mkIf config.programs.codex.enable {
    programs.codex.skills =
      import ../claude-code/mattpocock-skill-sources.nix {inherit inputs lib pkgs;}
      // {
        code-review = local + "/code-review";
        council = local + "/council";
        delete-comment = local + "/delete-comment";
        # Claude Code and pi also load ../claude-code/rules/rust/gpui.md on Rust
        # files; Codex has no path-scoped rules, so the description triggers it.
        gpui = local + "/gpui";
        gpui-kit = "${inputs.gpui-kit}/skills/gpui-kit";
        gpui-kit-design-guides = "${inputs.gpui-kit}/skills/gpui-kit-design-guides";
        modern-web-guidance = "${inputs.modern-web-guidance}/skills/modern-web-guidance";
        chrome-extensions = "${inputs.modern-web-guidance}/skills/chrome-extensions";
        awwwards = "${inputs.awwwards}/awwwards";
        jury = "${inputs.awwwards}/jury";
        # Codex reads its agents/openai.yaml and references/flow.md § Harnesses.
        hallmark = "${inputs.hallmark}/skills/hallmark";
        # Codex reads its agents/openai.yaml.
        unslop = "${inputs.unslop}/skills/unslop";
        motion = "${motionKit}/plugins/motion/skills/motion";
        linear-issue = local + "/linear-issue";
        markup = local + "/markup";
        # Typed only: their agents/openai.yaml turns off implicit invocation.
        site-credit = local + "/site-credit";
        tune-up = local + "/tune-up";
        # The repo root is the skill; Codex reads its agents/openai.yaml too.
        humanizer = "${inputs.humanizer}";
        playwright-cli = "${inputs.playwright-cli}/skills/playwright-cli";
        # The Codex build of the skill; plugin/ holds the Claude Code one.
        impeccable = "${inputs.impeccable}/.agents/skills/impeccable";
        i-have-adhd = "${inputs.i-have-adhd}/skills/i-have-adhd";
        ex-ussr-kinship-research = "${inputs.ex-ussr-kinship-research}";
      }
      // lib.genAttrs (map (name: "motion-${name}") motionServed) (stub: "${motionContent}/stubs/${stub}")
      # Linux only, like the rea MCP server it drives.
      // lib.optionalAttrs (!pkgs.stdenv.hostPlatform.isDarwin) {
        reverse-engineer-anything = "${inputs.rea}/.agents/skills/reverse-engineer-anything";
      };
  };
}
