# Figma — Linux rebuild of Figma's desktop client, from the
# electron-linux-ports flake. It builds against nixpkgs' Electron 45 and
# installs a `figma` binary, a desktop entry, and icons. Bump it, with the
# other ports, with `nix flake update electron-linux-ports`.
#
# The package is unfree, but the flake's `packages` output allows it on its
# own, so no allowUnfree entry is needed here. The figma:// handler lives in
# hosts/whopper/mime-defaults.nix; "Log in with browser" needs it to come back
# to the app.
{
  inputs,
  pkgs,
  ...
}: {
  home.packages = [
    inputs.electron-linux-ports.packages.${pkgs.stdenv.hostPlatform.system}.figma-desktop
  ];
}
