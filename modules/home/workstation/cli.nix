# Command-line tools every workstation gets from nixpkgs. The shared shell
# config leans on some of them (lsd and bat back the `ls` and `cat`
# aliases). Linux-only tools stay in hosts/whopper; the Macs' extras are in
# modules/home/darwin/packages.nix. Runtimes and toolchains are per host:
# Whopper takes node, bun, deno and cargo from nixpkgs, the Macs from mise
# and rustup.
#
# glab reads the shared GitLab token from secrets/shared.yaml at run time, so
# it works outside interactive shells too (git credential helpers, agents).
# A GITLAB_TOKEN already in the environment wins. Git talks to gitlab.com over
# HTTPS with that token, through glab's credential helper; no SSH key needed.
{
  config,
  lib,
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
in {
  sops.secrets.GITLAB_TOKEN.sopsFile = ../../../secrets/shared.yaml;

  # The empty entry drops inherited helpers (the macOS keychain) for GitLab.
  programs.git.settings.credential."https://gitlab.com".helper = [
    ""
    "!${glabWithToken}/bin/glab auth git-credential"
  ];

  # glab's config.yml is its own mutable file, so set the protocol in place.
  home.activation.glabGitProtocol = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run ${glabWithToken}/bin/glab config set --global git_protocol https
    run ${glabWithToken}/bin/glab config set --global --host gitlab.com git_protocol https
  '';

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
    devenv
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
    cmake-format
    cmake-lint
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
