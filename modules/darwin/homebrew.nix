# What every Mac takes from Homebrew. hosts/<host>/modules/homebrew.nix
# adds the apps only that host gets, so a GUI app lives here only when both
# BigMac and MacFlurry want it. nix-darwin merges the lists. The split:
#
#   - Every GUI app is a cask; App Store-only apps are masApps.
#   - Agent CLIs that ship several releases a week come from Homebrew
#     (codex, claude-code@latest and muse-code are casks), so they stay ahead
#     of nixpkgs.
#   - Formulae that live only in third-party taps, or are macOS-specific and
#     missing from nixpkgs, stay here too.
#   - Every other CLI comes from nixpkgs: the shared set in
#     modules/home/workstation/cli.nix plus modules/home/darwin/packages.nix.
#     pi comes from this repo's overlay; node, bun, deno and python come
#     from mise.
#
# `rebuild_system` installs what is missing and never upgrades
# (autoUpdate/upgrade off); `update_system` runs `brew update && brew
# upgrade` through `update_bleeding_edge`. With cleanup = "uninstall" a
# rebuild removes any formula, cask or tap that neither this file nor the
# host's lists, keeping app data.
{lib, ...}: {
  homebrew = {
    enable = true;

    onActivation = {
      autoUpdate = false;
      upgrade = false;
      cleanup = "uninstall";
    };

    # Sets HOMEBREW_BUNDLE_FILE, so a bare `brew bundle check` reads the
    # Brewfile generated from these modules.
    global.brewfile = true;

    # Homebrew 6+ refuses formulae and casks from untrusted third-party taps.
    taps =
      map (name: {
        inherit name;
        trusted = true;
      }) [
        "antoniorodr/memo"
        "browsh-org/browsh"
        "mongodb/brew"
        "nubjs/tap"
        "openclaw/tap"
        "psoldunov/tap"
        "steipete/tap"
        "teamookla/speedtest"
        "xykong/tap"
        "yakitrak/yakitrak"
      ];

    brews = [
      # Vendor CLIs that move faster than nixpkgs.
      "ctx7"
      "neonctl"
      "sanity"

      # macOS-specific, or absent from nixpkgs.
      "fallow"
      "libpq"
      "openai-whisper"
      "summarize"
      # nixpkgs' tesseract is not in cache.nixos.org for aarch64-darwin, so
      # every Mac compiled it.
      "tesseract"

      # Third-party taps.
      "antoniorodr/memo/memo"
      "browsh-org/browsh/browsh"
      "mongodb/brew/mongodb-database-tools"
      "nubjs/tap/nub"
      "openclaw/tap/gogcli"
      "steipete/tap/gifgrep"
      "steipete/tap/remindctl"
      "teamookla/speedtest/speedtest"
      "yakitrak/yakitrak/notesmd-cli"
    ];

    casks = [
      # Agent CLIs, upstream ships them as casks. claude-code@latest is
      # Anthropic's `latest` channel; Linux pins it in overlays/claude-code.
      "claude-code@latest"
      "codex"
      # Meta's `muse` CLI; Linux pins it in overlays/muse-code.
      "muse-code"
      # Vercel CLI; Homebrew ships it as a cask, no longer a formula.
      "vercel"
      "1password"
      "1password-cli"
      "balenaetcher"
      "bambu-studio"
      "bitwarden"
      "cleanshot"
      "cyberduck"
      "discord"
      "figma"
      "xykong/tap/flux-markdown"
      "font-jetbrains-mono-nerd-font"
      "ghostty"
      "github"
      "google-chrome"
      "iina"
      "linear"
      "localsend"
      "nextcloud"
      "notion"
      "notion-calendar"
      "notunes"
      "numi"
      "obsidian"
      # Its agent tools come from Nix (modules/home/workstation/openpencil.nix).
      "openpencil"
      "orbstack"
      "plexamp"
      "postman"
      "puremac"
      "rectangle"
      "screen-studio"
      "psoldunov/tap/skrepka"
      "slack"
      "spotify"
      "telegram-desktop"
      "tg-pro"
      "tinycast"
      # Also feeds Claude Code's statusline (modules/home/darwin/default.nix).
      "psoldunov/tap/token-station"
      "transmission-remote-gui"
      "transmit"
      "visual-studio-code"
      "vorssaint"
      "whatsapp"
      "zed"
      "zen"
      "zoom"
    ];

    # Installing these needs an App Store sign-in on the Mac.
    masApps = {
      "Developer" = 640199958;
      "Infuse" = 1136220934;
      "Parcel" = 375589283;
      "Velja" = 1607635845;
      "Xcode" = 497799835;
    };
  };

  # Homebrew's bin dirs after the Nix profiles, so Nix wins when a tool is in
  # both, but ahead of macOS's own /usr/bin. The homebrew module's
  # enable*Integration would prepend them instead.
  environment.systemPath = lib.mkOrder 1100 ["/opt/homebrew/bin" "/opt/homebrew/sbin"];

  environment.variables = {
    # Homebrew 7 asks for confirmation before every install and upgrade.
    HOMEBREW_NO_ASK = "1";
    HOMEBREW_NO_ENV_HINTS = "1";
  };
}
