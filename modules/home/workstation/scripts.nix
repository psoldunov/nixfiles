# Shell scripts exposed on $PATH on both workstations. Every script defined
# here ends up in home.packages, so callers can use bare binary names instead
# of Nix store paths. Whopper-only scripts live in hosts/whopper/home/scripts.
{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  jq = lib.getExe pkgs.jq;

  # Pins overlays/claude-code to a release manifest from Anthropic's `latest`
  # channel (or the version given as $1). The manifest carries each
  # platform's sha256, so the pin is a plain file and needs no prefetch.
  update_claude_code = pkgs.writeShellScriptBin "update_claude_code" ''
    set -euo pipefail
    FLAKE_DIR="''${FLAKE_DIR:-''${HOME}/.nixfiles}"
    BASE_URL="https://downloads.claude.ai/claude-code-releases"
    TARGET="$FLAKE_DIR/overlays/claude-code/manifest.zst.json"
    VERSION="''${1:-$(${pkgs.curl}/bin/curl -fsSL "$BASE_URL/latest")}"
    if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "update_claude_code: unexpected version '$VERSION'" >&2
      exit 1
    fi
    CURRENT="$(${jq} -r .version "$TARGET" 2>/dev/null || echo none)"
    if [ "$CURRENT" = "$VERSION" ]; then
      echo "Claude Code already pinned at $VERSION."
      exit 0
    fi
    TMP="$(mktemp)"
    trap 'rm -f "$TMP"' EXIT
    ${pkgs.curl}/bin/curl -fsSL "$BASE_URL/$VERSION/manifest.zst.json" -o "$TMP"
    # Whopper runs linux-x64 and BigMac darwin-arm64.
    if ! ${jq} -e --arg v "$VERSION" \
      '.version == $v and ([.platforms["linux-x64", "darwin-arm64"].checksum]
        | all(test("^[0-9a-f]{64}$")))' \
      "$TMP" >/dev/null; then
      echo "update_claude_code: manifest for $VERSION is malformed" >&2
      exit 1
    fi
    install -m 644 "$TMP" "$TARGET"
    echo "Claude Code pin: $CURRENT -> $VERSION"
  '';

  # Pins overlays/duckstation to the AppImage on the rolling `latest` (stable)
  # release. Upstream attaches Linux AppImages only to `latest` and `preview`;
  # the versioned `v0.1-NNNNN` releases carry Windows and macOS builds only.
  # `latest` is re-uploaded in place, so the pin records the asset's hash, and
  # its upload date as the version. GitHub's asset digest tells whether it
  # changed without downloading it. The AppImage is prefetched into the store,
  # so the next rebuild reuses it even after upstream replaces it.
  update_duckstation = pkgs.writeShellScriptBin "update_duckstation" ''
    set -euo pipefail
    FLAKE_DIR="''${FLAKE_DIR:-''${HOME}/.nixfiles}"
    REPO="stenzek/duckstation"
    ASSET="DuckStation-x64.AppImage"
    TARGET="$FLAKE_DIR/overlays/duckstation/pin.json"
    INFO="$(${pkgs.curl}/bin/curl -fsSL "https://api.github.com/repos/$REPO/releases/tags/latest" \
      | ${jq} -c --arg asset "$ASSET" '.assets[] | select(.name == $asset)')"
    VERSION="0.1-unstable-$(${jq} -r '.updated_at // empty | .[:10]' <<< "$INFO")"
    if ! [[ "$VERSION" =~ ^0\.1-unstable-[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
      echo "update_duckstation: no $ASSET on the latest release (version '$VERSION')" >&2
      exit 1
    fi
    CURRENT="$(${jq} -r .version "$TARGET" 2>/dev/null || echo none)"
    CURRENT_HASH="$(${jq} -r .hash "$TARGET" 2>/dev/null || echo none)"
    DIGEST="$(${jq} -r '.digest // empty | ltrimstr("sha256:")' <<< "$INFO")"
    if [ -n "$DIGEST" ] \
      && [ "$(nix hash convert --hash-algo sha256 --to sri "$DIGEST")" = "$CURRENT_HASH" ]; then
      echo "DuckStation already pinned at $CURRENT."
      exit 0
    fi
    URL="https://github.com/$REPO/releases/download/latest/$ASSET"
    HASH="$(nix store prefetch-file --json "$URL" | ${jq} -r .hash)"
    if ! [[ "$HASH" =~ ^sha256-[A-Za-z0-9+/]{43}=$ ]]; then
      echo "update_duckstation: unexpected hash '$HASH' for $URL" >&2
      exit 1
    fi
    TMP="$(mktemp)"
    trap 'rm -f "$TMP"' EXIT
    ${jq} -n --arg version "$VERSION" --arg hash "$HASH" \
      '{version: $version, hash: $hash}' > "$TMP"
    install -m 644 "$TMP" "$TARGET"
    echo "DuckStation pin: $CURRENT -> $VERSION"
  '';

  # Pins overlays/motrix to the highest `vX.Y.Z[-label.N]` release that ships
  # an x86_64 AppImage (or the version given as $1, e.g. 2.0.0-beta.46).
  # Prereleases count: the 2.x line ships only as betas, so GitHub's "latest"
  # release still points at 1.8.19. Releases sort by semver, prereleases
  # below their release. The AppImage is prefetched into the store, so the
  # next rebuild reuses it.
  update_motrix = pkgs.writeShellScriptBin "update_motrix" ''
    set -euo pipefail
    FLAKE_DIR="''${FLAKE_DIR:-''${HOME}/.nixfiles}"
    REPO="agalwood/Motrix"
    TARGET="$FLAKE_DIR/overlays/motrix/pin.json"
    VERSION="''${1:-$(${pkgs.curl}/bin/curl -fsSL "https://api.github.com/repos/$REPO/releases?per_page=50" \
      | ${jq} -r '[.[] | select(.draft | not)
          | (.tag_name | ltrimstr("v")) as $v
          | select(any(.assets[]; .name == "Motrix-\($v)-x86_64.AppImage"))
          | $v | capture("^(?<maj>[0-9]+)\\.(?<min>[0-9]+)\\.(?<pat>[0-9]+)(-(?<pl>[a-z]+)\\.(?<pn>[0-9]+))?$")
          | {v: "\(.maj).\(.min).\(.pat)\(if .pl then "-\(.pl).\(.pn)" else "" end)",
             key: [(.maj | tonumber), (.min | tonumber), (.pat | tonumber),
                   (if .pl then 0 else 1 end), (.pl // ""), ((.pn // "0") | tonumber)]}]
          | max_by(.key) | .v // empty')}"
    if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-z]+\.[0-9]+)?$ ]]; then
      echo "update_motrix: unexpected version '$VERSION'" >&2
      exit 1
    fi
    CURRENT="$(${jq} -r .version "$TARGET" 2>/dev/null || echo none)"
    if [ "$CURRENT" = "$VERSION" ]; then
      echo "Motrix already pinned at $VERSION."
      exit 0
    fi
    URL="https://github.com/$REPO/releases/download/v$VERSION/Motrix-$VERSION-x86_64.AppImage"
    HASH="$(nix store prefetch-file --json "$URL" | ${jq} -r .hash)"
    if ! [[ "$HASH" =~ ^sha256-[A-Za-z0-9+/]{43}=$ ]]; then
      echo "update_motrix: unexpected hash '$HASH' for $URL" >&2
      exit 1
    fi
    TMP="$(mktemp)"
    trap 'rm -f "$TMP"' EXIT
    ${jq} -n --arg version "$VERSION" --arg hash "$HASH" \
      '{version: $version, hash: $hash}' > "$TMP"
    install -m 644 "$TMP" "$TARGET"
    echo "Motrix pin: $CURRENT -> $VERSION"
  '';

  # Pins overlays/amp-desktop to the newest amd64 .deb in Amp's apt
  # repository. The repository's Packages index carries each .deb's sha256,
  # so the pin is a plain file and needs no prefetch.
  update_amp_desktop = pkgs.writeShellScriptBin "update_amp_desktop" ''
    set -euo pipefail
    FLAKE_DIR="''${FLAKE_DIR:-''${HOME}/.nixfiles}"
    REPO="https://static.ampcode.com/linux"
    TARGET="$FLAKE_DIR/overlays/amp-desktop/pin.json"
    read -r VERSION FILENAME SHA256 < <(
      ${pkgs.curl}/bin/curl -fsSL "$REPO/dists/stable/main/binary-amd64/Packages" \
        | ${lib.getExe pkgs.gawk} -v RS= '/(^|\n)Package: amp-desktop\n/ {
            v = f = s = ""
            n = split($0, lines, "\n")
            for (i = 1; i <= n; i++) {
              if (lines[i] ~ /^Version: /) v = substr(lines[i], 10)
              if (lines[i] ~ /^Filename: /) f = substr(lines[i], 11)
              if (lines[i] ~ /^SHA256: /) s = substr(lines[i], 9)
            }
            print v, f, s
          }' \
        | sort -V | tail -n 1
    )
    if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] \
      || [ "$FILENAME" != "$VERSION/amp-desktop-$VERSION-amd64.deb" ] \
      || ! [[ "$SHA256" =~ ^[0-9a-f]{64}$ ]]; then
      echo "update_amp_desktop: unexpected index entry '$VERSION $FILENAME $SHA256'" >&2
      exit 1
    fi
    CURRENT="$(${jq} -r .version "$TARGET" 2>/dev/null || echo none)"
    if [ "$CURRENT" = "$VERSION" ]; then
      echo "Amp desktop already pinned at $VERSION."
      exit 0
    fi
    HASH="$(nix hash convert --hash-algo sha256 --to sri "$SHA256")"
    TMP="$(mktemp)"
    trap 'rm -f "$TMP"' EXIT
    ${jq} -n --arg version "$VERSION" --arg hash "$HASH" \
      '{version: $version, hash: $hash}' > "$TMP"
    install -m 644 "$TMP" "$TARGET"
    echo "Amp desktop pin: $CURRENT -> $VERSION"
  '';

  # Pins overlays/open-pencil to the version of Homebrew's openpencil cask (or
  # the one given as $1, e.g. 0.19.0). The Macs install that cask and share
  # the MCP server locked here, which has to match the app; the cask follows
  # upstream's stable releases within hours. The .deb is prefetched into the
  # store, so the next rebuild reuses it.
  #
  # The ACP adapters release on their own schedule, so agents/ is locked again
  # on every run, starting from the current lock. Nothing is written until
  # everything has resolved.
  update_open_pencil = pkgs.writeShellScriptBin "update_open_pencil" ''
    set -euo pipefail
    FLAKE_DIR="''${FLAKE_DIR:-''${HOME}/.nixfiles}"
    OVERLAY="$FLAKE_DIR/overlays/open-pencil"
    VERSION="''${1:-$(${pkgs.curl}/bin/curl -fsSL "https://formulae.brew.sh/api/cask/openpencil.json" \
      | ${jq} -r '.version // empty')}"
    if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "update_open_pencil: unexpected version '$VERSION'" >&2
      exit 1
    fi
    CURRENT="$(${jq} -r .version "$OVERLAY/pin.json" 2>/dev/null || echo none)"
    TMP="$(mktemp -d)"
    trap 'rm -r "$TMP"' EXIT
    cp "$OVERLAY/pin.json" "$OVERLAY/agents/package.json" "$OVERLAY/agents/package-lock.json" "$TMP"
    if [ "$CURRENT" != "$VERSION" ]; then
      URL="https://github.com/open-pencil/open-pencil/releases/download/v$VERSION/OpenPencil_''${VERSION}_amd64.deb"
      HASH="$(nix store prefetch-file --json "$URL" | ${jq} -r .hash)"
      if ! [[ "$HASH" =~ ^sha256-[A-Za-z0-9+/]{43}=$ ]]; then
        echo "update_open_pencil: unexpected hash '$HASH' for $URL" >&2
        exit 1
      fi
      ${jq} -n --arg version "$VERSION" --arg hash "$HASH" \
        '{version: $version, hash: $hash}' > "$TMP/pin.json"
    fi
    ${pkgs.nodejs}/bin/npm install --prefix "$TMP" --package-lock-only --ignore-scripts \
      --save-exact --no-audit --no-fund --registry=https://registry.npmjs.org \
      "@open-pencil/mcp@$VERSION" \
      @agentclientprotocol/claude-agent-acp@latest \
      @agentclientprotocol/codex-acp@latest >&2
    install -m 644 "$TMP/package.json" "$TMP/package-lock.json" "$OVERLAY/agents/"
    install -m 644 "$TMP/pin.json" "$OVERLAY/pin.json"
    echo "OpenPencil pinned at $VERSION (was $CURRENT), with $(${jq} -r \
      '.dependencies | to_entries | map("\(.key | sub(".*/"; "")) \(.value)") | join(", ")' "$TMP/package.json")"
  '';

  # Pins overlays/codex to the newest stable `rust-vX.Y.Z` release (or the
  # version given as $1, e.g. 0.167.0). The x86_64 musl package is
  # prefetched into the store, so the next rebuild reuses it.
  update_codex = pkgs.writeShellScriptBin "update_codex" ''
    set -euo pipefail
    FLAKE_DIR="''${FLAKE_DIR:-''${HOME}/.nixfiles}"
    REPO="openai/codex"
    TARGET="$FLAKE_DIR/overlays/codex/pin.json"
    VERSION="''${1:-$(${pkgs.curl}/bin/curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" \
      | ${jq} -r '.tag_name // empty | ltrimstr("rust-v")')}"
    if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "update_codex: unexpected version '$VERSION'" >&2
      exit 1
    fi
    CURRENT="$(${jq} -r .version "$TARGET" 2>/dev/null || echo none)"
    if [ "$CURRENT" = "$VERSION" ]; then
      echo "Codex already pinned at $VERSION."
      exit 0
    fi
    URL="https://github.com/$REPO/releases/download/rust-v$VERSION/codex-package-x86_64-unknown-linux-musl.tar.zst"
    HASH="$(nix store prefetch-file --json "$URL" | ${jq} -r .hash)"
    if ! [[ "$HASH" =~ ^sha256-[A-Za-z0-9+/]{43}=$ ]]; then
      echo "update_codex: unexpected hash '$HASH' for $URL" >&2
      exit 1
    fi
    TMP="$(mktemp)"
    trap 'rm -f "$TMP"' EXIT
    ${jq} -n --arg version "$VERSION" --arg hash "$HASH" \
      '{version: $version, hash: $hash}' > "$TMP"
    install -m 644 "$TMP" "$TARGET"
    echo "Codex pin: $CURRENT -> $VERSION"
  '';

  # Pins overlays/muse-code to the release on Meta's `muse-stable` channel (or
  # the full version given as $1, e.g. 1.5.5-R11585.1). The release manifest
  # carries the binary's sha256, so the pin needs no prefetch.
  update_muse_code = pkgs.writeShellScriptBin "update_muse_code" ''
    set -euo pipefail
    FLAKE_DIR="''${FLAKE_DIR:-''${HOME}/.nixfiles}"
    TARGET="$FLAKE_DIR/overlays/muse-code/pin.json"
    RELEASE="''${1:-$(${pkgs.curl}/bin/curl -fsSL "https://api.meta.ai/muse-code/channels/muse-stable" \
      | ${jq} -r '.version // empty')}"
    if ! [[ "$RELEASE" =~ ^([0-9]+\.[0-9]+\.[0-9]+)-(R[0-9.]+)$ ]]; then
      echo "update_muse_code: unexpected version '$RELEASE'" >&2
      exit 1
    fi
    VERSION="''${BASH_REMATCH[1]}"
    BUILD="''${BASH_REMATCH[2]}"
    CURRENT="$(${jq} -r '"\(.version)-\(.build)"' "$TARGET" 2>/dev/null || echo none)"
    if [ "$CURRENT" = "$RELEASE" ]; then
      echo "Muse Code already pinned at $RELEASE."
      exit 0
    fi
    CHECKSUM="$(${pkgs.curl}/bin/curl -fsSL \
      "https://lookaside.facebook.com/lookaside/muse/download/?channel=muse&version=$RELEASE&file=manifest.json" \
      | ${jq} -r '.artifacts.x86_linux.checksum // empty')"
    if ! [[ "$CHECKSUM" =~ ^[0-9a-f]{64}$ ]]; then
      echo "update_muse_code: manifest for $RELEASE is malformed" >&2
      exit 1
    fi
    HASH="$(nix hash convert --hash-algo sha256 --to sri "$CHECKSUM")"
    TMP="$(mktemp)"
    trap 'rm -f "$TMP"' EXIT
    ${jq} -n --arg version "$VERSION" --arg build "$BUILD" --arg hash "$HASH" \
      '{version: $version, build: $build, hash: $hash}' > "$TMP"
    install -m 644 "$TMP" "$TARGET"
    echo "Muse Code pin: $CURRENT -> $RELEASE"
  '';

  # Pins overlays/pi-coding-agent to the newest GitHub release (or the version
  # given as $1, e.g. 1.0.4). A release needs three hashes: the source
  # tarball, its npm dependency cache (prefetch-npm-deps over the tagged
  # package-lock.json) and the matching @earendil-works/pi-ai tarball that
  # carries the model catalog. The source and pi-ai tarballs are prefetched
  # into the store, so the next rebuild reuses them.
  update_pi_coding_agent = pkgs.writeShellScriptBin "update_pi_coding_agent" ''
    set -euo pipefail
    FLAKE_DIR="''${FLAKE_DIR:-''${HOME}/.nixfiles}"
    REPO="earendil-works/pi"
    TARGET="$FLAKE_DIR/overlays/pi-coding-agent/pin.json"
    VERSION="''${1:-$(${pkgs.curl}/bin/curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" \
      | ${jq} -r '.tag_name // empty | ltrimstr("v")')}"
    if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "update_pi_coding_agent: unexpected version '$VERSION'" >&2
      exit 1
    fi
    CURRENT="$(${jq} -r .version "$TARGET" 2>/dev/null || echo none)"
    if [ "$CURRENT" = "$VERSION" ]; then
      echo "Pi coding agent already pinned at $VERSION."
      exit 0
    fi
    SRC="$(nix store prefetch-file --json --unpack \
      "https://github.com/$REPO/archive/refs/tags/v$VERSION.tar.gz")"
    HASH="$(${jq} -r .hash <<<"$SRC")"
    SRC_PATH="$(${jq} -r .storePath <<<"$SRC")"
    # prefetch-npm-deps prints nothing while it downloads ~360 tarballs and
    # sets no network timeout, so a stalled download would block forever.
    # Runs take 30 s to several minutes; 15 min matches its own retry window.
    echo "Prefetching pi $VERSION npm dependencies (30 s to a few minutes, no progress output)..." >&2
    if ! NPM_DEPS_HASH="$(${pkgs.coreutils}/bin/timeout 900 \
      ${pkgs.prefetch-npm-deps}/bin/prefetch-npm-deps \
      "$SRC_PATH/package-lock.json" | tail -n1)"; then
      echo "update_pi_coding_agent: npm dependency prefetch failed or stalled (15 min limit); rerun to retry" >&2
      exit 1
    fi
    MODEL_DATA_HASH="$(nix store prefetch-file --json \
      "https://registry.npmjs.org/@earendil-works/pi-ai/-/pi-ai-$VERSION.tgz" \
      | ${jq} -r .hash)"
    for h in "$HASH" "$NPM_DEPS_HASH" "$MODEL_DATA_HASH"; do
      if ! [[ "$h" =~ ^sha256-[A-Za-z0-9+/]{43}=$ ]]; then
        echo "update_pi_coding_agent: unexpected hash '$h' for $VERSION" >&2
        exit 1
      fi
    done
    TMP="$(mktemp)"
    trap 'rm -f "$TMP"' EXIT
    ${jq} -n --arg version "$VERSION" --arg hash "$HASH" \
      --arg npmDepsHash "$NPM_DEPS_HASH" --arg modelDataHash "$MODEL_DATA_HASH" \
      '{version: $version, hash: $hash, npmDepsHash: $npmDepsHash, modelDataHash: $modelDataHash}' \
      > "$TMP"
    install -m 644 "$TMP" "$TARGET"
    echo "Pi coding agent pin: $CURRENT -> $VERSION"
  '';

  # The Macs' bleeding-edge layer: Homebrew (the agent CLIs and every cask)
  # and mise's runtimes. `fleet update` runs it after switching a Mac.
  #
  # Casks that ship a .pkg or a privileged helper make brew call sudo part-way
  # through. sudo -v asks once, or reuses the ticket of the switch that ran
  # just before it in the same session, and the loop keeps that ticket fresh
  # until the script exits.
  #
  # Without a tty (fleet runs several hosts with ssh -T), sudo keys the ticket to
  # the parent process, so the loop's `sudo -n` fails and set -e ends the
  # loop at once. The trap's kill then finds nothing, and `|| true` stops
  # that failure from becoming the script's exit status.
  update_bleeding_edge = pkgs.writeShellScriptBin "update_bleeding_edge" ''
    set -euo pipefail
    sudo -v
    while true; do sudo -n true; sleep 50; done 2>/dev/null &
    # shellcheck disable=SC2064 # the loop's pid, expanded now
    trap "kill $! 2>/dev/null || true" EXIT
    /opt/homebrew/bin/brew update
    # Homebrew 7 asks before upgrading; this runs unattended. It also skips
    # casks that update themselves, which OpenPencil may not (./openpencil.nix).
    HOMEBREW_UPGRADE_GREEDY_CASKS=openpencil /opt/homebrew/bin/brew upgrade --yes
    ${lib.getExe config.programs.mise.package} upgrade
  '';

  # The hosts fleet (packages/fleet) works on, each reached as
  # <user>@<lower-cased name> through the ssh config (./ssh.nix).
  # - roaming: may be asleep or away, so `all` skips it when it doesn't answer.
  #   Every workstation and the HTPC; only BigTasty, BigKing and PiHome are
  #   always on, so silence from one of those is a failure.
  # - last: switched alone, after the others. The rest of the fleet resolves
  #   names through PiHome, and a switch that restarts AdGuard or Unbound
  #   would break their downloads mid-build.
  # - buildsItself: the builder (Whopper) builds every other NixOS host, so a
  #   derivation several hosts share (Concierge's crates, kernel modules,
  #   Plasma bits) compiles once, on the fastest machine. PiHome is aarch64.
  # - sleep: fleet may suspend it. wakeMac: its Wake-on-LAN address
  #   (ShackStack's from hosts/shackstack/INSTALL.md, Whopper's enp10s0).
  fleetHosts = [
    {
      name = "Whopper";
      kind = "nixos";
      roaming = true;
      sleep = true;
      wakeMac = "98:b7:85:1f:2c:9a";
    }
    {
      name = "BigTasty";
      kind = "nixos";
    }
    {
      name = "BigKing";
      kind = "nixos";
    }
    {
      name = "ShackStack";
      kind = "nixos";
      roaming = true;
      sleep = true;
      wakeMac = "cc:28:aa:86:dd:6a";
    }
    {
      name = "BigMac";
      kind = "darwin";
      roaming = true;
      sleep = true;
    }
    {
      name = "MacFlurry";
      kind = "darwin";
      roaming = true;
      sleep = true;
    }
    {
      name = "PiHome";
      kind = "nixos";
      last = true;
      buildsItself = true;
    }
  ];

  # Agents learn the hosts from this rule's table, so every fleet host needs a row.
  missingFromFleetRule = let
    rule = builtins.readFile ../programs/claude-code/rules/common/fleet.md;
  in
    map (h: h.name) (builtins.filter (h: !lib.hasInfix "| ${h.name} |" rule) fleetHosts);

  # Rebuilds, updates and cleans the hosts, reboots, suspends and wakes them,
  # and keeps a report of every run that `fleet fix` hands to an agent.
  fleet = pkgs.callPackage ../../../packages/fleet {
    config = {
      localHost = osConfig.networking.hostName;
      sshUser = config.home.username;
      builder = "Whopper";
      hosts =
        lib.throwIfNot (missingFromFleetRule == [])
        "Add ${lib.concatStringsSep ", " missingFromFleetRule} to the table in modules/home/programs/claude-code/rules/common/fleet.md"
        fleetHosts;
      # `fleet update` runs these, in this order, after `nix flake update`.
      pins = map lib.getExe [
        update_claude_code
        update_duckstation
        update_motrix
        update_amp_desktop
        update_open_pencil
        update_codex
        update_muse_code
        update_pi_coding_agent
      ];
      bleedingEdge =
        if isDarwin
        then lib.getExe update_bleeding_edge
        else null;
      remoteBleedingEdge = "/etc/profiles/per-user/${config.home.username}/bin/update_bleeding_edge";
      gum = lib.getExe pkgs.gum;
      # The subnet broadcast rather than 255.255.255.255, so the packet leaves
      # on the LAN interface even when another one holds the default route.
      wolBroadcast = "10.24.24.255";
    };
  };

  # The old script names, for muscle memory, the docs and the agents that
  # call them. With no host they act on this machine, as they always did.
  fleetAlias = name: action:
    pkgs.writeShellScriptBin name ''
      if [ "$#" -eq 0 ]; then set -- ${lib.escapeShellArg osConfig.networking.hostName}; fi
      exec ${lib.getExe fleet} ${action} "$@"
    '';

  scripts =
    {
      inherit
        update_claude_code
        update_duckstation
        update_motrix
        update_amp_desktop
        update_open_pencil
        update_codex
        update_muse_code
        update_pi_coding_agent
        fleet
        ;

      rebuild_system = fleetAlias "rebuild_system" "rebuild";
      update_system = fleetAlias "update_system" "update";
      clean_system = fleetAlias "clean_system" "clean";

      # shackstack-tv-sleep puts the TV in standby on the way down.
      shackstack-sleep = pkgs.writeShellScriptBin "shackstack-sleep" ''
        exec ${lib.getExe fleet} sleep ShackStack
      '';
      shackstack-wake = pkgs.writeShellScriptBin "shackstack-wake" ''
        exec ${lib.getExe fleet} wake ShackStack
      '';

      shadd = pkgs.writeShellScriptBin "shadd" ''
        ${pkgs.bun}/bin/bunx shadcn@latest add $1
      '';

      # VS Code is a cask on macOS, which puts `code` on PATH.
      sops-code = pkgs.writeShellScriptBin "sops-code" ''
        EDITOR="${
          if isDarwin
          then "code"
          else "${pkgs.vscode}/bin/code"
        } --wait" ${pkgs.sops}/bin/sops $1
      '';

      # Hardware H.264: VA-API on Whopper's Radeon, VideoToolbox on macOS.
      convert_all_to_mkv = pkgs.writeShellScriptBin "convert_all_to_mkv" ''
        DIRECTORY=$(pwd)

        for file in "$DIRECTORY"/*.mp4; do
          filename=$(basename -- "$file" .mp4)
          ${
          if isDarwin
          then ''ffmpeg -i "$file" -c:v h264_videotoolbox -q:v 65 -c:a copy "$DIRECTORY/$filename.mkv"''
          else ''ffmpeg -vaapi_device /dev/dri/renderD128 -i "$file" -vf 'format=nv12,hwupload' -c:v h264_vaapi -qp 18 -c:a copy "$DIRECTORY/$filename.mkv"''
        }
          if [ $? -eq 0 ]; then
            echo "Converted $file to $DIRECTORY/$filename.mkv successfully."
            rm "$file"
          else
            echo "Failed to convert $file. Skipping deletion."
          fi
        done
      '';

      make_timed_commit = pkgs.writeShellScriptBin "make_timed_commit" ''
        git add .
        git commit -am "commit $(date '+%d/%m/%Y %H:%M:%S')"
      '';

      convert_all_to_webp = pkgs.writeShellScriptBin "convert_all_to_webp" ''
        status=0
        set -C # the only redirect below is the claim on the output file
        for img in *.{jpg,jpeg,png,gif}; do
            [ -e "$img" ] || continue
            dest="''${img%.*}.webp"
            # Never overwrite: photo.jpg and photo.png share photo.webp, and a
            # symlink (even dangling) would redirect the write elsewhere.
            if [ -e "$dest" ] || [ -L "$dest" ]; then
                echo "Refusing $img: $dest already exists. Keeping $img." >&2
                status=1
                continue
            fi
            # The check above is only for a friendly message. This open is the
            # claim: noclobber makes it O_EXCL (no reuse, no symlink follow), so
            # a concurrent run or a file planted since loses. Nothing is deleted
            # unless it succeeds, so a foreign $dest is never touched.
            if ! { exec 3> "$dest"; } 2>/dev/null; then
                echo "Refusing $img: could not create $dest. Keeping $img." >&2
                status=1
                continue
            fi
            # magick writes to stdout (the fd we own), so it never reads the
            # output name: %d, %o or a "format:" prefix in it mean nothing.
            if ${pkgs.imagemagick}/bin/magick "./$img" webp:- >&3 3>&-; then
                exec 3>&-
                rm -- "$img" || status=1
            else
                exec 3>&-
                echo "Failed to convert $img. Keeping it." >&2
                rm -f -- "$dest"
                status=1
            fi
        done
        exit $status
      '';

      convert_all_to_woff2 = pkgs.writeShellScriptBin "convert_all_to_woff2" ''
        for font in *.{otf,ttf,woff,eot}; do
            if [ -e "$font" ]; then
                ${pkgs.woff2}/bin/woff2_compress "$font" && rm "$font"
            fi
        done
      '';
    }
    // lib.optionalAttrs isDarwin {
      inherit update_bleeding_edge;
    };
in {
  home.packages = builtins.attrValues scripts;
}
