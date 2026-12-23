# BigKing's home: the shared shell. A NAS, so none of the rest of modules/home
# (Claude Code, codex, pi, the UniFi client, gh, sops secrets).
{...}: {
  imports = [
    ../../../modules/home/shell/shell.nix
    ../../../modules/home/shell/fastfetch
  ];

  programs.home-manager.enable = true;

  home.stateVersion = "26.11";
}
