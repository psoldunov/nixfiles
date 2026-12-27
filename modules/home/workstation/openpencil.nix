# Lets OpenPencil use Claude Code and Codex (overlays/open-pencil). The app
# itself comes from the same overlay on Whopper and from Homebrew on the Macs.
#
# The app only starts an agent when its MCP server has the same major.minor
# version, so `fleet update` moves both. On a Mac the app would also update
# itself and leave the server behind; the agent below turns that off for apps
# started after login. A plain `fleet rebuild` never upgrades casks, so a Mac
# that rebuilds onto a newer pin needs `fleet update` to match again.
{
  lib,
  pkgs,
  ...
}: {
  home.packages = [pkgs.open-pencil-agents];

  launchd.agents.openpencil-env = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    enable = true;
    config = {
      ProgramArguments = ["/bin/launchctl" "setenv" "OPENPENCIL_SELF_UPDATE" "0"];
      RunAtLoad = true;
    };
  };
}
