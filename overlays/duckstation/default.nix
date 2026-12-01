# DuckStation — the PlayStation 1 emulator by stenzek. nixpkgs dropped its
# source build at upstream's request (the `duckstation` attr is now a throwing
# alias) and upstream only ships prebuilt AppImages for Linux, so we wrap the
# release AppImage in an FHS env with appimageTools and lift the desktop entry
# and icons out of it so Plasma lists it like a native app. The AppImage on
# `latest` ships no AppStream metainfo, so there is none to lift.
#
# Pinned (version + hash in pin.json next to this file) to the AppImage on the
# rolling `latest` (stable) release. The versioned `v0.1-NNNNN` releases no
# longer carry Linux AppImages. Upstream re-uploads `latest` in place, so a
# machine that lacks the pinned AppImage in its store fails the fixed-output
# hash once upstream moves on, until the pin is refreshed.
#
# `update_system` and `fleet update` refresh the pin, and prefetch the
# AppImage into the store, before every rebuild. To refresh it on its own,
# run `update_duckstation` and rebuild.
self: super: let
  pname = "duckstation";
  pin = super.lib.importJSON ./pin.json;
  inherit (pin) version;

  src = super.fetchurl {
    url = "https://github.com/stenzek/duckstation/releases/download/latest/DuckStation-x64.AppImage";
    inherit (pin) hash;
  };

  appimageContents = super.appimageTools.extract {inherit pname version src;};
in {
  duckstation = super.appimageTools.wrapType2 {
    inherit pname version src;

    # The AppImage bundles its own Qt. The Plasma session exports
    # QT_PLUGIN_PATH / QML2_IMPORT_PATH pointing at nixpkgs' Qt, whose plugins
    # the bundled Qt then loads and aborts on (Qt_6_PRIVATE_API mismatch).
    # QT_QPA_PLATFORMTHEME=kde names a plugin the bundle lacks; left unset,
    # DuckStation picks its bundled xdgdesktopportal theme (portal dialogs).
    # LD_LIBRARY_PATH carries /etc/sane-libs from the sane NixOS module;
    # DuckStation warns on startup when it is set, and the FHS env resolves
    # libraries through ld.so.conf anyway.
    profile = ''
      unset QT_PLUGIN_PATH QML2_IMPORT_PATH QT_QPA_PLATFORMTHEME LD_LIBRARY_PATH
    '';

    # The AppImage's entry runs `duckstation-qt`; the wrapper is `duckstation`.
    extraInstallCommands = ''
      install -Dm444 \
        ${appimageContents}/usr/share/applications/org.duckstation.DuckStation.desktop \
        -t $out/share/applications
      substituteInPlace $out/share/applications/org.duckstation.DuckStation.desktop \
        --replace-fail duckstation-qt duckstation
      cp -r --no-preserve=mode ${appimageContents}/usr/share/icons $out/share/icons
    '';

    meta = {
      description = "Fast PlayStation 1 emulator (upstream AppImage)";
      homepage = "https://www.duckstation.org";
      license = super.lib.licenses.cc-by-nc-nd-40;
      sourceProvenance = [super.lib.sourceTypes.binaryNativeCode];
      mainProgram = "duckstation";
      platforms = ["x86_64-linux"];
    };
  };
}
