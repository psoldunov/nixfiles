# Global bun packages (`bun add -g`), declared. npm CLIs with no nixpkgs or
# Homebrew build go here. Imported by ../workstation (Whopper, BigMac,
# MacFlurry) and hosts/bigtasty/home/agents.nix. This file holds the list
# every one of them gets; a host adds its own with
# `programs.bun.globalPackages`, which merges with this one.
#
# The list is the truth: activation installs what is missing from
# ~/.bun/install/global and removes what the list does not name, so a
# `bun add -g` by hand lasts until the next rebuild. An empty list leaves
# the folder alone. Entries are npm names with an optional @version. A
# package already present is not upgraded or re-pinned; `bun update -g`
# does that. Installs need the network, and a failed one only warns, so a
# registry outage does not block a rebuild.
#
# Activation runs nixpkgs' bun on every host. The Macs' everyday bun comes
# from mise (../darwin/mise.nix); both use the same ~/.bun folder, and
# ~/.bun/bin is on PATH through ../shell/shell.nix.
{
  config,
  lib,
  pkgs,
  ...
}: let
  packages = config.programs.bun.globalPackages;
  nameOf = spec: builtins.head (builtins.match "(@?[^@]+).*" spec);
  wanted = lib.concatMapStringsSep " " (spec: "[${lib.escapeShellArg (nameOf spec)}]=${lib.escapeShellArg spec}") packages;
  bun = lib.getExe pkgs.bun;
  jq = lib.getExe pkgs.jq;
in {
  options.programs.bun.globalPackages = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [];
    example = ["vercel" "@sanity/cli@4"];
    description = "npm packages bun installs globally. Activation removes any global package not listed.";
  };

  config = {
    # The skill Nix links for Claude Code and Codex (inputs.playwright-cli)
    # drives this binary.
    programs.bun.globalPackages = ["@playwright/cli"];

    home.activation.bunGlobalPackages = lib.mkIf (packages != []) (lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [[ -v DRY_RUN ]]; then
        echo "Would sync bun global packages: ${lib.concatStringsSep " " packages}"
      else
        (
          cd "$HOME"
          global="$HOME/.bun/install/global"
          declare -A wanted=(${wanted})
          declare -A have=()
          if [[ -f "$global/package.json" ]]; then
            while IFS= read -r name; do
              have[$name]=1
            done < <(${jq} -r '.dependencies // {} | keys[]' "$global/package.json")
          fi

          extra=()
          for name in "''${!have[@]}"; do
            [[ -v wanted[$name] ]] || extra+=("$name")
          done
          missing=()
          for name in "''${!wanted[@]}"; do
            if [[ ! -v have[$name] || ! -f "$global/node_modules/$name/package.json" ]]; then
              missing+=("''${wanted[$name]}")
            fi
          done

          if (( ''${#extra[@]} )) && ! ${bun} remove --global "''${extra[@]}"; then
            echo "warning: bun could not remove global packages: ''${extra[*]}" >&2
          fi
          if (( ''${#missing[@]} )) && ! ${bun} add --global "''${missing[@]}"; then
            echo "warning: bun could not install global packages: ''${missing[*]}" >&2
          fi
        )
      fi
    '');
  };
}
