{pkgs, ...}: {
  # pi, the shared CLI set and the system scripts come from
  # modules/home/workstation; Whopper-only scripts from ./scripts.
  #
  # KDE-native picks: Plasma already ships Elisa (music) and KFontView (fonts),
  # so no GNOME counterparts here. KDE ISO Image Writer writes install media,
  # Filelight maps disk usage and Tremotesf drives the Transmission daemon on
  # BigTasty.
  home.packages = with pkgs; [
    zed-editor
    spotify
    ledger-live-desktop
    beets
    bruno
    discord
    qFlipper
    geekbench
    zoom-us
    mise
    nodejs_24
    deno
    cargo
    obsidian
    plexamp
    fladder
    pcsx2
    duckstation
    heroic
    bchunk
    lutris
    shipments
    steam-rom-manager
    kdePackages.isoimagewriter
    kdePackages.filelight
    parted
    lsof
    # OCR. The Macs take Homebrew's: cache.nixos.org has no aarch64-darwin build.
    tesseract
    prismlauncher
    ryubing
    picard
    telegram-desktop
    thunderbird
    slack
    protonup-qt
    protonup-ng
    via
    ookla-speedtest
    motrix
    tremotesf
    bambu-studio-bin
    # The desktop app's runner calls amp-cli; overlays/amp-desktop explains.
    amp-desktop
    amp-cli
    open-pencil
    rustyfiles
    # The ROCm build adds HIP, so Cycles renders on the 7900 XTX.
    pkgsRocm.blender
  ];
}
