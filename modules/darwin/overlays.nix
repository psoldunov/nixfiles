# The overlays the Macs need: pi, which tracks upstream releases instead of
# nixpkgs, OpenPencil's agent tools, plus macOS build fixes. Claude Code comes
# from the claude-code@latest cask (modules/darwin/homebrew.nix), not
# overlays/claude-code.
{...}: {
  nixpkgs.overlays = [
    (import ../../overlays/pi-coding-agent)
    (import ../../overlays/open-pencil)
    # Upstream's release binary, so no Mac compiles atuin.
    (import ../../overlays/atuin-darwin.nix)
    (_final: prev: {
      # nixpkgs builds this for Linux only. Upstream's configure handles
      # Darwin (it links a -bundle against the SDK's OpenPAM), so drop
      # linux-pam and allow the platform. Its /proc command-line lookup just
      # comes back empty here. Used by ./system.nix for ssh-agent sudo.
      pam_ssh_agent_auth = prev.pam_ssh_agent_auth.overrideAttrs (old: {
        buildInputs = builtins.filter (p: (p.pname or "") != "linux-pam") old.buildInputs;
        # Its bundled snprintf clashes with the SDK's fortify macros, and its
        # K&R-style openbsd-compat code predates C23, which autoconf would
        # otherwise pick for clang.
        hardeningDisable = (old.hardeningDisable or []) ++ ["fortify"];
        env = (old.env or {}) // {NIX_CFLAGS_COMPILE = "-D_FORTIFY_SOURCE=0";};
        preConfigure = (old.preConfigure or "") + "\nexport ac_cv_prog_cc_c23=no\n";
        meta = old.meta // {platforms = prev.lib.platforms.linux ++ prev.lib.platforms.darwin;};
      });

      # vvenc, which ffmpeg-full links, builds its bundled nlohmann_json with
      # -Werror, and libc++ 22 deprecates what that copy uses. Take nixpkgs'
      # nlohmann_json instead. Replacing the flag in place, the way nixpkgs'
      # own fix does, keeps its hash, so cache.nixos.org has the build. Drop
      # this once NixOS/nixpkgs#607837 reaches nixos-unstable.
      vvenc = prev.vvenc.overrideAttrs (old: {
        cmakeFlags =
          map (
            flag:
              if prev.lib.hasPrefix "-DVVENC_ENABLE_THIRDPARTY_JSON" flag
              then prev.lib.cmakeFeature "VVENC_ENABLE_THIRDPARTY_JSON" "SYSTEM"
              else flag
          )
          old.cmakeFlags;
      });

      # Zig's generated bootstrap C passes uintptr_t * where uint64_t * is
      # expected, which Clang 23 rejects. devenv needs this Zig through
      # libghostty-vt. The flag is the one nixpkgs' own fix adds, so the hash
      # matches its build. Drop this once NixOS/nixpkgs#608337 reaches
      # nixos-unstable.
      zig_0_16 = prev.zig_0_16.overrideAttrs (old: {
        cmakeFlags =
          old.cmakeFlags
          ++ [(prev.lib.cmakeFeature "CMAKE_C_FLAGS" "-Wno-error=incompatible-pointer-types")];
      });
    })
  ];
}
