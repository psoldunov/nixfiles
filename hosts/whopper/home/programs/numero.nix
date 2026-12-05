# Numero — Numi-style text calculator in Rust and GPUI, from its own flake.
# The package installs the `numero-app` window, the `numero` terminal
# calculator, the dev.soldunov.numero desktop entry and the icons. It builds
# from source: the first rebuild after a bump compiles the whole workspace.
# Bump it with `nix flake update numero`.
#
# The numero:// handler lives in hosts/whopper/mime-defaults.nix.
#
# aws-lc: since bdc47e8 the workspace pulls in aws-lc-sys, and nixpkgs' cargo
# setup hook exports AWS_LC_SYS_USE_SYSTEM=1, so the build panics unless a
# system AWS-LC is in buildInputs. Numero's own nix/package.nix lacks it;
# drop this override once that file lists `aws-lc`.
{
  inputs,
  pkgs,
  ...
}: {
  home.packages = [
    (inputs.numero.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      buildInputs = old.buildInputs ++ [pkgs.aws-lc];
    }))
  ];
}
