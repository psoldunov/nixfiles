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
    (import ../../../overlays/pi-coding-agent)
    (import ../../../overlays/bun.nix)
    (import ../../../overlays/bambu-studio.nix)
    (import ../../../overlays/periphery.nix)
    (import ../../../overlays/solaar.nix {src = inputs.solaar;})
    (import ../../../overlays/mailspring)
    (import ../../../overlays/amp-desktop)
    (import ../../../overlays/open-pencil)
  ];
}
