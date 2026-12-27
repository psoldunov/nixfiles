# OpenPencil — open-source design editor that opens and saves Figma files. Not
# in nixpkgs, so this repackages the upstream .deb: a single Tauri binary that
# runs on the system WebKitGTK, patched with autoPatchelf. The AppImage is
# four times the size because it bundles its own, older WebKitGTK.
#
# OPENPENCIL_SELF_UPDATE=0 is upstream's switch for packagers. It turns off the
# in-app updater, which cannot write to the store, so the pin in pin.json is
# the version that runs.
#
# open-pencil-agents is what the app looks for on PATH to use Claude Code and
# Codex: their ACP adapters, which it starts, and its own MCP server, which
# gives them the canvas. The server must match the app's major.minor version,
# or the app refuses to start an agent. All three come from npm, locked
# together in agents/, whose integrity hashes are the only ones they need.
# nixpkgs has the adapters too, but its codex-acp trails upstream by a month
# and would rebuild and rerun its slow test suite at every codex bump.
#
# The Macs take open-pencil-agents from here and the app from Homebrew.
#
# `update_system` refreshes the pin and agents/ before every rebuild. To
# refresh them on their own, run `update_open_pencil` (optionally with a
# version such as `0.19.0`) and rebuild.
self: super: let
  pin = super.lib.importJSON ./pin.json;
  inherit (pin) version;

  # At every launch the app makes itself the openpencil:// handler through
  # `xdg-mime default`. That entry starts the unwrapped binary, and it replaces
  # the home-manager link at ~/.config/mimeapps.list with a plain file. This
  # drops that one call, so hosts/whopper/mime-defaults.nix stays in charge.
  xdgMime = super.writeShellScriptBin "xdg-mime" ''
    if [ "$1" = default ] && [ "$3" = x-scheme-handler/openpencil ]; then exit 0; fi
    exec ${super.xdg-utils}/bin/xdg-mime "$@"
  '';

  # The optional packages are Claude Code and Codex binaries for every
  # platform. The adapters run the installed ones instead.
  agentsLock = super.lib.importJSON ./agents/package-lock.json;
  agentModules = super.importNpmLock.buildNodeModules {
    npmRoot = ./agents;
    packageLock =
      agentsLock
      // {
        packages = super.lib.filterAttrs (_: p: !(p.optional or false)) agentsLock.packages;
      };
    inherit (super) nodejs;
    # npm's hidden lock names every tarball's store path, which would keep
    # all 300 in the closure.
    derivationArgs.postInstall = "rm $out/node_modules/.package-lock.json";
  };

  # The Macs' agent CLIs are casks (modules/darwin/homebrew.nix).
  agentCli = name: package:
    if super.stdenv.hostPlatform.isDarwin
    then "/opt/homebrew/bin/${name}"
    else super.lib.getExe package;
in {
  open-pencil-agents = super.runCommand "open-pencil-agents" {nativeBuildInputs = [super.makeWrapper];} ''
    bin=${agentModules}/node_modules/.bin
    makeWrapper $bin/claude-agent-acp $out/bin/claude-agent-acp \
      --set-default CLAUDE_CODE_EXECUTABLE ${agentCli "claude" self.claude-code}
    makeWrapper $bin/codex-acp $out/bin/codex-acp \
      --set-default CODEX_PATH ${agentCli "codex" self.codex}
    makeWrapper $bin/openpencil-mcp-http $out/bin/openpencil-mcp-http
  '';

  open-pencil = super.stdenv.mkDerivation {
    pname = "open-pencil";
    inherit version;

    src = super.fetchurl {
      url = "https://github.com/open-pencil/open-pencil/releases/download/v${version}/OpenPencil_${version}_amd64.deb";
      inherit (pin) hash;
    };

    nativeBuildInputs = with super; [
      dpkg
      autoPatchelfHook
      wrapGAppsHook3
    ];

    # glib-networking gives WebKit TLS; the GStreamer plugins give it media.
    buildInputs = with super; [
      (lib.getLib stdenv.cc.cc)
      cairo
      dbus
      fontconfig
      gdk-pixbuf
      glib
      glib-networking
      gst_all_1.gst-plugins-base
      gst_all_1.gst-plugins-good
      gtk3
      libsoup_3
      webkitgtk_4_1
    ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r usr/. $out
      runHook postInstall
    '';

    preFixup = ''
      gappsWrapperArgs+=(
        --set OPENPENCIL_SELF_UPDATE 0
        --prefix PATH : ${xdgMime}/bin
      )
    '';

    meta = {
      description = "Open-source design editor that opens and saves Figma files (upstream .deb)";
      homepage = "https://openpencil.dev";
      license = super.lib.licenses.mit;
      sourceProvenance = [super.lib.sourceTypes.binaryNativeCode];
      mainProgram = "OpenPencil";
      platforms = ["x86_64-linux"];
    };
  };
}
