# rustyfiles, a file manager written in Rust. It is not in nixpkgs, and its
# Linux port is a beta, so this repackages the .deb from the GitHub release: one
# prebuilt binary, a desktop entry and icons.
#
# The version is pinned here and `update_system` does not refresh it. To bump
# it, change `version` and take the new hash from the failed build.
self: super: {
  rustyfiles = super.stdenv.mkDerivation (finalAttrs: {
    pname = "rustyfiles";
    version = "1.3.4";

    src = super.fetchurl {
      url = "https://github.com/gelenmedya/rustyfiles/releases/download/v${finalAttrs.version}/rustyfiles-linux-x86_64.deb";
      hash = "sha256-gRIetqRqNnilcrmQofMxQ0pwSmhEgu/Z9nIHijsCnsA=";
    };

    nativeBuildInputs = with super; [
      dpkg
      autoPatchelfHook
    ];

    buildInputs = with super; [
      (lib.getLib stdenv.cc.cc)
      libxcb
      libxkbcommon
    ];

    # Loaded with dlopen, so autoPatchelf cannot find them in the binary.
    runtimeDependencies = with super; [
      libGL
      vulkan-loader
      wayland
    ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r usr/bin usr/share $out/
      substituteInPlace $out/share/applications/rustyfiles.desktop \
        --replace-fail /usr/bin/rustyfiles rustyfiles
      runHook postInstall
    '';

    meta = {
      description = "File manager with tabs, dual panes and archives as folders (upstream .deb)";
      homepage = "https://github.com/gelenmedya/rustyfiles";
      license = super.lib.licenses.mit;
      sourceProvenance = [super.lib.sourceTypes.binaryNativeCode];
      mainProgram = "rustyfiles";
      platforms = ["x86_64-linux"];
    };
  });
}
