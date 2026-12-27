# Whopper-local nix knobs: nix-path, the gaming binary cache, and build
# throttling so a heavy rebuild doesn't bog down the desktop.
# The host-agnostic settings (warn-dirty, experimental-features,
# auto-optimise-store, trusted-users) live in modules/nixos/nix.nix.
{
  config,
  inputs,
  pkgs,
  ...
}: {
  # Runtime libraries for the generic Linux Chromium that Playwright
  # downloads into ~/.cache/ms-playwright when a project's @playwright/test
  # is newer than playwright-driver (see modules/home/workstation/playwright.nix).
  # Without them it dies on `libglib-2.0.so.0: cannot open shared object`.
  # The list mirrors the buildInputs of nixpkgs' playwright chromium.nix.
  programs.nix-ld.libraries = with pkgs; [
    alsa-lib
    at-spi2-atk
    atk
    cairo
    cups
    dbus
    expat
    glib
    libgbm
    libGL
    libxkbcommon
    nspr
    nss
    pango
    systemd
    vulkan-loader
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
  ];

  nix = {
    settings.nix-path = ["nixpkgs=${inputs.nixpkgs}"];

    # GitHub token for private flake inputs, such as
    # psoldunov/electron-linux-ports and psoldunov/clokkr. It is the
    # fine-grained PAT "nix-private-flake": read-only Contents, scoped to the
    # private repos the flake pulls; grant it each new one there.
    # The secret binds the token to `github.com/psoldunov`, not all of
    # github.com, so Nix fetches public inputs anonymously. Orgs that restrict
    # fine-grained PATs (ensemblr-hq rejects ones that live over 366 days)
    # answer 403 to any request that carries the token, even for a public repo.
    # `!include` skips a missing file, so evaluation still works before
    # sops-nix has decrypted the secret.
    extraOptions = ''
      !include ${config.sops.secrets.NIX_ACCESS_TOKENS.path}
    '';

    # Builds only get CPU time and disk I/O that nothing else wants, so
    # interactive work always preempts them.
    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";

    settings = {
      # 4 derivations x 4 threads = 16 of 24 threads at most. The defaults
      # (24 x all cores) can oversubscribe the CPU and blow through RAM on
      # big C++ builds.
      max-jobs = 4;
      cores = 4;

      substituters = [
        "https://cache.nixos.org/"
        "https://nix-gaming.cachix.org"
      ];
      trusted-public-keys = [
        "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
      ];
    };
  };
}
