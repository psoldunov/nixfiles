# Bun 1.5.0 while nixpkgs still ships 1.4.5. nixpkgs' package unpacks
# upstream's release zip and builds its URL from the version, so this swaps in
# the version and the hash of the x86_64-linux zip; the rest stays nixpkgs'.
#
# Once nixpkgs reaches this version its own package wins, so a stale pin never
# downgrades bun. Delete this file then.
#
# The Macs take their everyday bun from mise (modules/home/darwin/mise.nix).
_final: prev: let
  version = "1.5.0";
in {
  bun =
    if prev.lib.versionOlder prev.bun.version version
    then
      prev.bun.overrideAttrs (old: {
        inherit version;
        src = old.src.overrideAttrs {
          outputHash = "sha256-leV+7L4V1FcLA1O60Onu4zZWyKTlM67oZ3ga2+LacB0=";
        };
      })
    else prev.bun;
}
