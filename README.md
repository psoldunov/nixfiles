# nixfiles

Personal NixOS, nix-darwin and home-manager configuration. Multi-host flake, single source of truth.

| Host | Role | Hardware |
|---|---|---|
| **Whopper** | Desktop | AMD Radeon RX 7900 XTX (ROCm, VA-API, gamescope), DP-1 @ 3840x2160@144 HDR, 10 Gbps NIC, KDE Plasma 6 on Wayland |
| **BigTasty** | Home server | Intel iGPU (Quick Sync), mdadm RAID, static IP `10.24.24.2`, NFS + Samba + Netatalk exports, nginx vhosts behind Cloudflare DNS-01 |
| **BigKing** | NAS | ASUSTOR Lockerstor 4 (AS6604T, Celeron J4125), NixOS on an NVMe mirror, ADM's RAID 0 data volume kept as `/volume1`, static IP `10.24.24.3` on an LACP bond, NFS + Samba + Time Machine |
| **ShackStack** | HTPC | ASUS ROG Strix B760-I, i5-12600K, Radeon RX 7800 XT, Sony TV through a DP→HDMI 2.1 adapter (4K@120, VRR, HDR, HDMI-CEC), static IP `10.24.24.7`, boots into Steam's Gaming Mode (Jovian-NixOS) with Plasma 6 as the desktop mode |
| **PiHome** | DNS appliance | Raspberry Pi 4 Model B Rev 1.5, 8 GB; NixOS + AdGuard Home + Unbound |
| **BigMac** | Workstation | Apple silicon Mac on macOS, managed by nix-darwin, GUI apps from Homebrew |
| **MacFlurry** | Laptop | MacBook Pro (M1 Pro) on Wi-Fi, managed by nix-darwin like BigMac, with a smaller app set |

Whopper, BigTasty, BigKing and ShackStack share a NixOS baseline (`modules/nixos/`: boot loader, locale, nix settings, users, login shell, openssh, sops, docker/libvirt). ShackStack turns docker and libvirt off. PiHome takes nothing from it. BigMac and MacFlurry share a nix-darwin baseline (`modules/darwin/`: nix settings, overlays, sops, login shell, sudo, and the Homebrew apps both Macs get). Every host shares a set of home-manager modules (`shell`, `git`, `nix-index`, `sops`, Claude Code and pi config), except PiHome, which has no Home Manager at all, BigKing, which gets only `shell` and fastfetch, and ShackStack, which gets those two and its own Plasma settings. Whopper and the two Macs also share `modules/home/workstation/`, so their shell, SSH, Claude Code and pi setups match: the same SSH keys and hosts, CLI tools, system scripts, Ghostty config, Playwright and Mailspring MCP servers, and pi. BigTasty imports the agent parts: the CLI tools, the headless Playwright server, Codex and pi ([agents.nix](hosts/bigtasty/home/agents.nix)). Everything else is host-scoped.

