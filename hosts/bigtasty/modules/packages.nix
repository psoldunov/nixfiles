{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    claude-code
    # Installed system-wide as on Whopper; ../home/agents.nix configures it.
    codex
    muse-code
    bun
    pnpm
    cargo
    rustc
    clippy
    rustfmt
    rust-analyzer
    # rustc links with `cc`, which BigTasty has from nowhere else.
    gcc
    copr-cli
    ghostty
    sops
    thunderbolt
    syncthing
    usbutils
    pciutils
    alejandra
    vscode
    nodejs
    ffmpeg-full
    htop
    trashy
    vdpauinfo
    libva-utils
    bat
    tmux
    lm_sensors
    btop
    lsd
    mdadm
    glib
    nixd
    iperf
    distrobox-tui
    distrobox
    fzf
    libheif
    nvtop
    libavif
    cloudflared
    libvdpau
    imagemagick
    neovim
    wget
    yazi
    fastfetch
    (python3.withPackages (p:
      with p; [
        pygobject3
        gst-python
        numpy
        pyinotify
        pip
        mutagen
        poetry-core
        sentencepiece
      ]))
  ];
}
