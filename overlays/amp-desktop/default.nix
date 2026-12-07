# Amp desktop app — not in nixpkgs. Upstream ships Linux builds only through
# its apt/dnf/pacman repositories, so this repackages the x86_64 .deb from the
# apt repository: an Electron app whose bundled Chromium is patched with
# autoPatchelf, like nixpkgs' beekeeper-studio.
#
# The app's runner calls the `amp` CLI (amp-cli from nixpkgs), which it looks
# up on the login PATH and starts as the systemd user unit
# `amp-desktop-runner.service`. It updates itself only through the system
# package manager, so the pin in pin.json is the version that runs.
#
# `update_system` refreshes the pin before every rebuild. To refresh it on its
# own, run `update_amp_desktop` and rebuild.
self: super: let
  pin = super.lib.importJSON ./pin.json;
  inherit (pin) version;
in {
  amp-desktop = super.stdenv.mkDerivation {
    pname = "amp-desktop";
    inherit version;

    src = super.fetchurl {
      url = "https://static.ampcode.com/linux/${version}/amp-desktop-${version}-amd64.deb";
      inherit (pin) hash;
    };

    nativeBuildInputs = with super; [
      dpkg
      autoPatchelfHook
      makeWrapper
    ];

    buildInputs = with super; [
      (lib.getLib stdenv.cc.cc)
      alsa-lib
      at-spi2-core
      cairo
      cups
      dbus
      expat
      gdk-pixbuf
      glib
      gtk3
      libdrm
      libgbm
      libxkbcommon
      libx11
      libxcb
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxrandr
      nspr
      nss
      pango
      systemdLibs
    ];

    # Chromium dlopens these instead of linking them: GL, udev, desktop
    # notifications, the Secret Service keyring and the tray icon.
    runtimeDependencies = with super; [
      (lib.getLib systemdLibs)
      libGL
      libnotify
      libsecret
      libayatana-appindicator
    ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/bin $out/opt $out/share/applications
      cp -r opt/amp $out/opt/amp
      cp -r usr/share/icons $out/share/icons
      install -Dm444 usr/share/applications/amp-desktop.desktop -t $out/share/applications
      substituteInPlace $out/share/applications/amp-desktop.desktop \
        --replace-fail /opt/amp/amp-desktop amp-desktop
      makeWrapper $out/opt/amp/amp-desktop $out/bin/amp-desktop \
        --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
      runHook postInstall
    '';

    meta = {
      description = "Amp coding agent desktop app (upstream .deb)";
      homepage = "https://ampcode.com/app";
      license = super.lib.licenses.unfree;
      sourceProvenance = [super.lib.sourceTypes.binaryNativeCode];
      mainProgram = "amp-desktop";
      platforms = ["x86_64-linux"];
    };
  };
}
