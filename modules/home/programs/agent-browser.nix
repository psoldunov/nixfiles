# agent-browser (vercel-labs/agent-browser), the browser-automation CLI for
# agents, on the hosts that run them: the workstations (../workstation) and
# BigTasty (hosts/bigtasty/home/agents.nix). BigKing, a NAS, goes without.
#
# NixOS cannot run the Chrome for Testing that `agent-browser install`
# downloads, so the Linux hosts point it at Playwright's Nix-built Chromium,
# the build ../workstation/playwright.nix gives the Playwright MCP server.
# The Macs find the google-chrome cask on their own.
{
  lib,
  pkgs,
  ...
}: let
  playwright = pkgs.playwright-driver;
in {
  home.packages = [pkgs.agent-browser];

  home.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    AGENT_BROWSER_EXECUTABLE_PATH = "${playwright.browsers-chromium}/chromium-${playwright.browsersJSON.chromium.revision}/chrome-linux64/chrome";
    # Without it Whopper's desktop session gets no WebGL at all; with it, the
    # GPU. Where there is no display (ssh, BigTasty), Chromium renders in
    # software with or without it.
    AGENT_BROWSER_ARGS = "--use-angle=gl";
  };
}
