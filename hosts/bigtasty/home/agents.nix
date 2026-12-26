# The workstations' agent setup (../../../modules/home/workstation), for
# agents run on BigTasty.
# Claude Code, its MCP servers, skills and rules already come from
# ../../../modules/home. Left out: Mailspring's MCP server and
# Clokkr (desktop apps), Concierge (Whopper's), and the workstation SSH keys
# other than ~/.ssh/github, the GitHub and GitLab key (git-ssh.nix).
{...}: {
  imports = [
    ../../../modules/home/programs/agent-browser.nix
    # The shared global bun packages; BigTasty adds none of its own.
    ../../../modules/home/programs/bun.nix
    # Swift through swiftly, plus swiftlint, swiftformat and periphery.
    ../../../modules/home/programs/swift.nix
    ../../../modules/home/workstation/cli.nix
    ../../../modules/home/workstation/git-ssh.nix
    # Only the headless server: the Chrome-profile ones need a Chrome.
    ../../../modules/home/workstation/playwright.nix
  ];

  # The package is installed system-wide (../modules/packages.nix).
  programs.codex.enable = true;
  programs.pi-coding-agent.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
