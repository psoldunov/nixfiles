# Atuin on the Macs from upstream's release binary instead of a source
# build. Its test suite segfaults on these Macs (history_delete, SIGSEGV),
# and turning the tests off changes the hash, so cache.nixos.org never had
# our build and every nixpkgs bump compiled atuin on each Mac. The release
# binary links only macOS system libraries.
#
# It follows nixpkgs' atuin version. When nixpkgs moves to a version with no
# hash below, the Macs keep the newest release listed here (no Mac ever
# compiles atuin) and evaluation warns. To add the hash, run
#   nix store prefetch-file https://github.com/atuinsh/atuin/releases/download/v<version>/atuin-aarch64-apple-darwin.tar.gz
final: prev: let
  inherit (prev) lib;
  hashes = {
    "18.23.0" = "sha256-yYi+HN4ZzXKVzmS8i5VdQvsYVeUifLZAyH/AnIQIw/w=";
    "18.24.5" = "sha256-ZE6S1WZ+LrvAB1jHHVl0vJB9I46qbNwysk63Pc5/mlo=";
    "18.24.6" = "sha256-dWt9L4y5GdKYiOpSsvsZq6ku1S3bykVoOQiMzGMlf1s=";
    "18.24.8" = "sha256-HDO7Zyzwnuz1lVeK0xNuQVo+VOs03pIkf2N9H6nq5og=";
    "18.26.0" = "sha256-0zlRbtYepVCwv9PFN29U0bM6dqrao6+4SFcguavdHJc=";
    "18.28.0" = "sha256-XNc1+FIqICJJs3FwfasJvXhmnFV/rGwxNgh4/nqGHDQ=";
  };
  newest = lib.last (lib.sort lib.versionOlder (lib.attrNames hashes));
  version =
    if hashes ? ${prev.atuin.version}
    then prev.atuin.version
    else
      lib.warn
      "overlays/atuin-darwin.nix has no release hash for atuin ${prev.atuin.version}, so the Macs keep ${newest}"
      newest;
  fromRelease = prev.stdenvNoCC.mkDerivation {
    pname = "atuin";
    inherit version;
    src = prev.fetchurl {
      url = "https://github.com/atuinsh/atuin/releases/download/v${version}/atuin-aarch64-apple-darwin.tar.gz";
      hash = hashes.${version};
    };
    nativeBuildInputs = [prev.installShellFiles];
    installPhase = ''
      runHook preInstall
      install -Dm755 atuin $out/bin/atuin
      installShellCompletion --cmd atuin \
        --bash <($out/bin/atuin gen-completions -s bash) \
        --fish <($out/bin/atuin gen-completions -s fish) \
        --zsh <($out/bin/atuin gen-completions -s zsh)
      runHook postInstall
    '';
    # Stripping would break the binary's code signature.
    dontFixup = true;
    meta =
      prev.atuin.meta
      // {
        platforms = ["aarch64-darwin"];
        sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      };
  };
in {
  atuin =
    if prev.stdenv.hostPlatform.system == "aarch64-darwin"
    then fromRelease
    else prev.atuin;
}
