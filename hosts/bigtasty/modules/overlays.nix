# BigTasty's overlays on top of modules/nixos/overlays.nix: the agent tools,
# bun and periphery, pinned to the versions Whopper runs.
{...}: {
  nixpkgs.overlays = [
    (import ../../../overlays/muse-code)
    (import ../../../overlays/pi-coding-agent)
    (import ../../../overlays/bun.nix)
    (import ../../../overlays/periphery.nix)
  ];
}
