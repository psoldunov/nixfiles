{
  description = "Whopper Configuration ST";

  inputs = {
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-25.05";

    catppuccin-vsc.url = "https://flakehub.com/f/catppuccin/vscode/*.tar.gz";

    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    catppuccin = {
      url = "github:catppuccin/nix";
    };

    vscode-server = {
      url = "github:nix-community/nixos-vscode-server";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative partitioning: BigKing's NVMe mirror (hosts/bigking/disko.nix)
    # and ShackStack's single NVMe (hosts/shackstack/disko.nix). nixos-anywhere
    # creates the layout when installing each host.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # BigKing's ASUSTOR hardware (hosts/bigking/modules/asustor): kernel
    # drivers for the fan, LEDs and buttons, and the LCD daemon's source.
    asustor-platform-driver = {
      url = "github:mafredri/asustor-platform-driver";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lcm = {
      url = "github:mafredri/lcm";
      flake = false;
    };

    nix-gaming.url = "github:fufexan/nix-gaming";

    # SteamOS session for ShackStack (hosts/shackstack/modules/game-mode.nix):
    # Valve's gamescope session, steamos-session-select, steamos-manager and
    # Decky Loader. Bump deliberately with `nix flake update jovian` and test
    # Switch to Desktop / Return to Gaming Mode after each bump.
    jovian = {
      url = "github:Jovian-Experiments/Jovian-NixOS/development";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Steam's shortcuts.vdf from Nix for ShackStack's non-Steam apps
    # (hosts/shackstack/modules/game-mode.nix). Its patcher writes only while
    # Steam is closed.
    steam-config-nix = {
      url = "github:different-name/steam-config-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    apple-fonts = {
      url = "github:Lyndeno/apple-fonts.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Apple Mail MCP for the Macs.
    mail-app-mcp = {
      url = "github:psoldunov/mail-app-mcp/main";
      # Its MCP SDK 1.x needs upstream's nixpkgs pin; unstable ships 2.x.
      inputs.home-manager.follows = "home-manager";
    };

    # macOS system layer for the Macs (darwinConfigurations.{BigMac,MacFlurry}).
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    steam-presence = {
      url = "github:JustTemmie/steam-presence";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    context-mode = {
      url = "github:mksglu/context-mode";
      flake = false;
    };

    # Cursor's plugin monorepo; pstack's generated Claude Code port lives in
    # harness/pstack/claude-code.
    cursor-plugins = {
      url = "github:cursor/plugins";
      flake = false;
    };

    impeccable = {
      url = "github:pbakaus/impeccable";
      flake = false;
    };

    taste-skill = {
      url = "github:leonxlnx/taste-skill";
      flake = false;
    };

    security-audit-skill = {
      url = "github:cloudflare/security-audit-skill";
      flake = false;
    };

    brag = {
      url = "github:latent-spaces/brag";
      flake = false;
    };

    ex-ussr-kinship-research = {
      url = "github:DenisSergeevitch/ex-ussr-kinship-research";
      flake = false;
    };

    gpui-kit = {
      url = "github:longbridge/gpui-kit";
      flake = false;
    };

    modern-web-guidance = {
      url = "github:GoogleChrome/modern-web-guidance";
      flake = false;
    };

    awwwards = {
      url = "github:juliobsz/skills";
      flake = false;
    };

    hallmark = {
      url = "github:Nutlope/hallmark";
      flake = false;
    };

    unslop = {
      url = "github:heydamir/unslop";
      flake = false;
    };

    motion-ai-kit = {
      url = "github:motiondivision/ai-kit";
      flake = false;
    };

    i-have-adhd = {
      url = "github:ayghri/i-have-adhd";
      flake = false;
    };

    ponytail = {
      url = "github:DietrichGebert/ponytail";
      flake = false;
    };

    sanity-factory = {
      url = "github:psoldunov/sanity-factory/master";
      flake = false;
    };

    ensemblr-factory = {
      url = "gitlab:psoldunov/ensemblr-factory/master";
      flake = false;
    };

    playwright-cli = {
      url = "github:microsoft/playwright-cli";
      flake = false;
    };

    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };

    humanizer = {
      url = "github:blader/humanizer";
      flake = false;
    };

    # Firecrawl CLI and Alexandria skills. Bump the tag, then run
    # `nix flake update firecrawl-cli` to update both together.
    firecrawl-cli = {
      url = "github:firecrawl/cli/v1.26.24";
      flake = false;
    };

    # REA's reverse-engineer-anything skill, pinned to a release tag. The rea
    # MCP server in modules/home/programs/claude-code/mcp.nix runs the npm
    # release named by this checkout's package.json, so both move together.
    # Bump: edit the tag, then `nix flake update rea`.
    rea = {
      url = "github:morluto/rea/rea-agents-6.4.0";
      flake = false;
    };

    skrepka = {
      url = "github:psoldunov/skrepka/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    token-station = {
      url = "github:psoldunov/token-station/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # home-manager is only used by wye's own module-evaluation check.
    wye = {
      url = "github:psoldunov/wye/master";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # Source for overlays/solaar.nix. Bump with `nix flake update solaar`.
    solaar = {
      url = "github:psoldunov/Solaar/master";
      flake = false;
    };

    # Figma desktop client. Used by hosts/whopper/home/programs/figma.nix.
    # Bump with `nix flake update figma`. The repo is private: fetching it
    # needs the GitHub token wired in hosts/whopper/modules/nix.nix.
    figma = {
      url = "github:psoldunov/figma/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Linear desktop client. Used by hosts/whopper/home/programs/linear.nix.
    # Bump with `nix flake update linear`. The repo is private: fetching it
    # needs the GitHub token wired in hosts/whopper/modules/nix.nix.
    linear = {
      url = "github:psoldunov/linear/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Notion desktop client. Used by hosts/whopper/home/programs/notion.nix.
    # Bump with `nix flake update notion`. The repo is private: fetching it
    # needs the GitHub token wired in hosts/whopper/modules/nix.nix.
    notion = {
      url = "github:psoldunov/notion/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Notion Calendar desktop client. Used by
    # hosts/whopper/home/programs/notion-calendar.nix. Bump with
    # `nix flake update notion-calendar`. The repo is private: fetching it
    # needs the GitHub token wired in hosts/whopper/modules/nix.nix.
    notion-calendar = {
      url = "github:psoldunov/notion-calendar/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Ensemblr (ensemblr-hq/ensemblr), which also ships Concierge. Used by
    # hosts/whopper/home/programs/concierge.nix (app + daemon),
    # hosts/whopper/home/programs/ensemblr.nix (Ensemblr's Rust build),
    # hosts/bigtasty/home/ensemblr.nix (headless Ensemblr), both hosts'
    # modules/networking.nix (Ensemblr's Fleet port and Workspace port range) and
    # hosts/bigtasty/modules/services/concierge-server.nix (Sync server). Bump with
    # `nix flake update ensemblr`. The repo is public, so Nix fetches it
    # without the GitHub token.
    ensemblr = {
      url = "github:ensemblr-hq/ensemblr/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Numero, the Numi-style text calculator. Used by
    # hosts/whopper/home/programs/numero.nix. Bump with
    # `nix flake update numero`. Its flake packages Linux only.
    numero = {
      url = "github:psoldunov/numero/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Clokkr, the tray time tracker. Used by
    # hosts/whopper/home/programs/clokkr.nix. Bump with
    # `nix flake update clokkr`. The repo is private: fetching it needs the
    # GitHub token wired in hosts/whopper/modules/nix.nix.
    clokkr = {
      url = "github:psoldunov/clokkr/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Deckmaster, the Stream Deck daemon, from the fork that carries the
    # Whopper patches and the macOS port. Used by
    # modules/home/programs/deckmaster. Bump with `nix flake update deckmaster`.
    deckmaster = {
      url = "github:psoldunov/deckmaster/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    vscode-server,
    nixpkgs-stable,
    catppuccin,
    nix-gaming,
    sops-nix,
    disko,
    home-manager,
    nix-darwin,
    apple-fonts,
    plasma-manager,
    ...
  } @ inputs: let
    inherit (self) outputs;

    system = "x86_64-linux";
    darwinSystem = "aarch64-darwin";

    mkPkgsStable = system:
      import nixpkgs-stable {
        inherit system;
        config = {
          allowUnfree = true;
        };
      };

    pkgs-stable = mkPkgsStable system;

    appleFonts = apple-fonts.packages.${system};

    mkHost = import ./lib/mkHost.nix {inherit nixpkgs;};
    mkDarwinHost = import ./lib/mkDarwinHost.nix {inherit nix-darwin;};

    # Every Mac is wired the same way; only its hosts/<dir> differs.
    mkMac = dir: let
      hostConfig = import ./hosts/${dir}/hostConfig.nix;
      pkgs-stable = mkPkgsStable darwinSystem;
    in
      mkDarwinHost {
        specialArgs = {
          inherit
            inputs
            outputs
            hostConfig
            pkgs-stable
            ;
        };
        modules = [
          ./hosts/${dir}/default.nix
          sops-nix.darwinModules.sops
          home-manager.darwinModules.home-manager
          {
            home-manager = {
              extraSpecialArgs = {
                inherit
                  inputs
                  outputs
                  hostConfig
                  pkgs-stable
                  ;
              };
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "hm-backup";
              # Same reason as on Whopper: apps rewrite some HM-owned files.
              overwriteBackup = true;
              users = {
                psoldunov = import ./hosts/${dir}/home;
              };
              sharedModules = [
                sops-nix.homeManagerModules.sops
              ];
            };
          }
        ];
      };
  in {
    formatter = nixpkgs.lib.genAttrs [system darwinSystem] (
      s: nixpkgs.legacyPackages.${s}.alejandra
    );

    nixosConfigurations.Whopper = mkHost {
      inherit system;
      specialArgs = {
        inherit
          inputs
          outputs
          appleFonts
          pkgs-stable
          ;
        hostConfig = import ./hosts/whopper/hostConfig.nix;
      };
      modules = [
        ./hosts/whopper/default.nix
        nix-gaming.nixosModules.pipewireLowLatency
        nix-gaming.nixosModules.platformOptimizations
        sops-nix.nixosModules.sops
        home-manager.nixosModules.home-manager
        vscode-server.nixosModules.default
        catppuccin.nixosModules.catppuccin
        {
          home-manager = {
            extraSpecialArgs = {
              inherit
                inputs
                outputs
                pkgs-stable
                ;
              hostConfig = import ./hosts/whopper/hostConfig.nix;
            };
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "hm-backup";
            # Desktop apps rewrite some home-manager-owned files at runtime
            # (~/.config/mimeapps.list, ~/.gtkrc-2.0). Activation then wants to
            # back the file up, finds a stale <file>.hm-backup from the previous
            # rebuild, and aborts with "would be clobbered". Overwrite the stale
            # backup instead of failing — the authoritative copy is in the store.
            overwriteBackup = true;
            users = {
              psoldunov =
                import ./hosts/whopper/home;
            };
            sharedModules = [
              sops-nix.homeManagerModules.sops
              catppuccin.homeModules.catppuccin
              plasma-manager.homeModules.plasma-manager
              ./modules/home/programs/zen.nix
            ];
          };
        }
      ];
    };

    nixosConfigurations.BigTasty = mkHost {
      inherit system;
      specialArgs = {
        inherit
          inputs
          outputs
          pkgs-stable
          ;
        hostConfig = import ./hosts/bigtasty/hostConfig.nix;
      };
      modules = [
        ./hosts/bigtasty/default.nix
        sops-nix.nixosModules.sops
        home-manager.nixosModules.home-manager
        vscode-server.nixosModules.default
        ({...}: {
          services.vscode-server.enable = true;
        })
        {
          home-manager = {
            extraSpecialArgs = {
              inherit
                inputs
                outputs
                pkgs-stable
                ;
              hostConfig = import ./hosts/bigtasty/hostConfig.nix;
            };
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "hm-backup";
            # Desktop apps rewrite some home-manager-owned files at runtime
            # (~/.config/mimeapps.list, ~/.gtkrc-2.0). Activation then wants to
            # back the file up, finds a stale <file>.hm-backup from the previous
            # rebuild, and aborts with "would be clobbered". Overwrite the stale
            # backup instead of failing — the authoritative copy is in the store.
            overwriteBackup = true;
            users = {
              psoldunov = import ./hosts/bigtasty/home/home.nix;
            };
            sharedModules = [
              sops-nix.homeManagerModules.sops
            ];
          };
        }
      ];
    };

    # The NAS (ASUSTOR AS6604T). First installed over ADM with nixos-anywhere,
    # see hosts/bigking/INSTALL.md.
    nixosConfigurations.BigKing = mkHost {
      inherit system;
      specialArgs = {
        inherit
          inputs
          outputs
          pkgs-stable
          ;
        hostConfig = import ./hosts/bigking/hostConfig.nix;
      };
      modules = [
        ./hosts/bigking/default.nix
        disko.nixosModules.disko
        sops-nix.nixosModules.sops
        home-manager.nixosModules.home-manager
        {
          home-manager = {
            extraSpecialArgs = {
              inherit
                inputs
                outputs
                pkgs-stable
                ;
              hostConfig = import ./hosts/bigking/hostConfig.nix;
            };
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "hm-backup";
            # Same reason as on Whopper: apps rewrite some HM-owned files.
            overwriteBackup = true;
            users = {
              psoldunov = import ./hosts/bigking/home/home.nix;
            };
            sharedModules = [
              sops-nix.homeManagerModules.sops
            ];
          };
        }
      ];
    };

    # The living-room HTPC: Steam's Gaming Mode from Jovian-NixOS, Plasma as
    # Desktop Mode. First installed with nixos-anywhere, see
    # hosts/shackstack/INSTALL.md.
    nixosConfigurations.ShackStack = mkHost {
      inherit system;
      specialArgs = {
        inherit
          inputs
          outputs
          pkgs-stable
          ;
        hostConfig = import ./hosts/shackstack/hostConfig.nix;
      };
      modules = [
        ./hosts/shackstack/default.nix
        disko.nixosModules.disko
        inputs.jovian.nixosModules.default
        inputs.steam-config-nix.nixosModules.default
        sops-nix.nixosModules.sops
        home-manager.nixosModules.home-manager
        {
          home-manager = {
            extraSpecialArgs = {
              inherit
                inputs
                outputs
                pkgs-stable
                ;
              hostConfig = import ./hosts/shackstack/hostConfig.nix;
            };
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "hm-backup";
            # Same reason as on Whopper: apps rewrite some HM-owned files.
            overwriteBackup = true;
            users = {
              psoldunov = import ./hosts/shackstack/home;
            };
            sharedModules = [
              plasma-manager.homeModules.plasma-manager
              ./modules/home/programs/zen.nix
            ];
          };
        }
      ];
    };

    # The household DNS appliance: AdGuard and Unbound only. No server
    # baseline, Home Manager or sops (hosts/pihome/default.nix says why).
    # Build its SD image on aarch64-linux.
    nixosConfigurations.PiHome = mkHost {
      system = "aarch64-linux";
      modules = [./hosts/pihome];
    };

    # Every suite runs against the sources in the store, with fakes standing in
    # for the network, hosts and secrets. Suites that read an evaluated host
    # (monitoring, backup jobs, the webp script) get that data from a fixture
    # evaluated here, outside the sandbox, so no check needs a nested Nix.
    # Not wired: the claude-code/testing suites (`policy.test.ts`,
    # `register.test.ts` under mods/*/tests) need the Claude Code engine; run
    # them with `claude plugin test modules/home/programs/claude-code/mods/<name>`.
    checks.${system} = let
      pkgs = nixpkgs.legacyPackages.${system};
      node = pkgs.nodejs_24;
      # An evaluated fixture as a JSON file. The string context is dropped so a
      # check does not depend on (build) the host closures the values came from.
      evaluated = name: value:
        pkgs.writeText name (builtins.unsafeDiscardStringContext (builtins.toJSON value));
      monitoring = import ./modules/nixos/server-monitoring/fixtures/composed-config.nix {flake = self;};
      backupJobs = import ./hosts/bigtasty/tests/backup-jobs.nix {flake = self;};
      # A skipped test is a test that did not run, so any skip fails the check.
      unittestCheck = {
        name,
        dir,
        python ? pkgs.python3,
        inputs ? [],
        env ? {},
        pattern ? "test_*.py",
      }:
        pkgs.runCommand "${name}-tests" ({nativeBuildInputs = [python] ++ inputs;} // env) ''
          set -o pipefail
          export PYTHONDONTWRITEBYTECODE=1 HOME="$TMPDIR"
          python3 -m unittest discover -s ${dir} -p '${pattern}' -v 2>&1 | tee "$TMPDIR/log"
          if grep -Eq '^OK \(.*skipped=' "$TMPDIR/log"; then echo "skipped tests: fix the environment" >&2; exit 1; fi
          touch "$out"
        '';
      nodeCheck = {
        name,
        dir,
        files,
      }:
        pkgs.runCommand "${name}-tests" {nativeBuildInputs = [node pkgs.git];} ''
          export HOME="$TMPDIR"
          cd ${dir}
          node --test ${files}
          touch "$out"
        '';
    in {
      adguard-cli =
        pkgs.runCommand "adguard-cli-tests" {
          nativeBuildInputs = [pkgs.python3 pkgs.adguardhome pkgs.unbound];
        } ''
          export PYTHONDONTWRITEBYTECODE=1
          export ADGUARDHOME_BIN=${pkgs.adguardhome}
          export UNBOUND_BIN=${pkgs.unbound}
          export AGH_BASE_CONFIG=${pkgs.writeText "pihome-adguard-settings.json" (builtins.toJSON self.nixosConfigurations.PiHome.config.services.adguardhome.settings)}
          python3 -m unittest discover -s ${./packages/adguard-cli} -v
          touch "$out"
        '';

      # The flow tests drive a scratch git repository, so git is in the sandbox.
      fleet =
        pkgs.runCommand "fleet-tests" {
          nativeBuildInputs = [pkgs.python3 pkgs.git];
        } ''
          export PYTHONDONTWRITEBYTECODE=1 HOME="$TMPDIR"
          python3 -m unittest discover -s ${./packages/fleet}/tests -v
          touch "$out"
        '';

      # The MCP stdio test needs the SDK and the pinning tests urllib3, so a
      # skipped test fails the check. mcp_1: unifi_readonly.py imports
      # mcp.server.fastmcp, which mcp 2.x (python3Packages.mcp) removed.
      unifi = unittestCheck {
        name = "unifi";
        dir = "${./modules/home/programs/unifi}/tests";
        python = pkgs.python3.withPackages (ps: [ps.mcp_1 ps.urllib3]);
      };

      intel-gpu-sample = unittestCheck {
        name = "intel-gpu-sample";
        dir = "${./modules/nixos/server-monitoring}";
        pattern = "test_intel_gpu_sample.py";
      };

      # The composed BigTasty and BigKing options, not the Nix source.
      server-monitoring = unittestCheck {
        name = "server-monitoring";
        dir = "${./modules/nixos/server-monitoring}";
        pattern = "test_monitoring.py";
        env.MONITORING_TEST_CONFIG = evaluated "server-monitoring.json" monitoring;
      };

      media-audio-fix = unittestCheck {
        name = "media-audio-fix";
        dir = "${./hosts/bigtasty/modules/services/media-audio-fix}";
      };

      # The job scripts run for real, against scratch directories. Their PATH
      # packages are named in the environment so the sandbox has them.
      bigtasty-backup-jobs = unittestCheck {
        name = "bigtasty-backup-jobs";
        dir = "${./hosts/bigtasty/tests}";
        env = {
          BACKUP_JOBS_TEST_CONFIG = evaluated "bigtasty-backup-jobs.json" backupJobs;
          BACKUP_JOBS_PATH = "${backupJobs.jobs.immichSync.path}:${backupJobs.jobs.sharesSync.path}";
        };
      };

      # convert_all_to_webp and keyring-export. The script text comes from the
      # home-manager module, evaluated against a stub pkgs.
      scripts = unittestCheck {
        name = "scripts";
        dir = "${./scripts}/tests";
        env.CONVERT_ALL_TO_WEBP_SCRIPT = pkgs.writeText "convert_all_to_webp.sh" (builtins.unsafeDiscardStringContext (import ./scripts/tests/convert-all-to-webp-script.nix {flake = self;}));
      };

      clokkr-gate = nodeCheck {
        name = "clokkr-gate";
        dir = ./modules/home/programs/clokkr-gate;
        files = "clokkr-gate.test.mjs";
      };

      # pi's claude-bridge, including the Agent tool against stand-in children.
      claude-bridge = nodeCheck {
        name = "claude-bridge";
        dir = ./modules/home/programs/pi/extensions/claude-bridge;
        files = "'tests/*.test.ts'";
      };

      # The humanizer-gate pi extension and the Codex hooks of both mods.
      hook-adapters = nodeCheck {
        name = "hook-adapters";
        dir = ./modules/home/programs/claude-code/mods;
        files = "'humanizer-gate/tests/*.node.ts' 'nix-owned-paths/tests/codex.node.ts'";
      };
    };

    # Apply on a Mac with `sudo darwin-rebuild switch --flake .#<Host>`, or
    # from another host with `rebuild_system <Host>`.
    darwinConfigurations = {
      BigMac = mkMac "bigmac";
      # MacBook Pro on Wi-Fi.
      MacFlurry = mkMac "macflurry";
    };
  };
}
