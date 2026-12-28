# Command-line tools every workstation gets from nixpkgs. The shared shell
# config leans on some of them (lsd and bat back the `ls` and `cat`
# aliases). Linux-only tools stay in hosts/whopper; the Macs' extras are in
# modules/home/darwin/packages.nix. Runtimes and toolchains are per host:
# Whopper takes node, bun, deno and cargo from nixpkgs, the Macs from mise
# and rustup.
#
# glab reads the shared GitLab token from secrets/shared.yaml at run time, so
# it works outside interactive shells too (git credential helpers, agents).
# A GITLAB_TOKEN already in the environment wins. The token covers glab's API
# calls only; git reaches gitlab.com over SSH, like github.com.
{
  config,
  pkgs,
  ...
}: let
  gitlabToken = config.sops.secrets.GITLAB_TOKEN.path;
  glabWithToken = pkgs.symlinkJoin {
    name = "glab";
    paths = [pkgs.glab];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/glab --run '
        if [ -z "''${GITLAB_TOKEN-}" ] && [ -r ${gitlabToken} ]; then
          export GITLAB_TOKEN="$(< ${gitlabToken})"
        fi'
    '';
  };

  # nixpkgs fails a Python build whose pname is not the project's PyPI name
  # (cmakelang and cmakelint here). Drop this per package once nixpkgs fixes
  # it: cmake-format is fixed by NixOS/nixpkgs#607566, cmake-lint is not yet.
  withoutMetadataCheck = pkg: pkg.overrideAttrs {dontCheckPythonMetadata = true;};

  # devenv's Nix 2.35 fork does not compile against the libgit2 2.0 that
  # nixComponents_git moved to, so package it like Nix 2.35. Drop this once
  # NixOS/nixpkgs#607650 reaches nixos-unstable.
  devenvOnNix235 = pkgs.devenv.override {
    nixVersions = pkgs.nixVersions // {nixComponents_git = pkgs.nixVersions.nixComponents_2_35;};
  };
in {
  sops.secrets.GITLAB_TOKEN.sopsFile = ../../../secrets/shared.yaml;

  home.packages = with pkgs; [
    # Shell
    bat
    lsd
    ripgrep
    jq
    wget
    unzip
    p7zip
    tmux
    tldr
    socat
    dig
    iperf
    translate-shell

    # Charm
    glow
    gum
    pop
    skate
    soft-serve
    vhs
    wishlist

    # Nix
    alejandra
    cachix
    devenvOnNix235
    nil
    nix-prefetch-scripts
    nixd
    nixpkgs-fmt

    # Secrets and keys
    age-plugin-yubikey
    infisical
    mkcert
    openssl
    sops
    yubikey-manager

    # Development
    biome
    clang-tools
    cloudflared
    cmake
    (withoutMetadataCheck cmake-format)
    (withoutMetadataCheck cmake-lint)
    dive
    glabWithToken
    go
    neovim
    php
    pkg-config
    typescript
    uv

    # Media and documents
    ffmpeg-full
    imagemagick
    libwebp
    woff2
  ];
}
