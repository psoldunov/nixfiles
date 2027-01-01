# System-wide hotkeys on the Macs, run by the skhd daemon.
#
# skhd needs the Accessibility permission (System Settings > Privacy &
# Security), granted by hand once per Mac. macOS ties the grant to the
# binary, so it can ask again after an update changes skhd's store path.
{
  services.skhd = {
    enable = true;
    # Option+Return opens a new Ghostty window, like Meta+Return on Whopper.
    # -n starts a separate Ghostty for each one, so Cmd+Q closes only the
    # window in front.
    skhdConfig = "alt - return : open -na Ghostty";
  };
}
