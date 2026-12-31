# Muse Code (Meta's `muse` CLI): tracks Meta's `muse-stable` channel instead
# of whatever nixpkgs last merged. nixpkgs' package already installs the
# native binary, so this overlay only swaps in the release pinned next to it.
# The binary runs without Meta's launcher script, which is what self-updates.
#
# If nixpkgs has caught up past the pin, its own package wins, so a stale pin
# never downgrades Muse Code.
#
# The Macs install Muse Code from Homebrew (modules/darwin/homebrew.nix).
#
# `update_system` refreshes pin.json before every rebuild. To refresh it on
# its own, run `update_muse_code` (optionally with a full version such as
# `1.5.5-R11585.1`) and rebuild.
final: prev: let
  pin = prev.lib.importJSON ./pin.json;
in {
  muse-code =
    if prev.lib.versionOlder pin.version prev.muse-code.version
    then prev.muse-code
    else
      prev.muse-code.overrideAttrs {
        inherit (pin) version;
        src = prev.fetchurl {
          name = "muse-code-${pin.version}-x86_64-linux";
          url = "https://lookaside.facebook.com/lookaside/muse/download/?channel=muse&version=${pin.version}-${pin.build}&file=muse-x86-linux";
          inherit (pin) hash;
        };
      };
}
