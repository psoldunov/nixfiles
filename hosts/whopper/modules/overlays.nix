# Keep overlays to leaf packages. Overriding a shared library changes the
# hash of everything that links it, so none of that comes from
# cache.nixos.org any more: `openldap.doCheck = false` once made every rebuild
# compile all of Plasma, gnupg, libvirt and fwupd locally.
{inputs, ...}: {
  nixpkgs.overlays = [
    inputs.catppuccin-vsc.overlays.default
    (import ../../../overlays/discord.nix)
    (import ../../../overlays/mpv-mpris.nix)
    (import ../../../overlays/vapor-kde.nix)
    (import ../../../overlays/duckstation)
    (import ../../../overlays/motrix)
    (import ../../../overlays/muse-code)
    (import ../../../overlays/pi-coding-agent)
    (import ../../../overlays/bun.nix)
    (import ../../../overlays/bambu-studio.nix)
    (import ../../../overlays/periphery.nix)
    (import ../../../overlays/mailspring)
    (import ../../../overlays/amp-desktop)
    (import ../../../overlays/open-pencil)
    (_final: prev: {
      # hid-parser, which only Solaar uses here, caps flit-core below 4 and
      # nixpkgs now ships 4.2. This is nixpkgs' own fix; drop it once
      # NixOS/nixpkgs#607160 reaches nixos-unstable.
      pythonPackagesExtensions =
        prev.pythonPackagesExtensions
        ++ [
          (_pyFinal: pyPrev: {
            hid-parser = pyPrev.hid-parser.overridePythonAttrs {
              postPatch = ''
                substituteInPlace pyproject.toml \
                  --replace-fail "'flit_core >=3.2,<4'" "'flit_core'"
              '';
            };
          })
        ];
    })
  ];
}
