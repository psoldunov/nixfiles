# Shared home-manager modules, dev tools included. Imported by Whopper,
# BigTasty and the Macs; BigKing and ShackStack take only ./shell.
{...}: {
  imports = [
    ./git/git.nix
    ./shell/shell.nix
    ./shell/fastfetch
    ./nix-index.nix
    ./sops.nix
    ./programs/claude-code
    ./programs/clokkr-gate
    ./programs/codex
    ./programs/firecrawl
    ./programs/pi
    ./programs/unifi
  ];

  programs.unifi-readonly.enable = true;
  programs.unifi-readonly.pinnedCertificate = ./programs/unifi/udm-cert.pem;
}
