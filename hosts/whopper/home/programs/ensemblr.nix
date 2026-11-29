# Ensemblr's Rust/GPUI build, from the ensemblr flake (bump with
# `nix flake update ensemblr`).
#
# The module installs the daemon, CLI (`ensemblr`) and app (`ensemblr-app`),
# runs the daemon as the systemd user unit `ensemblr-daemon.service` and
# starts the app hidden with the graphical session as `ensemblr-ui.service`.
# A switch restarts neither; the new build takes over after
# `systemctl --user restart ensemblr-daemon`.
{
  inputs,
  osConfig,
  pkgs,
  ...
}: {
  imports = [
    inputs.ensemblr.homeManagerModules.ensemblr
  ];

  programs.ensemblr = {
    enable = true;
    ui.autostart = true;
    # The range the firewall opens (../../modules/networking.nix).
    portRange = {inherit (osConfig.programs.ensemblr.portRange) from to;};
    # shortcut: nixpkgs#537108's cargo hook points JEMALLOC_OVERRIDE at a
    # system jemalloc that doesn't exist; the package builds its own. Drop
    # once ensemblr-hq/ensemblr's nix/ensemblr.nix sets dontCargoUseSystemLibs.
    package = inputs.ensemblr.packages.${pkgs.stdenv.hostPlatform.system}.ensemblr.overrideAttrs {
      dontCargoUseSystemLibs = true;
    };
  };
}
