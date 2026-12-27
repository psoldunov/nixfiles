# Notion — Linux rebuild of Notion's desktop client, from the
# electron-linux-ports flake. It builds against nixpkgs' Electron 45 and
# installs a `notion` binary, a desktop entry, and icons. Bump it, with the
# other ports, with `nix flake update electron-linux-ports`.
#
# The package is unfree, but the flake's `packages` output allows it on its
# own, so no allowUnfree entry is needed here. The notion:// handler lives in
# hosts/whopper/mime-defaults.nix; sign-in through the browser needs it.
#
# Started at login: --open-at-login loads Notion's window without showing it.
# The tray icon is Notion's own setting: it shows while both the menu bar icon
# and Command Search are on. Notion's "Open at login" writes this same file
# name; leave it on, since switching it off deletes this entry.
{
  inputs,
  lib,
  pkgs,
  ...
}: let
  notion = inputs.electron-linux-ports.packages.${pkgs.stdenv.hostPlatform.system}.notion-desktop;
in {
  home.packages = [notion];

  xdg.configFile."autostart/notion.desktop" = {
    source = "${pkgs.makeDesktopItem {
      name = "notion";
      desktopName = "Notion";
      icon = "notiondesktop";
      exec = "${lib.getExe notion} --open-at-login";
      terminal = false;
    }}/share/applications/notion.desktop";
    force = true;
  };
}
