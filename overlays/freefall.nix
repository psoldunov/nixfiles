# Freefall — voice and screen agent, wrapped from the official release
# AppImage. The Linux build is an upstream preview: a terminal client plus the
# bundled Python "brain", with no window and no voice input.
#
# The pin moves by hand, not through `update_system`: this program reads the
# screen and drives the pointer, so a new release gets a look first. To bump,
# set `version` and refresh the hash with
#   nix store prefetch-file https://github.com/walidboulanouar/freefall/releases/download/v<version>/Freefall-linux-x86_64.AppImage
self: super: let
  pname = "freefall";
  version = "0.3.2";

  src = super.fetchurl {
    url = "https://github.com/walidboulanouar/freefall/releases/download/v${version}/Freefall-linux-x86_64.AppImage";
    hash = "sha256-ixapp1OEp/h97La9fJCEP/DgVTbyZtydE7RGx0USZvk=";
  };

  appimageContents = super.appimageTools.extract {inherit pname version src;};
in {
  # Patched to run on the host instead of through appimageTools' sandbox. In
  # there root's files show up as owned by `nobody`, and Freefall only starts a
  # Codex CLI that root or the user owns.
  freefall = super.stdenv.mkDerivation {
    inherit pname version;
    src = appimageContents;

    nativeBuildInputs = [super.autoPatchelfHook super.makeWrapper];
    buildInputs = [
      super.libxcrypt-legacy
      super.pipewire
      super.stdenv.cc.cc.lib
      super.zlib
    ];
    dontStrip = true;

    # - needs-libpipewire makes AppRun look for a system-wide libpipewire; the
    #   client is patched to find its own.
    # - `chatgpt:` plans with the signed-in Codex CLI on the ChatGPT plan. Set
    #   FREEFALL_PROVIDER to use another model.
    # - The client registers with the desktop portal as `ai.freefall.app`,
    #   which needs a desktop file of that name before the stop shortcut can
    #   bind. NoDisplay keeps it out of the launcher: with no arguments the
    #   client checks its connection and exits.
    installPhase = ''
      runHook preInstall

      mkdir -p $out/lib/freefall
      cp -r AppRun python usr $out/lib/freefall
      rm $out/lib/freefall/usr/share/freefall/needs-libpipewire
      makeWrapper $out/lib/freefall/AppRun $out/bin/freefall \
        --set-default FREEFALL_PROVIDER chatgpt:

      install -Dm644 freefall.desktop $out/share/applications/ai.freefall.app.desktop
      echo 'NoDisplay=true' >> $out/share/applications/ai.freefall.app.desktop
      install -Dm444 freefall.svg -t $out/share/icons/hicolor/scalable/apps

      runHook postInstall
    '';

    meta = {
      description = "Voice and screen agent that works with any model (upstream AppImage)";
      homepage = "https://github.com/walidboulanouar/freefall";
      license = super.lib.licenses.mit;
      sourceProvenance = [super.lib.sourceTypes.binaryNativeCode];
      mainProgram = "freefall";
      platforms = ["x86_64-linux"];
    };
  };
}
