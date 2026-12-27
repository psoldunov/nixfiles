# Notion Calendar — Linux rebuild of Notion Calendar's desktop client, from
# the electron-linux-ports flake. It builds against nixpkgs' Electron 45 and
# installs a `notion-calendar` binary, a desktop entry, and icons. Bump it,
# with the other ports, with `nix flake update electron-linux-ports`.
#
# The package is unfree, but the flake's `packages` output allows it on its
# own, so no allowUnfree entry is needed here. The cron:// handler lives in
# hosts/whopper/mime-defaults.nix; sign-in through the browser needs it.
# Thunderbird holds the .ics default.
#
# Started at login in the background: --start-hidden starts it in the tray.
#
# The autostart file name is the one the app's own "Open at login" writes.
# Leave that setting on: switching it off deletes this entry until the next
# rebuild. The app also tries to rewrite the entry on every start, which
# fails on the read-only link and only logs an error.
{
  inputs,
  lib,
  pkgs,
  ...
}: let
  notion-calendar = inputs.electron-linux-ports.packages.${pkgs.stdenv.hostPlatform.system}.notion-calendar-desktop;
in {
  home.packages = [notion-calendar];

  xdg.configFile."autostart/notion-calendar.desktop" = {
    source = "${pkgs.makeDesktopItem {
      name = "notion-calendar";
      desktopName = "Notion Calendar";
      icon = "notioncalendardesktop";
      exec = "${lib.getExe notion-calendar} --process-start-args --from-login --start-hidden";
      terminal = false;
    }}/share/applications/notion-calendar.desktop";
    force = true;
  };
}
