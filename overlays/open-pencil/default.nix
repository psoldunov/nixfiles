# OpenPencil — open-source design editor that opens and saves Figma files. Not
# in nixpkgs, so this repackages the upstream .deb: a single Tauri binary that
# runs on the system WebKitGTK, patched with autoPatchelf. The AppImage is
# four times the size because it bundles its own, older WebKitGTK.
#
# OPENPENCIL_SELF_UPDATE=0 is upstream's switch for packagers. It turns off the
# in-app updater, which cannot write to the store, so the pin in pin.json is
# the version that runs.
#
# `update_system` refreshes the pin before every rebuild. To refresh it on its
# own, run `update_open_pencil` (optionally with a version such as `0.19.0`)
# and rebuild.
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
in {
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
