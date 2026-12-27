# What the workstations (Whopper, BigMac, MacFlurry) share on top of ../
# (which BigTasty imports too): the same SSH keys and hosts, CLI tools,
# system scripts, Ghostty config, Claude Code MCP servers, agent-browser,
# global bun packages and pi. Imported by hosts/whopper/home,
# hosts/bigmac/home and hosts/macflurry/home. BigTasty
# takes cli.nix, playwright.nix, agent-browser and the bun packages, plus
# Codex and pi, in hosts/bigtasty/home/agents.nix.
# Platform differences are handled inside each module with
# `pkgs.stdenv.hostPlatform.isDarwin`.
{...}: {
  imports = [
    ../programs/agent-browser.nix
    ../programs/bun.nix
    ./adguard.nix
    ./cli.nix
    ./ghostty.nix
    ./mailspring.nix
    ./openpencil.nix
    ./playwright.nix
    ./scripts.nix
    ./ssh.nix
  ];

  # Same SHELL_SECRETS on every workstation. BigTasty keeps its own, from
  # its default sops file (modules/home/sops.nix).
  sops.secrets.SHELL_SECRETS.sopsFile = ../../../secrets/shared.yaml;

  # Installs pi and, through ../programs/pi, its claude-bridge extension.
  programs.pi-coding-agent.enable = true;

  # Gives Codex Claude Code's MCP servers, rules, skills and agents
  # (../programs/codex). The package itself is installed per host.
  programs.codex.enable = true;

  programs = {
    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
    btop.enable = true;
    htop.enable = true;
  };
}