A checkout lives at `~/.nixfiles` on Whopper and on each Mac, and any of them can rebuild any host (see [Deploy](#deploy)).

## Layout

```
.
├── flake.nix                       # Inputs + nixosConfigurations.{Whopper,BigTasty,BigKing,ShackStack,PiHome} + darwinConfigurations.{BigMac,MacFlurry} + alejandra formatter
├── lib/
│   ├── mkHost.nix                  # Thin nixpkgs.lib.nixosSystem wrapper
│   ├── mkDarwinHost.nix            # Same for nix-darwin's darwinSystem
│   ├── ssh-keys.nix                # Public SSH keys: the shared identities and the authorized list
│   └── syncthing.nix               # Syncthing device IDs and folder members, read by every host that runs Syncthing
├── modules/                        # SHARED ONLY
│   ├── nixos/                      # NixOS baseline imported by Whopper, BigTasty, BigKing and ShackStack — see "Shared NixOS modules"
│   │   ├── game-saves.nix          # Alan Wake saves over Syncthing, imported by Whopper, ShackStack and BigTasty
│   │   └── home-dns/               # AdGuard + Unbound + policy; PiHome imports boot-credentials.nix, BigTasty sops.nix
│   ├── darwin/                     # nix-darwin baseline imported by both Macs, shared Homebrew list included — see "Macs"
│   └── home/
│       ├── default.nix             # Imports all shared HM modules
│       ├── git/git.nix             # git + gh config
│       ├── shell/shell.nix         # fish/bash/starship/atuin/zoxide/yazi (desktop bits gated)
│       ├── shell/zsh.nix           # zsh, the login shell, set up like fish — see "Shell"
│       ├── nix-index.nix           # nix-index + shell integrations
│       ├── sops.nix                # HM sops preamble + SHELL_SECRETS
│       ├── programs/claude-code/   # Declarative Claude Code (agents/hooks/skills/rules/MCP/settings)
│       ├── programs/pi/            # Pi coding agent + claude-bridge extension (Claude rules/skills/agents in pi)
│       ├── workstation/            # Whopper + the Macs: SSH, CLI set, system scripts, Ghostty, Playwright/Mailspring MCP, pi
│       └── darwin/                 # The Macs only: CLI extras, mise, Syncthing, Token Station statusline
├── hosts/
│   ├── whopper/
│   │   ├── default.nix             # Imports ./hardware.nix + ./modules
│   │   ├── hardware.nix
│   │   ├── hostConfig.nix          # role=desktop + server flags=false
│   │   ├── mime-defaults.nix       # Default applications, used by xdg.mime
│   │   ├── modules/                # NixOS modules — see "Whopper modules"
│   │   └── home/                   # Whopper-only HM (desktop, dev, programs, scripts, xdg, ...)
│   ├── bigtasty/
│   │   ├── default.nix
│   │   ├── hardware.nix
│   │   ├── hostConfig.nix          # role=server + server flags=true
│   │   ├── modules/                # NixOS modules — see "BigTasty modules"
│   │   │   └── services/           # Pre-extracted service stacks
│   │   └── home/                   # home.nix (shared HM + minimal server bits) + scripts/
│   ├── bigking/
│   │   ├── default.nix             # Imports ./disko.nix + ./hardware.nix + ./modules
│   │   ├── disko.nix               # NVMe layout nixos-anywhere creates: ESP on each drive, mdadm RAID1 root
│   │   ├── hardware.nix
│   │   ├── hostConfig.nix          # role=server
│   │   ├── INSTALL.md              # One-off install over ADM with nixos-anywhere
│   │   ├── modules/                # NixOS modules — see "BigKing modules"
│   │   └── home/                   # home.nix (shared shell only)
│   ├── shackstack/
│   │   ├── default.nix             # Imports ./disko.nix + ./hardware.nix + ./modules
│   │   ├── disko.nix               # NVMe layout nixos-anywhere creates: ESP + btrfs (@root, @nix, @home)
│   │   ├── hardware.nix
│   │   ├── hostConfig.nix          # role=htpc
│   │   ├── INSTALL.md              # Bazzite to NixOS with nixos-anywhere, TV/CEC setup and tests
│   │   ├── modules/                # Gaming Mode (Jovian), Plasma desktop mode, HDMI-CEC, network, access
│   │   └── home/                   # Shared shell + Plasma settings for the TV
│   ├── pihome/
│   │   ├── default.nix             # PiHome system configuration
│   │   ├── INSTALL.md              # Spare-card migration and rollback steps
│   │   └── hardware.nix            # Raspberry Pi SD-card hardware settings
│   ├── bigmac/
│   │   ├── default.nix             # Imports ./modules (nix-darwin)
│   │   ├── hostConfig.nix          # role=desktop + server flags=false
│   │   ├── modules/                # modules/darwin + host name + BigMac-only Homebrew apps — see "Macs"
│   │   └── home/                   # Shared HM + workstation layer + modules/home/darwin
│   └── macflurry/                  # Same shape as bigmac/
├── overlays/                       # Custom nixpkgs overlays (claude-code on Whopper + BigTasty, pi-coding-agent on Whopper, BigTasty + the Macs, bun and periphery on Whopper + BigTasty, atuin-darwin on the Macs, aggregate-modules and codex on every NixOS host, the rest Whopper-only)
├── packages/                       # Python CLIs with their tests (flake checks): adguard-cli, and fleet (deploy, clean, reboot, sleep and wake the hosts; see "Deploy")
├── scripts/                        # Helpers: switch-host.sh, bootstrap-mac.sh, keyring-export.py / keyring-import.py (KWallet migration)
├── secrets/
│   ├── dns.yaml                    # SOPS-encrypted AdGuard credentials (BigTasty; PiHome makes its own)
│   ├── whopper.yaml                # SOPS-encrypted (age, primary recipient)
│   ├── bigtasty.yaml
│   └── shared.yaml                 # Secrets more than one host reads, SSH keys included
└── .ensemblr/settings.toml         # Ensemblr setup + run scripts (check, lint, build, rebuild, update)
```

## Hosts

### Whopper (desktop)

| | |
|---|---|
| GPU | AMD Radeon RX 7900 XTX (amdgpu, OpenCL, VA-API) |
| Display | DP-1 @ 3840x2160@144 with HDR, reasserted at session start by the `force-refresh-rate` user service |
| Network | 10 Gbps NIC (`enp10s0`), static IP `10.24.24.5`, Wake-on-LAN, avahi |
| Filesystem | ext4 root, local `/NVMe` + `/SATA`, 8 NFS mounts under `/mnt` (Media, Files, Documents, Camera, Transmission, SLSKD, Paperless, Games) |
| Desktop | KDE Plasma 6 + SDDM (Wayland only), configured through plasma-manager, Vapor global theme, KWallet as Secret Service, KDE Connect |
| Auth | PAM Yubikey challenge-response + u2f for sudo/login |
| Steam | `programs.steam` + gamescope (3840x2160@144, HDR) + steam-presence wired to `STEAM_API_KEY` / `STEAMGRIDDB_API_KEY` sops secrets |
| Streaming | Steam Remote Play (`programs.steam.remotePlay`) |
| Peripherals | Stream Deck via deckmaster, Solaar (built from the psoldunov/Solaar fork), LibrePods, ZSA/QMK keyboards, HP LaserJet printer |

### BigTasty (server)

| | |
|---|---|
| GPU | Intel iGPU (intel-media-driver, Quick Sync, VAAPI) |
| Storage | mdadm RAID array mounted at `/RAID`, NFS mounts `/mnt/{Media,Backup}` |
| Network | static IP `10.24.24.2` (`enp8s0`), openssh (`AllowUsers psoldunov`) |
| Services | jellyfin, plex, sonarr/radarr/lidarr/prowlarr/seerr, flaresolverr, uptime-kuma, immich, paperless, vaultwarden, infisical, nocodb, n8n, syncthing, sotf-server, concierge-server (Concierge's Sync server), cal-diy (scheduling, see [cal.diy](#caldiy)), marklayer (webpage annotation, see [MarkLayer](#marklayer)), tinyauth (login screen for apps without one), searx (SearXNG web search for agents, behind Basic Auth) |
| Reverse proxy | nginx vhosts with Cloudflare DNS-01 ACME for `*.theswisscheese.com`. The UniFi port forward sends WAN 80/443 here from Cloudflare's IP ranges only. Kuma, Jellyfin, Immich, Home Assistant, cal.diy, MarkLayer and its login screen (`auth.theswisscheese.com`) are public through Cloudflare. The \*arr apps, Jellyseerr, Homarr, Portainer, Syncthing and the dashboard take LAN, loopback and Docker peers only ([nginx-lan-only.nix](hosts/bigtasty/modules/nginx-lan-only.nix)). A catch-all vhost refuses the bare IP and unknown names |
| Tunnels | `services.cloudflared` tunnel `CFD_MAIN_TUNNEL` (remotely managed: public hostnames live on the Cloudflare side, and the modules' `ingress` entries have no effect; MCP IS AVAILABLE FOR ALL CLOUDFLARE NEEDS through the `cloudflare-api` server), `services.cloudflare-dyndns` syncing DNS records |
| Docker | `oci-containers`: slskd, transmission, homeassistant, portainer-ce, homarr (+ watchtower from the shared baseline). Networks created by `systemd.services.docker-networks` (After=docker.service), which also removes unused ones |
| File sharing | `services.nfs.server` exports `/export/{transmission,slskd,Paperless,Files,Documents}`, Samba/samba-wsdd + Netatalk for AFP |
| Dev toolchains | Rust from nixpkgs ([packages.nix](hosts/bigtasty/modules/packages.nix)). Swift through swiftly, with swiftlint, swiftformat and Periphery ([swift.nix](modules/home/programs/swift.nix), shared with Whopper). Run `swiftly install latest` once after the first switch: Nix doesn't install the Swift toolchain itself |
| Passwordless sudo | `pam_ssh_agent_auth` checks forwarded SSH agent against `/etc/ssh/authorized_keys.d/psoldunov` |
| DNS | Standby twin of PiHome from [modules/nixos/home-dns](modules/nixos/home-dns/default.nix), AdGuard UI on `127.0.0.1:3003` (see [PiHome](#pihome-dns-appliance)) |

### BigKing (NAS)

An ASUSTOR Lockerstor 4 (AS6604T) that ran ADM until NixOS replaced it. [hosts/bigking/INSTALL.md](hosts/bigking/INSTALL.md) has the install steps.

| | |
|---|---|
| Boot | Two Crucial P5 NVMe drives (ADM's old SSD cache): an ESP on each, kept in step by `extraInstallCommands`, and an mdadm RAID1 holding `/` |
| Storage | ADM's data volume as it was: mdadm RAID 0 over the four WD Reds, btrfs subvolume `base` mounted at `/volume1`. ADM itself stays on the eMMC as a fallback |
| Network | static IP `10.24.24.3` on `bond0`, an 802.3ad bond of the two RTL8125 ports (renamed `lan0`/`lan1` by MAC address) |
| File sharing | NFS exports `/volume1/{Media,Camera,Backup}` to BigTasty and Whopper, and `Games` to Whopper and ShackStack (`10.24.24.7`), Samba (ADM's fruit settings) with a Time Machine share, samba-wsdd, avahi |
| Services | smartd with temperature warnings, Syncthing sharing `/volume1/Games/Emulation` with the Steam Deck, Switch games excluded ([syncthing.nix](hosts/bigking/modules/syncthing.nix)) |
| Front panel | ASUSTOR kernel drivers (mafredri/asustor-platform-driver), fan control from disk and CPU temperatures, LED triggers, `openlcmd` on the LCD |
| Passwordless sudo | Same as BigTasty |

### ShackStack (HTPC)

The living-room PC. It ran Bazzite until NixOS replaced it, and the goal is the same Steam Machine feel: it boots into Steam's Gaming Mode, and Steam's "Switch to Desktop" opens Plasma. [hosts/shackstack/INSTALL.md](hosts/shackstack/INSTALL.md) has the install steps and the TV tests.

| | |
|---|---|
| Hardware | ASUS ROG Strix B760-I, i5-12600K (iGPU off in the firmware), 32 GB, Radeon RX 7800 XT, Samsung 980 PRO 2 TB behind Intel VMD |
| Gaming Mode | Jovian-NixOS: Valve's gamescope session with autologin, steamos-manager, Decky Loader, Proton-GE, and SteamOS's own Plymouth splash. HDR, VRR and 4K@120 are set in Steam's display settings. Kernel `linuxPackages_latest` on its default CPU scheduler. Jovian's `scx_lavd` is off: it moved game audio threads onto the 12600K's E-cores, where the sound crackled |
| Desktop mode | Plasma 6 with the Vapor theme at 200% scale, Firefox, Telegram and 1Password, and a "Return to Gaming Mode" launcher on the panel |
| TV | Sony Bravia (2021) on HDMI 4 through a DP→HDMI 2.1 adapter. HDMI-CEC runs through the adapter: the TV turns on at boot and resume and goes to standby before sleep and power-off, and its remote navigates Steam ([tv-cec](hosts/shackstack/modules/tv-cec/default.nix)) |
| Controllers | DualSense and two Xbox Wireless pads over Bluetooth (AX211), wake from suspend enabled; Logitech Unifying keyboard and mouse |
| Network | NetworkManager with a declared static profile, `10.24.24.7` on `enp7s0`, Wake-on-LAN, avahi, BigKing's Games share automounted at `/mnt/Games` |
| Passwordless sudo | Its own `sudo-shackstack` key through the forwarded agent, as on PiHome |
| Game saves | Alan Wake Remastered and Alan Wake 2 saves sync with Whopper and BigTasty over Syncthing ([game-saves.nix](modules/nixos/game-saves.nix)). Resolution and graphics settings stay on each host |

### PiHome (DNS appliance)

PiHome is a Raspberry Pi 4 Model B Rev 1.5 with 8 GB RAM. Its NixOS configuration is in [hosts/pihome](hosts/pihome) and the flake exposes it as `nixosConfigurations.PiHome`. It uses hostname `pi-home`, SSH alias `pihome`, and static address `10.24.24.9/24` on `eth0` with gateway `10.24.24.1`. It was `/8` on the old Debian card, which made the Pi treat every 10.x address as local, so DNS replies to clients on other VLANs never reached them.

The Pi runs AdGuard, Unbound and SSH, and little else. It has no Home Manager or shared shell config (its login shell is bash), no docs, and none of the installer tools or firmware the SD-image module would add. That keeps rebuilds short: deploys build on the Pi itself, so anything missing from the binary cache compiles on its CPU. Anyone can pull the SD card and read it, so the Pi holds no age key and no SSH private keys other than sshd's host keys.

DNS runs device → AdGuard Home on port 53 → Unbound on `127.0.0.1:5335`. Unbound resolves authoritatively with DNSSEC and QNAME minimisation; there are no public forwarders or fallback. The Pi itself uses `127.0.0.1`. AdGuard policy is declarative in [modules/nixos/home-dns/adguard-settings.nix](modules/nixos/home-dns/adguard-settings.nix): two filter subscriptions (AdGuard DNS filter and AdAway Default Blocklist), two allow rules (`@@||webflow.grsm.io^` and `@@||analytics.google.com^`), one rule that answers Firefox's DoH canary `use-application-dns.net` with NXDOMAIN so Firefox keeps using this resolver, 15 local rewrites including `*.local.theswisscheese.com`, blocked services, and Safe Search. The snapshot was taken from the running container's lowercase `/opt/adguardhome/conf/AdGuardHome.yaml`, migrated locally to schema 34 / AdGuard Home 0.107.79, and checked against live rewrites. `mutableSettings = false`: every service start rewrites AdGuard's config from Nix, with the login hashes filled in on the host. The UI/API bind is `127.0.0.1:3000`, unlike the original Debian container's `0.0.0.0:80`. Nothing proxies it, because the policy is managed in Nix, so the old `adguard.theswisscheese.com` vhost and rewrite are gone. DNS rewrites still target `10.24.24.2`.

The CLI package provides `adguard status`, `adguard pause` (default five minutes), `adguard pause 15m`, `adguard resume`, and `adguard flush`. Pause leaves DNS available. Flush clears Unbound before AdGuard to avoid repopulating stale cache. Workstations get the remote wrapper from [modules/home/workstation/adguard.nix](modules/home/workstation/adguard.nix). It runs each command on `pihome` and then on `bigtasty` over SSH, using forwarded-agent sudo, and reports which server failed if one does. The alias loads PiHome's dedicated `sudo-pihome` identity. The normal GitHub and `id_ed25519` login keys can SSH in, but cannot authorize PiHome sudo. For a fresh installation, rebuild the workstation configuration before cutover so the identity, alias, and CLI are available. On the Pi, run `sudo adguard ...`. The CLI logs in to the API with credentials from a root-only file, never from command-line arguments or the Nix store. On PiHome that file holds a random password made at every boot under `/run/adguard-credentials` ([boot-credentials.nix](modules/nixos/home-dns/boot-credentials.nix)); on BigTasty it comes from `secrets/dns.yaml`. PiHome has no UI login of its own. To reach its UI, tunnel to `127.0.0.1:3000` over SSH and sign in as `adguard-cli` with the password from `sudo cat /run/adguard-credentials/adguard-api.json`.

BigTasty runs a standby copy, so DNS keeps working when the Pi is down. The AdGuard and Unbound setup, the policy and the CLI live in [modules/nixos/home-dns](modules/nixos/home-dns/default.nix), which PiHome and BigTasty both import, so the two servers give the same answers. Only the logins differ: BigTasty reads them from `secrets/dns.yaml` ([sops.nix](modules/nixos/home-dns/sops.nix)), and PiHome makes its own at boot. BigTasty's UI and API listen on `127.0.0.1:3003` because Grafana already has port 3000. Each server keeps its own query log and statistics. Whopper, BigTasty and BigKing list `10.24.24.9` first and `10.24.24.2` second. Whopper's resolved moves to the second server when the first stops answering; BigTasty and BigKing set glibc's `timeout:1`, so a Pi outage costs each lookup one second instead of five. Devices that get DNS from the UniFi DHCP server use the standby only once the network's DHCP settings list both addresses.

PiHome now serves live DNS on NixOS from the spare card. The initial ARM image was built, flashed, and booted; subsequent boot fixes were built and activated in place. Verification covered external DNS, DNSSEC validation, filtering, all 15 rewrites, NTP synchronization, and forwarded-key CLI access. The original Debian 12 / AdGuard Home 0.107.54 card is retained intact for rollback; its old query logs and mutable data were not migrated. Before recreating the original Debian container, back up its active config and work data from the container's writable layer, not the stale `/opt/AdGuardHome/conf/AdGuardHome.yaml` bind mount. Follow [hosts/pihome/INSTALL.md](hosts/pihome/INSTALL.md) for repeat spare-card installations, verification, and rollback. Nothing has to be copied onto the card before first boot. `all` includes PiHome but switches it last, once every other host has finished building (see [Deploy](#deploy)).

### Macs (BigMac, MacFlurry)

Both Macs import the same baseline from [modules/darwin](modules/darwin) and the same home-manager layer from [modules/home/darwin](modules/home/darwin). A host's own directory sets its name, its state version and the Homebrew apps only it gets.

| | |
|---|---|
| Hardware | Apple silicon (`aarch64-darwin`). BigMac is reached as `bigmac.local`, MacFlurry (a MacBook Pro on Wi-Fi with a DHCP address) as `macflurry.local` |
| Nix | Upstream Nix, owned by nix-darwin (`nix.enable`); same access-token include as Whopper |
| Shell | Nix's zsh as login shell (set during activation), set up as on the other hosts (see [Shell](#shell)). Fish is still installed, with the same prompt, tools, aliases, secrets and MCP tokens. Touch ID for sudo |
| Apps | Every GUI app is a Homebrew cask or a Mac App Store app. Apps both Macs get are in [modules/darwin/homebrew.nix](modules/darwin/homebrew.nix); the rest are in each host's own list, [bigmac](hosts/bigmac/modules/homebrew.nix) or [macflurry](hosts/macflurry/modules/homebrew.nix) |
| Runtimes | node, bun, deno and python from mise ([mise.nix](modules/home/darwin/mise.nix)) |
| Syncthing | home-manager's `services.syncthing`, run by launchd ([syncthing.nix](modules/home/darwin/syncthing.nix)). Sync lives in `~/Sync` and Obsidian in `~/Obsidian`, outside `~/Documents`, where macOS would ask for permission again after every Syncthing update. The devices and folders come from [lib/syncthing.nix](lib/syncthing.nix) |
| Claude Code statusline | Token Station from the `psoldunov/tap` cask; its flake is Linux-only |

Where the Macs' software comes from:

| Kind | Source |
|---|---|
| GUI apps | Homebrew casks; App Store-only apps through `homebrew.masApps`. Ghostty's config still comes from [workstation/ghostty.nix](modules/home/workstation/ghostty.nix), shared with Whopper |
| Agent CLIs that release several times a week (codex, Claude Code from the `claude-code@latest` cask) | Homebrew, upgraded by `update_system` only |
| Tap-only or macOS-only formulae | Homebrew, the same set on both Macs |
| pi | This repo's overlay (`overlays/pi-coding-agent`), same version as Whopper |
| Atuin | Upstream's release binary at nixpkgs' version ([overlays/atuin-darwin.nix](overlays/atuin-darwin.nix)). A source build fails its tests here and is never in the cache. When nixpkgs bumps atuin, add the new release's hash; until then the Macs keep the newest release that has one and evaluation warns |
| Formulae cache.nixos.org has no aarch64-darwin build for (tesseract) | Homebrew bottles, so no Mac compiles them |
| Every other CLI | nixpkgs: [workstation/cli.nix](modules/home/workstation/cli.nix) + [darwin/packages.nix](modules/home/darwin/packages.nix) |

To give an app to one Mac only, add it to that host's `homebrew.nix`. Put it in the shared file only when both Macs should have it. nix-darwin merges the lists.

Homebrew's `bin` comes after the Nix profiles on `PATH`, so the Nix copy wins when a tool is in both. `rebuild_system` installs missing brew packages but never upgrades them. With `onActivation.cleanup = "uninstall"`, a rebuild removes anything brew has that neither the shared list nor the host's list names. App data stays.

## Shell

zsh is the login shell on every host except PiHome, which keeps NixOS's default bash. [modules/nixos/shell.nix](modules/nixos/shell.nix) sets it on the NixOS hosts and [modules/darwin/system.nix](modules/darwin/system.nix) on the Macs. Fish is still installed and configured, so running `fish` gives the old setup.

[modules/home/shell/zsh.nix](modules/home/shell/zsh.nix) makes zsh work like fish:

| | |
|---|---|
| Typing | Commands are coloured as you type (zsh-syntax-highlighting). A grey suggestion from history follows the cursor, from Atuin's history first. Right or End accepts all of it, Ctrl-Right or Alt-Right one word |
| Tab | A fuzzy menu (fzf-tab) that matches case-insensitively and on partial words (`f-b` finds `foo-bar`). `<` and `>` switch between groups. Completing `cd` previews each directory |
| Keys | Emacs-style, as in fish. Home, End, Delete and the Ctrl/Alt arrows work. Alt-Backspace stops at `/`, Alt-E opens the line in `$EDITOR`, Alt-S adds or removes `sudo` |
| Directories | Typing a directory's name cds into it. `cd -<Tab>` lists the ones visited before |
| Same as fish | The starship prompt, Atuin on Ctrl-R and Up, `j` (zoxide), `y` (yazi), the fzf widgets, the aliases and `mkcd`. Desktops also get `fzf_kill`, and Whopper gets `open` |

`reload` restarts zsh, for example after a rebuild.

## `hostConfig`

Per-host roles passed to modules through `specialArgs`. PiHome has none. The roles are set in [hosts/whopper/hostConfig.nix](hosts/whopper/hostConfig.nix), [hosts/bigtasty/hostConfig.nix](hosts/bigtasty/hostConfig.nix), [hosts/bigking/hostConfig.nix](hosts/bigking/hostConfig.nix), [hosts/shackstack/hostConfig.nix](hosts/shackstack/hostConfig.nix), [hosts/bigmac/hostConfig.nix](hosts/bigmac/hostConfig.nix) and [hosts/macflurry/hostConfig.nix](hosts/macflurry/hostConfig.nix):

| Field | Type | Meaning |
|---|---|---|
| `role` | `"desktop" \| "server" \| "htpc"` | Broad-stroke gate. `modules/home/shell/` uses it to omit desktop-only env vars (ghostty/thunderbird/prisma/deno), aliases (`suspend`), fish and zsh functions (`open`, `fzf_kill`), and the `git` keychain key on servers. `"htpc"` (ShackStack) gets the server shell too, since it runs games, not a dev setup. macOS vs Linux is not a flag: shared home modules check `pkgs.stdenv.hostPlatform.isDarwin`. |

## Shared NixOS modules

[modules/nixos/default.nix](modules/nixos/default.nix) is imported first by each host's `modules/default.nix`. Host modules add to or override this baseline.

| File | Purpose |
|---|---|
| `boot.nix` | systemd-boot (`configurationLimit = 10`), EFI variables, swraid + mdadm `MAILADDR` |
| `locale.nix` | `Asia/Nicosia`, `en_US.UTF-8` with metric `LC_MEASUREMENT` and `en_GB` time |
| `nix.nix` | flakes, `auto-optimise-store`, `trusted-users = ["psoldunov"]`, allowUnfree/Insecure/Broken, nix-ld, `stateVersion` |
| `overlays.nix` | `overlays/claude-code` (Claude Code from Anthropic's `latest` channel), `overlays/codex` (codex from upstream's prebuilt release package, pinned by `update_codex`) and `overlays/aggregate-modules.nix` (see [Upstream workarounds](#upstream-workarounds)) |
| `openssh.nix` | openssh with `AllowUsers psoldunov` |
| `users.nix` | `psoldunov` account (wheel/docker/libvirtd/video) |
| `shell.nix` | zsh as the login shell, fish installed too |
| `sops.nix` | sops format + age key path |
| `virtualisation.nix` | docker + libvirtd + containerd, `oci-containers` backend, watchtower |
| `hardware.nix` | `hardware.graphics` (+32-bit), fwupd, Apple SuperDrive udev rule |
| `programs.nix` | mtr, git + lfs, iperf3 |

[home-dns](modules/nixos/home-dns/default.nix) is not part of the baseline. PiHome and BigTasty import it themselves, each through its own credentials file (see [PiHome](#pihome-dns-appliance)). Neither is [game-saves.nix](modules/nixos/game-saves.nix), which Whopper and ShackStack import to sync their Alan Wake Remastered and Alan Wake 2 saves over Syncthing. BigTasty imports it too and keeps a copy in `/RAID/apps/syncthing`, so a save still reaches the other machine when the two are never on at the same time. BigTasty also shares the Remastered saves with the Steam Deck.

## Whopper modules

[hosts/whopper/modules/default.nix](hosts/whopper/modules/default.nix) imports:

| File | Purpose |
|---|---|
| `boot.nix` | amdgpu/nfs initrd modules, Plymouth (`nixos-bgrt`), quiet boot, kernel params |
| `desktop-environment.nix` | Plasma 6 + SDDM (Wayland), XDG + mime defaults, partition-manager, KDE Connect (+ firewall 1714-1764), gvfs/udisks2 |
| `fonts.nix` | Font packages (incl. apple-fonts) |
| `hardware.nix` | AMD VA-API/VDPAU packages, OpenCL, Logitech/Solaar, Bluetooth, LibrePods, xone, SANE, printer, Stream Deck udev rule |
| `mounts.nix` | `/NVMe`, `/SATA`, NFS mounts under `/mnt` |
| `networking.nix` | hostname, static IP on `enp10s0`, firewall ports, openssh hardening, avahi, Skrepka firewall |
| `nix.nix` | nix-path, nix-gaming Cachix substituter, idle daemon scheduling, `max-jobs`/`cores` |
| `overlays.nix` | catppuccin-vsc and the local overlays (mpv-mpris, vapor-kde, duckstation, motrix, pi-coding-agent, bun 1.5.0 until nixpkgs ships it, bambu-studio, periphery, solaar) |
| `packages.nix` | System packages, unfree/insecure allowances, Steam + steam-presence, gamescope, gamemode, nano, 1Password |
| `security.nix` | polkit, rtkit, PAM Yubikey + u2f, gnupg agent |
| `services.nix` | vscode-server, syncthing, and other desktop services |
| `sops.nix` | Whopper system secrets |
| `users.nix` | Extra groups for `psoldunov` (disk, i2c, input, uinput, scanner, lp, librepods, ...) |
| `virtualisation.nix` | Whopper containers (portainer agent) |

## BigTasty modules

[hosts/bigtasty/modules/default.nix](hosts/bigtasty/modules/default.nix) imports:

| File | Purpose |
|---|---|
| `boot.nix` | kvm-intel, blacklisted nvidia/nouveau, `vm.overcommit_memory` sysctl, iHD VA-API driver |
| `networking.nix` | hostname, static IP, firewall ports, openssh (`PrintMotd=false`, `PrintLastLog=false`), `pam_ssh_agent_auth`, sudo `env_keep SSH_AUTH_SOCK` |
| `hardware.nix` | Intel media/VA-API/compute packages, intel-gpu-tools, nbd.server (cdrom), powertop, mdmonitor |
| `filesystems.nix` | `/RAID` ext4, NFS mounts, bind mounts for `/export/*` |
| `users.nix` | `psoldunov` extras (`media` group, linger, declarative `openssh.authorizedKeys.keys`), `cloudflared` system user |
| `nix-locale.nix` | `permittedInsecurePackages` for .NET 6 (locale and base nix settings are shared) |
| `packages.nix` | Server-side `environment.systemPackages` |
| `services-media.nix` | jellyfin, plex (library in `/var/lib/plex`, copied from ADM's Plex on BigKing; Quick Sync through `/dev/dri/renderD128`; requires the `/mnt/Media` mount), uptime-kuma, *arr stack (sonarr/radarr/lidarr/prowlarr/seerr), flaresolverr (Prowlarr Cloudflare proxy), `programs.chromium` |
| `services-web.nix` | nginx vhosts + ACME with Cloudflare DNS-01, catch-all default vhost, LAN-only access lists from `nginx-lan-only.nix` |
| `services-cloudflare.nix` | `services.cloudflared` tunnel `CFD_MAIN_TUNNEL` (dashboard-managed ingress; see the note in the file), `services.cloudflare-dyndns` |
| `services-shares.nix` | `services.nfs.server`, Samba (workgroup WORKGROUP, MacSamba/fruit), samba-wsdd, netatalk, `systemd.services.sharesSync` (hourly rsync timer requiring the source and NAS mounts) |
| `services-misc.nix` | gnupg agent |
| `virtualisation.nix` | Host `oci-containers`, transmission restart policy, `systemd.services.docker-networks` oneshot creating immich-/paperless-/nocodb-/infisical-/cal-diy-network |
| `sops.nix` | sops secrets for env files referenced by docker containers + ACME |
| `services/` | Pre-extracted service modules: `immich`, `paperless`, `syncthing`, `sotf-server`, `n8n`, `nocodb`, `vaultwarden`, `infisical`, `concierge-server`, `cal-diy`, `marklayer`, `searxng`, `tinyauth` |
| `services/media-audio-fix/` | Nightly job (01:00) that rewrites audio in `/mnt/Media` for the LG C2, which can't decode DTS. DTS tracks become AC3, and audio that isn't English, Russian or the title's original language (from Sonarr/Radarr) is dropped. It only touches files that need a change and starts no new file after 07:30. Preview with `media-audio-fix --dry-run`; add `--sonarr-config` and `--radarr-config` to include the language drops |

`sharesSync` and `immichSync` run hourly, starting 10 and 5 minutes after boot respectively. Both require their source filesystem and `/mnt/Backup` to be mounted. They mirror deletions too, so they do not replace a versioned backup. Immich's live PostgreSQL directory is excluded; the job checks for a non-empty, gzip-intact database dump less than 48 hours old in the NAS copy of `uploads/backups`. That check does not prove a restore works. Any old raw PostgreSQL copy on the NAS is left untouched.

Real `media-audio-fix` runs take a local lock; previews do not alter files. Installation of a converted file uses hard links to avoid overwriting a concurrent import. If a run stops during the final swap, the original may remain under a hidden `.audiofix.held` name and need manual recovery. Later runs warn about these files and leave them alone.

### cal.diy

[services/cal-diy.nix](hosts/bigtasty/modules/services/cal-diy.nix) runs cal.diy, the MIT community edition of Cal.com, at https://cal.theswisscheese.com/. nginx proxies it to `127.0.0.1:3010`, cloudflare-dyndns keeps its proxied record, and Postgres keeps its data in the `cal-diy_pgdata` Docker volume.

Nobody publishes a cal.diy image, so the `cal-diy-image` oneshot builds `localhost/cal-diy:<tag>` on BigTasty from the commit pinned in the module, before `docker-cal-diy` starts. It skips the build when that tag exists. A cold build takes about 8 minutes and the image is about 5 GB. To update, change `rev` and `hash`: the tag is derived from the source and the build arguments, so the next switch builds the new image and restarts the container on it. Watchtower leaves this container alone.

Signups are switched off when the image is built (`NEXT_PUBLIC_DISABLE_SIGNUP`). On the first start, `cal-diy-bootstrap` creates the admin, `philipp@theswisscheese.com` with username `philipp`, through the setup wizard on loopback. nginx answers the wizard only for LAN, loopback and Docker peers, and LAN browsers come in through Cloudflare, so nobody else can claim an empty instance. Read the generated password on BigTasty:

```sh
sudo cat /var/lib/cal-diy-bootstrap/admin-password
```

After the first login, change the password in Settings > Security > Password and turn on two-factor authentication in Settings > Security > Two-factor auth. Until the admin signs in with 2FA, cal.diy treats them as an inactive admin and keeps them out of Settings > Admin, which is where other people's accounts are added (Settings > Admin > Users). CalDAV and Apple Calendar work out of the box. Google Calendar and Google Meet take their keys from `GOOGLE_API_CREDENTIALS`, the OAuth client JSON downloaded from Google Cloud, which the container writes into both apps every time it starts. A key changed in Settings > Admin > Apps lasts only until the next restart, so change the secret instead. Other apps that need OAuth keys, such as Office 365 and Zoom, stay off until their keys are added in Settings > Admin > Apps. Google's OAuth consent screen links to a privacy policy and terms of service, so nginx serves both as static pages at `/privacy` and `/terms` from [services/cal-diy-pages](hosts/bigtasty/modules/services/cal-diy-pages). Booking emails go through Resend as `cal@theswisscheese.com`. The `CAL_DIY_SETTINGS` sops secret holds the database password, the NextAuth and encryption keys, the cron API key, the Resend key and the Google OAuth client. A change to it restarts the container on the next switch.

### MarkLayer

[services/marklayer](hosts/bigtasty/modules/services/marklayer/default.nix) runs [MarkLayer](https://github.com/thevrus/MarkLayer), which puts shared comments and drawings on any webpage, at https://marklayer.theswisscheese.com/. nginx proxies it to `127.0.0.1:3011` and cloudflare-dyndns keeps its proxied record. Boards, uploads and the database are in `/RAID/apps/marklayer`, which no backup job covers. The container stays down when `/RAID` isn't mounted.

Upstream supports Cloudflare Workers only and publishes no server image. The `marklayer-image` oneshot builds `localhost/marklayer:<tag>` on BigTasty from the commit pinned in the module, and [server.mjs](hosts/bigtasty/modules/services/marklayer/server.mjs) runs it in Miniflare, Cloudflare's local Workers runtime. To update, change `rev` and `hash`, then check that a board still opens. Voice-note transcripts need Workers AI and don't work here.

Every page, share links included, asks for a login at https://auth.theswisscheese.com/ first. [Tinyauth](https://tinyauth.app) serves that screen ([services/tinyauth.nix](hosts/bigtasty/modules/services/tinyauth.nix)) and nginx checks each request with it. There are two accounts: `philipp`, and `guest` to hand to clients. MarkLayer treats them the same. Read the passwords from the checkout:

```sh
sops -d --extract '["TINYAUTH_PASSWORD"]' secrets/bigtasty.yaml        # philipp
sops -d --extract '["TINYAUTH_GUEST_PASSWORD"]' secrets/bigtasty.yaml  # guest
```

To add a person, make a hash with `mkpasswd -m bcrypt` and append `,<name>:<hash>` to `TINYAUTH_AUTH_USERS` in the `TINYAUTH_ENV` secret. A login lasts a day. An AI agent that uses a board's MCP address has to send the same username and password as Basic auth.

MarkLayer loads whatever URL a user types from the home connection. Three limits keep that away from the LAN:

- The worker can only connect to public addresses, checked after DNS resolution, so a public name that points at `10.24.24.0/24` fails.
- It can only use ports 80 and 443, because the router's own services also answer on the WAN IP from inside.
- nginx drops the `MF-*` headers Miniflare trusts and returns 404 for its development endpoints under `/cdn-cgi/` and `/__cf_local/`.

Boards and uploads are deleted 90 days after their last view. MarkLayer's own sign-in links, for its dashboard, go through Resend as `marklayer@theswisscheese.com`, using the key in `CONCIERGE_SMTP_PASSWORD`. The Chrome extension from the store saves to marklayer.app, not to this server.

## BigKing modules

[hosts/bigking/modules/default.nix](hosts/bigking/modules/default.nix) imports:

| File | Purpose |
|---|---|
| `asustor/` | `hardware.asustor` drivers (it87 mainline drivers blacklisted, `acpi_enforce_resources=lax`), `asustor-fan` (pwm1 from drivetemp and coretemp), `asustor-leds` (disk, LAN and status LED triggers), `openlcmd` built from `lcm` |
| `boot.nix` | Copies `/boot` to `/boot-fallback` after each bootloader install, zram swap, `stateVersion` 26.11 |
| `filesystems.nix` | `/volume1`: ADM's btrfs on the RAID 0, `subvol=base`, `nofail` |
| `hardware.nix` | smartd (self-tests, warns above 45 °C), lm_sensors, mdmonitor to syslog |
| `networking.nix` | hostname, `lan0`/`lan1` link names, `bond0`, static IP, NFS firewall ports, openssh, `pam_ssh_agent_auth` |
| `services-shares.nix` | `services.nfs.server`, Samba, samba-wsdd, avahi Time Machine advert; NFS and Samba require the `/volume1` mount |
| `users.nix` | `psoldunov` pinned to uid 1000, ADM's `admin` (uid 999) and `administrators` (gid 999) declared so the ids stay theirs |

## Home-server monitoring

Open **https://dashboard.theswisscheese.com/** from the home LAN (`10.24.24.0/24`). First add a local DNS override: `dashboard.theswisscheese.com → 10.24.24.2`. Do not add a Cloudflare Tunnel for it. The existing Cloudflare DNS-01 credentials issue its TLS certificate; nginx checks the socket peer's address, not a supplied `X-Forwarded-For` header. Away from home it is reachable only over the UniFi WireGuard VPN (`192.168.77.0/24`), which the same access list admits.

The default Grafana home dashboard covers BigTasty and BigKing: readiness, CPU/RAM histories, local disk capacity and required mounts, temperatures, Intel engine busy, systemd unit states, HTTP reachability and launch links. [services.nix](hosts/bigtasty/modules/monitoring/services.nix) defines the launch catalog and probe targets together. Homarr and Uptime Kuma are unchanged.

It also watches both DNS servers. Blackbox on BigTasty queries PiHome (`10.24.24.9`) and the BigTasty standby (`10.24.24.2`) at the LAN addresses clients use, with two checks each: a public name (`example.org`) proves recursion works, and the `portainer.theswisscheese.com` rewrite returning `10.24.24.2` proves AdGuard's policy is loaded. The DNS panel shows ANSWERING, FAILING or NO DATA per server and check, next to a lookup-time history. [dns.nix](hosts/bigtasty/modules/monitoring/dns.nix) lists the servers and checks. On BigTasty, `adguardhome` and `unbound` are expected units in the unit-state table. PiHome itself runs no exporter, so its CPU, memory and temperatures are not on the dashboard.

### Architecture and first deployment

[server-monitoring](modules/nixos/server-monitoring/default.nix) is explicitly imported by these two servers, not the desktop baseline. Native node exporters collect CPU, memory, filesystem, hwmon, systemd and textfile metrics. Expected units include OCI `serviceName` values, covering support databases and Redis containers too.

| Host | Listener | Access |
|---|---|---|
| BigTasty | Grafana `127.0.0.1:3000` | nginx HTTPS, LAN plus loopback, Grafana login required |
| BigTasty | Prometheus `127.0.0.1:9090`, blackbox `127.0.0.1:9115`, node `127.0.0.1:9100` | Loopback only; no metric API nginx routes |
| BigKing | Node `10.24.24.3:9100` | Firewall accepts only `10.24.24.2` on `bond0`; rule lifecycle managed by NixOS; no global port opening |

The NAS scrape is unencrypted and unauthenticated, so keep the home network trusted. Existing application exposures are unchanged. Metrics stay on BigTasty. Grafana's reporting/update checks are disabled; only its required official Prometheus datasource is installed, without optional apps. Monitoring does not collect logs, read Docker sockets or add an alerting stack.

Scrapes run every 15 seconds; Grafana refreshes every 30 seconds. Prometheus retains up to 7 days / 1 GB of samples, whichever limit it reaches first. Its WAL, head and compaction need additional disk space.

Deploy **BigKing first, then BigTasty**, after reviewing the diff:

```sh
nixos-rebuild switch --flake .#BigKing --target-host psoldunov@bigking --build-host psoldunov@bigking --sudo
nixos-rebuild switch --flake .#BigTasty --target-host psoldunov@bigtasty --build-host psoldunov@bigtasty --sudo
```

These are deployment instructions; this change does not run them. Unlike `rebuild_system`, these commands do not pull/rebase/commit automatically. Wait for the NAS exporter before starting its central scraper.

### Login and persistent credentials

Grafana requires login, with anonymous access and sign-up disabled. Before its first start, the root `grafana-bootstrap` oneshot generates independent random admin and encryption secrets on BigTasty. `/var/lib/grafana-bootstrap` is `root:grafana`, directory `0750`, files `0640`. The generator does not put secrets in the Nix store or logs and needs no new SOPS entry.

On BigTasty, retrieve the initial password privately:

```sh
sudo cat /var/lib/grafana-bootstrap/admin-password
```

Log in as **admin**, then change the password in Grafana. That file is only the initial bootstrap: rebuilds do not reset the database's password. `/var/lib/grafana-bootstrap/secret-key` is Grafana's persistent encryption key, not a password; do not delete or casually rotate it. Back up `/var/lib/grafana` and `/var/lib/grafana-bootstrap` together, privately. Use Grafana's supported admin reset procedure for password recovery rather than deleting the database or bootstrap files.

### Verify after deployment

On BigKing:

```sh
systemctl status prometheus-node-exporter server-intel-gpu-sample.timer
journalctl -u server-intel-gpu-sample --since '10 minutes ago'
findmnt --mountpoint /volume1
```

On BigTasty:

```sh
systemctl status grafana-bootstrap grafana prometheus prometheus-blackbox-exporter prometheus-node-exporter
curl --fail http://127.0.0.1:9100/metrics
curl --fail http://10.24.24.3:9100/metrics
curl --fail http://127.0.0.1:9090/api/v1/targets
curl --get --data-urlencode 'query=up{job="node"}' http://127.0.0.1:9090/api/v1/query
curl --get --data-urlencode 'query=probe_success{job="web-reachability"}' http://127.0.0.1:9090/api/v1/query
curl --get --data-urlencode 'query=time()-server_intel_gpu_last_success_timestamp_seconds' http://127.0.0.1:9090/api/v1/query
curl --get --data-urlencode 'query=node_systemd_unit_state{state="failed"} == 1' http://127.0.0.1:9090/api/v1/query
```

Both node targets should be `up=1`, expected units should be present, and successful GPU samples should be less than 60 seconds old. In a LAN browser check TLS, login, the default dashboard, sensor/storage legends and launch links. From another LAN client, check that `10.24.24.3:9100` is blocked. From outside the allowed subnet, check that the dashboard is denied even with `X-Forwarded-For: 10.24.24.2`. Only BigTasty should be able to scrape the NAS.

### Health semantics and limits

- Unit state and HTTP responding are separate checks. Authentication challenges (`401`/`403`), redirects and Transmission's `409` challenge count as reachable. Probes do not sign in or check application correctness. They test loopback origins, not public DNS, nginx or Cloudflare. Only Portainer's self-signed loopback origin skips TLS verification. Launch links are configured URLs, not evidence of a live response.
- Scheduled jobs can be `inactive` (idle). Missing expected units show `MISSING / NO DATA`; an exporter outage leaves no data and a down readiness indicator. NFS/Samba and integration-only APIs have process checks, not web UI probes. AdGuard is on another host and outside this dashboard.
- `/volume1` has `nofail`: an absent mount shows `NOT MOUNTED`, never the root directory's capacity. Disk panels include only `/`, `/RAID` and `/volume1` ext4/btrfs mounts, excluding NFS/binds/Docker overlays. They do not measure RAID redundancy or full SMART health.
- hwmon supplies CPU, NVMe and HDD temperatures where available, labelled by chip/device/sensor. BigTasty loads `drivetemp`; BigKing's drivers and fans are untouched. Some sensors may be absent. A separate Intel GPU temperature may be N/A; the dashboard does not invent one.
- Intel utilization is real `intel_gpu_top` per-engine busy, not Glances frequency/max and not a sum of engines. The bounded sampler discovers Intel DRM cards by vendor, discards the startup sample and atomically writes metrics. Failures remove previous utilization; the dashboard also hides samples older than 60 seconds. Only the sampler receives `CAP_PERFMON` and DRM access; global perf restrictions stay unchanged. Each live kernel/driver still needs a successful sampling check.
- slskd's existing mapping exposes 5030 while `ASPNETCORE_HTTP_PORTS=7080`. Its configured link/probe may fail until that separate service issue is fixed. This change leaves it alone.

Focused checks, without deployment or a full system build:

```sh
python3 -m unittest discover -s modules/nixos/server-monitoring -p 'test_*.py' -v
nix eval --no-write-lock-file --raw .#nixosConfigurations.BigTasty.config.system.build.toplevel.drvPath
nix eval --no-write-lock-file --raw .#nixosConfigurations.BigKing.config.system.build.toplevel.drvPath
```

Inside Ensemblr, run tests and evaluations through its compute queue.

## Flake inputs

| Input | Purpose |
|---|---|
| `nixpkgs` | nixos-unstable — default package set |
| `nixpkgs-stable` | nixos-25.05 — calibre, Obsidian |
| `home-manager` | NixOS module on Whopper, BigTasty, BigKing and ShackStack, nix-darwin module on the Macs |
| `disko` | BigKing's NVMe partitioning, used by nixos-anywhere at install time |
| `asustor-platform-driver`, `lcm` | BigKing's ASUSTOR kernel drivers (NixOS module) and the source of its LCD daemon |
| `nix-darwin` | The Macs' system layer |
| `plasma-manager` | Whopper declarative KDE Plasma config |
| `sops-nix` | NixOS + HM secret management |
| `nix-gaming` | Whopper pipewire low-latency + platform-optimizations |
| `catppuccin`, `catppuccin-vsc` | Whopper. The catppuccin modules are imported with theming off; catppuccin-vsc supplies the VS Code theme |
| `vscode-server` | Both hosts — VS Code Remote-SSH support |
| `zen-browser`, `apple-fonts` | Whopper |
| `steam-presence` | Whopper Steam Discord presence |
| `skrepka` | Whopper clipboard history with LAN sync (HM module + NixOS firewall ports) |
| `token-station` | Whopper tray monitor for Claude Code and Codex plan usage |
| `solaar` | Non-flake source for `overlays/solaar.nix` (psoldunov/Solaar fork) |
| `context-mode`, `cursor-plugins` | Claude Code plugin sources (`cursor-plugins` supplies pstack) |

## Adding a new host

1. `mkdir hosts/<name>` and create `hardware.nix` (from `nixos-generate-config --show-hardware-config`), `hostConfig.nix`, `default.nix`, `modules/default.nix` and a home module. `modules/default.nix` imports `../../../modules/nixos`; the home module imports `../../../modules/home`.
2. Add one entry to [flake.nix](flake.nix):
   ```nix
   nixosConfigurations.<Name> = mkHost {
     inherit system;
     specialArgs = {
       inherit inputs outputs pkgs-stable;
       hostConfig = import ./hosts/<name>/hostConfig.nix;
     };
     modules = [
       ./hosts/<name>/default.nix
       sops-nix.nixosModules.sops
       home-manager.nixosModules.home-manager
       # plus whatever extra modules this host needs
       {
         home-manager = {
           extraSpecialArgs = { inherit inputs outputs pkgs-stable; hostConfig = ...; };
           useGlobalPkgs = true;
           useUserPackages = true;
           backupFileExtension = "hm-backup";
           overwriteBackup = true;
           users.psoldunov = import ./hosts/<name>/home/home.nix;
           sharedModules = [ sops-nix.homeManagerModules.sops ];
         };
       }
     ];
   };
   ```
3. Create `secrets/<name>.yaml` and add a matching `creation_rules` entry to [.sops.yaml](.sops.yaml).
4. Add `<Name>` to `fleetHosts` in [modules/home/workstation/scripts.nix](modules/home/workstation/scripts.nix) so `fleet` and `all` know it. Give it a row in the table in [rules/common/fleet.md](modules/home/programs/claude-code/rules/common/fleet.md) too: that rule tells every agent what the host is and how to reach it, and evaluation fails until the row exists. A host the others depend on while they build, like PiHome for DNS, gets `last = true`; one that is often asleep or away gets `roaming = true`.

A macOS host follows [hosts/macflurry](hosts/macflurry) instead: copy its directory, add `<Name> = mkMac "<name>";` to `darwinConfigurations` in [flake.nix](flake.nix), and give it `kind = "darwin"` in `fleetHosts`. Remote sudo also needs a `sudo-<name>` key: its public half in [lib/ssh-keys.nix](lib/ssh-keys.nix) (`identities`, `authorized` and `sudo`), its private half as `SSH_KEY_SUDO_<NAME>` in `secrets/shared.yaml`, and a host block in [workstation/ssh.nix](modules/home/workstation/ssh.nix). Then bootstrap it (see [Bootstrapping a Mac](#bootstrapping-a-mac)).

## Deploy

`fleet` deploys and looks after every host. Only the workstations (Whopper and the Macs) have it: [modules/home/workstation/scripts.nix](modules/home/workstation/scripts.nix) installs it and holds its host list, and the code is in [packages/fleet](packages/fleet). On a terminal, plain `fleet` asks what to do and on which hosts, in a gum menu that shows which hosts answer. For rebuild, update and clean it also asks whether to wake sleeping hosts first and whether to reboot: before a clean, after a rebuild or update.

```fish
fleet                               # menu: pick an action, then the hosts
fleet rebuild [host...|all]         # switch hosts to the flake, then commit and push
fleet update [host...|all]          # nix flake update and the update_* pins, switch (--upgrade-all on NixOS, brew and mise upgrades on the Macs), commit and push
fleet clean [host...|all]           # nix-collect-garbage -d as root and as the user, docker image prune (skipped if docker doesn't answer in 20 s), brew cleanup
fleet clean all --reboot            # reboot each host first, then clean it once it is back
fleet rebuild ShackStack --wake     # send Wake-on-LAN first if it doesn't answer
fleet reboot [host...|all]          # reboot, then wait up to 10 min for ssh to answer again
fleet sleep [host...]               # suspend Whopper, ShackStack or a Mac
fleet wake [host...]                # Wake-on-LAN (Whopper, ShackStack), then wait for ssh
fleet status                        # which hosts answer over ssh
fleet report                        # print the last run's report
fleet fix [--agent claude|codex|pi] # hand the last run's failures and evaluation warnings to an agent
```

Host names work in any case. `rebuild_system`, `update_system` and `clean_system` still exist and call `fleet rebuild`, `fleet update` and `fleet clean`, with this machine as the host when none is given. `shackstack-sleep` and `shackstack-wake` call `fleet sleep ShackStack` and `fleet wake ShackStack`.

A switch on this machine runs `nixos-rebuild` or `darwin-rebuild` locally. Any other host is reached as `psoldunov@<host>`:

- Linux to Linux (Whopper to BigTasty, BigKing or ShackStack): `nixos-rebuild --target-host --use-substitutes --sudo`. Whopper builds the system and sends over only what it compiled; the target downloads everything else from cache.nixos.org. A package two hosts share, such as Concierge's crates, compiles once. From another NixOS host, fleet passes `--build-host psoldunov@whopper`, so Whopper still does the building. PiHome is aarch64 and builds itself.
- Anything involving macOS: `nix flake archive --to ssh-ng://<host>` copies the flake and every input, private ones included, into the target's store. Then `ssh -t <host> sudo <nixos|darwin>-rebuild switch` builds and activates it there. sudo asks for the target's password once, and the session keeps that ticket alive for Homebrew's `.pkg` installs and, under `fleet update`, for `update_bleeding_edge`. Like `--target-host`, this deploys the local working tree.

`fleet rebuild` and `fleet update` work in `~/.nixfiles` (or `$FLAKE_DIR`). Every workstation commits there, so they first run `git pull --rebase --autostash`. A conflict stops the run. Then they `git add -A`, and once every host has switched they commit everything (`rebuild commit <date>` / `update commit <date>`) and push. A host skipped because it was asleep doesn't hold the commit back; a failed one does.

Several hosts switch in parallel. If this machine is one of them, or the run is an update, sudo asks for its password first. The remote hosts authenticate with the forwarded agent, so nothing prompts once the builds start. Each output line starts with `[Host]`. Ctrl-C stops every host. A single host gets the terminal's input, so its sudo and ssh can still prompt.

PiHome is the exception to "in parallel". Every other host resolves names through it, and a switch that restarts AdGuard or Unbound would break their downloads mid-build. So PiHome goes on its own after the others have finished, even when one of them failed. Reboots follow the same order. Hosts marked `last = true` in `fleetHosts` ([scripts.nix](modules/home/workstation/scripts.nix)) are handled this way.

MacFlurry is a laptop, BigMac a desktop Mac and ShackStack an HTPC, and any of them can be asleep or away. fleet checks every remote host first with a 5-second `ssh` that can't prompt. Under `all`, a host marked `roaming = true` that doesn't answer is skipped with a warning; any other host that doesn't answer is reported as failed and the rest carry on. With `--wake`, a host that has a `wakeMac` gets a Wake-on-LAN packet instead and joins the run once ssh answers. The check runs in batch mode, so it also counts a host as down until this machine has its host key in `known_hosts`.

`--reboot` means different things per action. With `clean`, every remote host reboots first, so nothing still running holds old store paths, and fleet cleans each one once it is back. A host that doesn't come back isn't cleaned. This machine can't reboot without ending fleet, so it is cleaned without a reboot, and the report says so. With `rebuild` and `update`, fleet reboots the hosts whose switch succeeded, afterwards, and this machine goes last, after the report is written (fleet asks first on a terminal).

fleet watches each rebooted host go down and come back over ssh, and reports it as failed when it isn't back within 10 minutes. A Mac with FileVault stays at its login screen after a reboot, so it shows up that way until someone unlocks it.

### Errors, evaluation warnings and agents

Every run keeps a directory under `~/.local/state/fleet/runs/` with one log per host and step, plus `report.md` and `report.json`. The newest 30 runs are kept. fleet reads each log for nix `error:` blocks, taking the innermost message of a `--show-trace` as the headline, and for git, ssh, sudo, Homebrew and activation failures. It also collects `evaluation warning:` and `trace: warning:` lines. Errors come from the hosts that failed; warnings come from every host, failed or not. The summary at the end lists each host's result with its first error and its warning count.

When a run has failures or warnings, fleet offers to start Claude Code, Codex or pi in the flake checkout. The agent's first message names each failed host, how fleet reached it, the error headlines, the log paths and the warnings, and points it at `report.md`. It is told to fix the cause, check the fix by evaluating or building the host's configuration, leave the hosts alone, and say which `fleet` command to run next. If you skip the offer, `fleet fix` hands over the newest run later, and `fleet fix --agent codex <run>` picks both.

Inside an Ensemblr worktree, use the run scripts in [.ensemblr/settings.toml](.ensemblr/settings.toml) instead. They target the worktree's flake (`.#<Host>`) and leave staging and committing to you. PiHome has `rebuild-pihome` and `update-pihome` like the other hosts, plus `eval-pihome`, `build-pihome-image` and `test-adguard-cli`; `test-fleet` runs fleet's tests. `rebuild-all` and `update-all` switch one host at a time, so PiHome never restarts DNS while another host builds. They run ShackStack, BigMac and MacFlurry last with `scripts/switch-host.sh <Host> --if-online`, which makes the same 5-second check and skips a host that doesn't answer instead of failing the run. Evaluation and `nix flake check --no-build` passed. The initial ARM image was built and booted, and subsequent system updates were built and verified on the Pi; see [hosts/pihome/INSTALL.md](hosts/pihome/INSTALL.md) for repeat spare-card installations and rollback.

When deploying from a machine that is not managed by this flake, the helper scripts
and `nixos-rebuild` may not exist on `$PATH`. Use the full command from a checkout
of this repo:

```sh
nix run nixpkgs#nixos-rebuild -- switch --flake .#BigTasty --target-host psoldunov@bigtasty --build-host psoldunov@bigtasty --sudo --show-trace
```

Use `dry-activate` instead of `switch` for a remote activation preview.

### Bootstrapping a Mac

The first switch can't use `rebuild_system`, because the Mac has no nix-darwin yet. [scripts/bootstrap-mac.sh](scripts/bootstrap-mac.sh) does it from Whopper:

1. On the Mac: `sudo /nix/nix-installer uninstall` (removes Determinate Nix, leaves Homebrew alone).
2. On the Mac: install upstream Nix, `sh <(curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install)`.
3. On Whopper: `scripts/bootstrap-mac.sh <Host>`, for example `scripts/bootstrap-mac.sh MacFlurry` (or the `bootstrap-macflurry` run script).

The script reaches the Mac as `<host>.local` with your usual keys, because the Mac only accepts its sudo key after this switch. It appends the sops age identity to the Mac's `keys.txt` and copies the flake over. It backs up every file the switch replaces to `~/pre-nix-backup-<date>.tar.gz`, moves `~/.claude/settings.json` aside, then builds and switches. The switch runs the Homebrew cleanup too, so it uninstalls every formula and cask the two lists don't name. Read them against the Mac before step 3. After that, clone the repo to `~/.nixfiles` on the Mac and use `rebuild_system` from any workstation.

### Silent remote sudo

`rebuild_system BigTasty` runs without prompting because of the four settings below. BigKing has the same ones (its `bigking` host block, [networking.nix](hosts/bigking/modules/networking.nix), and the baseline's authorized keys).

1. The `bigtasty` host block in [modules/home/workstation/ssh.nix](modules/home/workstation/ssh.nix) (Whopper and the Macs): `ForwardAgent = true`.
2. BigTasty's [networking.nix](hosts/bigtasty/modules/networking.nix) enables `security.pam.sshAgentAuth` and adds `security.pam.services.sudo.sshAgentAuth = true`.
3. BigTasty sudo: `Defaults env_keep += "SSH_AUTH_SOCK"`.
4. The forwarded agent's key matches `/etc/ssh/authorized_keys.d/psoldunov` declared in [users.nix](hosts/bigtasty/modules/users.nix).

Bootstrap: if the very first deploy needs a sudo password (no NOPASSWD yet on a fresh box), drop `%wheel ALL=(ALL) NOPASSWD: ALL` into `/etc/sudoers.d/99-bootstrap` once, deploy, then remove.

Whopper and the two Macs work the same way in every direction, with one difference: each one's sudo accepts only its own dedicated key (`sudo-whopper`, `sudo-bigmac`, `sudo-macflurry` in [lib/ssh-keys.nix](lib/ssh-keys.nix)), never the GitHub key. The `whopper`, `bigmac` and `macflurry` host blocks log in with that key, so `AddKeysToAgent` puts it in the connecting machine's agent and `ForwardAgent` hands it over. A machine never loads its own sudo key, so sudo at the machine itself still asks for the YubiKey (Whopper) or Touch ID (the Macs).

- Whopper: `security.pam.sshAgentAuth` with `/etc/ssh/sudo_authorized_keys`, in [security.nix](hosts/whopper/modules/security.nix).
- The Macs: nixpkgs builds `pam_ssh_agent_auth` for Linux only, so [overlays.nix](modules/darwin/overlays.nix) builds it for macOS. [system.nix](modules/darwin/system.nix) picks the host's key by its lower-cased name, puts the module ahead of Touch ID in `/etc/pam.d/sudo_local` and installs `/etc/ssh/sudo_authorized_keys` as a real root-owned file, since the module rejects key files under `/nix/store`.

## Secrets

- **Backend**: sops-nix + age. Primary recipient declared in [.sops.yaml](.sops.yaml).
- **Files**: `secrets/whopper.yaml`, `secrets/bigtasty.yaml`, `secrets/shared.yaml`. Each host pins its own `sops.defaultSopsFile` (`hosts/<host>/modules/sops.nix` + its home module). Entries more than one host needs point at `shared.yaml` with a per-secret `sopsFile`. The Macs have no file of their own and read `shared.yaml`.
- **Age key path on each host**: `~/.config/sops/age/keys.txt`. It must hold the primary identity; `scripts/bootstrap-mac.sh` adds it on a Mac.

Notable secrets:

| Secret | Host | Consumer |
|---|---|---|
| `STEAM_API_KEY`, `STEAMGRIDDB_API_KEY` | Whopper system | `programs.steam.presence` |
| `SYNCTHING_GUI_PASSWORD` | both (system, `shared.yaml`) | `services.syncthing.guiPasswordFile` |
| `WIFI_PASSWORD` | BigTasty (system, `shared.yaml`) | wpa_supplicant `secretsFile`, rendered by a sops template (only while `networking.wireless` is enabled) |
| `SHELL_SECRETS` | Whopper + the Macs (user, `shared.yaml`); BigTasty has its own | fish/zsh/bash init from shared `sops.nix`; shell-only env exports |
| `SSH_KEY_GITHUB`, `SSH_KEY_ID_ED25519`, `SSH_KEY_ID_RSA`, `SSH_KEY_AGENCY_VPS`, `SSH_KEY_FLYWHEEL`, `SSH_KEY_SECRETS`, `SSH_KEY_GIT_SK`, `SSH_KEY_SUDO_*` | Whopper + the Macs (user, `shared.yaml`) | linked to `~/.ssh/<name>` by [workstation/ssh.nix](modules/home/workstation/ssh.nix); public halves in [lib/ssh-keys.nix](lib/ssh-keys.nix) |
| `NIX_ACCESS_TOKENS` | Whopper + the Macs (system, `shared.yaml`) | GitHub token for the private flake inputs, included into nix.conf |
| `CLAUDE_SANITY_MCP_BEARER`, `N8N_ACCESS_TOKEN`, `NOCODB_API_KEY`, `PAPERLESS_API_KEY`, `SEARXNG_URL` | Whopper, BigTasty + the Macs (user, `shared.yaml`) | Claude Code MCP servers ([mcp.nix](modules/home/programs/claude-code/mcp.nix)) |
| `SPOTIFYD_PASSWORD` | Whopper (user) | spotifyd `password_cmd` |
| `CFD_MAIN_TUNNEL`, `CFDYNDNS_TOKEN`, `CF_DNS_CREDS` | BigTasty | cloudflared, cloudflare-dyndns, ACME DNS-01 |
| `SEARXNG_ENV`, `SEARXNG_HTPASSWD` | BigTasty | SearXNG's `secret_key`; the apr1-hashed login nginx checks, whose password is inside `SEARXNG_URL` |
| `SLSKD_ENV`, `HOMARR_SETTINGS`, `IMMICH_SETTINGS`, ... | BigTasty | `virtualisation.oci-containers.containers.*.environmentFiles` |

### Editing

```fish
SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt sops edit secrets/whopper.yaml
SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt sops edit secrets/bigtasty.yaml
SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt sops edit secrets/shared.yaml
```

On Whopper and the Macs, `sops-code <file>` opens the same editor session in VS Code.

## Inspect

```fish
nix flake check --no-build  # evaluate without running the test derivations
nix flake check             # build and run the registered safety checks
nix eval .#nixosConfigurations.Whopper.config.system.build.toplevel.drvPath
nix eval .#nixosConfigurations.BigTasty.config.system.build.toplevel.drvPath
nix eval .#darwinConfigurations.BigMac.system.drvPath     # evaluates on Linux too; building needs the Mac
nix eval .#darwinConfigurations.MacFlurry.system.drvPath
nixos-rebuild dry-activate --flake .#BigTasty --target-host psoldunov@bigtasty --sudo
```

## Conventions

- **`/modules` is shared-only.** Anything host-specific lives under `hosts/<host>/`. Shared modules hold the host-agnostic baseline; hosts append to lists and attrsets rather than redefine them.
- **Host roles.** `hostConfig.role` is passed through `specialArgs` for shared shell settings. Each host's modules select its services explicitly.
- **Scripts on `$PATH`.** Everything in `modules/home/workstation/scripts.nix` and `hosts/whopper/home/scripts/` lands in `home.packages`, so other modules and shortcuts call scripts by bare name, not by Nix store path.
- **Closure isolation.** Shared modules that pull desktop-heavy deps (ghostty, thunderbird, prisma-engines) must gate them behind `lib.optionalAttrs (hostConfig.role == "desktop")` — see [modules/home/shell/shell.nix](modules/home/shell/shell.nix) for the pattern.
- **Flake visibility.** `nix flake` only sees git-tracked files. `git add` new files before `nixos-rebuild build`.
- **Formatting**: alejandra, exposed as the flake formatter. `nix fmt -- flake.nix lib hosts modules overlays packages`.

## Troubleshooting

| Symptom | Cause |
|---|---|
| `path 'X' does not exist` during eval | New file not `git add`ed |
| Sudo password prompted on remote deploy | `pam_ssh_agent_auth` not yet active (first deploy on a fresh box); use bootstrap sudoers.d |
| `error: cannot add path ... because it lacks a signature by a trusted key` | Target host's `nix.settings.trusted-users` doesn't include `psoldunov`, so it refuses the unsigned paths Whopper built. Add it, or pass `--build-host <target>` so the target builds them itself |
| Docker container activation fails on first switch | `systemd.services.docker-networks` is After=docker.service — if docker.service stopped during activation, networks aren't there yet; retry deploy |
| Home-manager activation fails with "would be clobbered" | A desktop app rewrote an HM-owned file; `overwriteBackup = true` in `flake.nix` should handle it, else remove the stale `<file>.hm-backup` |
| Stale `home-manager` generation | `systemctl status home-manager-psoldunov && journalctl -u home-manager-psoldunov -b` |

## Upstream workarounds

Temporary fixes for nixpkgs breakage, added with the 2026-10-20 and 2026-11-07 updates. Each file marks its fix with a `shortcut:` comment, so `rg 'shortcut:'` lists them. Once the upstream fix has landed and a `nix flake update` has pulled it in, delete the workaround and run its check. If the check builds, the workaround isn't needed any more.

| Workaround | Where | Why | Remove when | Check |
|---|---|---|---|---|
| Missing kernel module certificates are skipped | [overlays/aggregate-modules.nix](overlays/aggregate-modules.nix), every NixOS host | Since [nixpkgs#571181](https://github.com/NixOS/nixpkgs/pull/571181), `aggregateModules` expects a `.ko.cer` next to every external kernel module. asustor-platform-driver (BigKing), ddcci-driver and xpad-noone (Whopper) copy their `.ko` files by hand and ship none, so the module bundle fails to build. If the aggregator code changes upstream, evaluation stops with an error naming this file | [nixpkgs#575192](https://github.com/NixOS/nixpkgs/issues/575192) is fixed, or all three packages install through kbuild's `modules_install` | `nix build .#nixosConfigurations.Whopper.config.system.modulesTree`, then the same for BigKing |
| v4l2loopback installs with `DEPMOD=true` | [hosts/whopper/modules/boot.nix](hosts/whopper/modules/boot.nix) | The package ships depmod's `modules.*` index files, which collide with the kernel's in the module bundle | [nixpkgs#575861](https://github.com/NixOS/nixpkgs/pull/575861) is merged | `nix build .#nixosConfigurations.Whopper.config.system.modulesTree` |
| Ghostty's user service runs as `Type=notify` | [modules/home/workstation/ghostty.nix](modules/home/workstation/ghostty.nix), Whopper and ShackStack | systemd 262 refuses to start a `Type=notify-reload` unit if the process reports ready before it has a handler for the reload signal. Ghostty 1.3.1 sometimes does, so roughly every other launch from Meta+Return or the app menu fails with "Remote peer disconnected". `ExecReload` sends SIGUSR2 itself, so the config still reloads on rebuild | A Ghostty release with [ghostty-org/ghostty#14399](https://github.com/ghostty-org/ghostty/pull/14399) reaches nixpkgs | With every Ghostty window closed, start and stop `app-com.mitchellh.ghostty.service` ten times with `systemctl --user`. `journalctl --user` should show no `lacks handler for reload signal` |
| Concierge, Ensemblr, the Sync server and Clokkr build with their bundled libraries | [concierge.nix](hosts/whopper/home/programs/concierge.nix), [ensemblr.nix](hosts/whopper/home/programs/ensemblr.nix) and [clokkr.nix](hosts/whopper/home/programs/clokkr.nix) on Whopper, [concierge-server.nix](hosts/bigtasty/modules/services/concierge-server.nix) on BigTasty | Since [nixpkgs#537108](https://github.com/NixOS/nixpkgs/pull/537108), the cargo setup hook makes rusqlite link a system SQLite and points `JEMALLOC_OVERRIDE` at a system jemalloc. These packages bundle SQLite and build jemalloc themselves, so linking fails. Each one is built with `dontCargoUseSystemLibs = true`, which turns the hook off | ensemblr-hq/ensemblr and psoldunov/clokkr set `dontCargoUseSystemLibs` in their own packages | `nix build .#nixosConfigurations.Whopper.config.system.build.toplevel`, then the same for BigTasty |
| Notion's node_modules hash is pinned here | [hosts/whopper/home/programs/notion.nix](hosts/whopper/home/programs/notion.nix), Whopper | The notion flake follows this repo's nixpkgs, which moved bun from 1.4.2 to 1.4.4. The node_modules that bun 1.4.4 installs no longer match the hash in psoldunov/notion, so the fixed-output build fails. The override swaps in the new hash, and only while notion still carries the old one. Once notion changes it, evaluation warns that the override can go | psoldunov/notion updates its x86_64-linux node_modules hash | `nix build .#nixosConfigurations.Whopper.config.system.build.toplevel` |

## History

The repo started as a single-host Whopper monolith (`modules/nixos/configuration.nix` ~1000 lines + `home-manager/home.nix` ~445 lines), got refactored into per-concern modules, then merged with the `psoldunov/nixfiles-server` repo to become multi-host. BigTasty's old 700-line `configuration.nix` was decomposed into focused modules under `hosts/bigtasty/modules/` during the merge. The settings both hosts duplicated were later pulled into the shared `modules/nixos/` baseline, and Whopper moved from Hyprland to KDE Plasma 6.
