# BigTasty's overlays on top of modules/nixos/overlays.nix: the agent tools
# and bun, pinned to the versions Whopper runs.
{...}: {
  nixpkgs.overlays = [
    (import ../../../overlays/pi-coding-agent)
    (import ../../../overlays/bun.nix)
  ];
}
