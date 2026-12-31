{
  config,
  inputs,
  lib,
  mcpLaunchEnv,
  pkgs,
  ...
}: let
  # The npm release that matches the rea flake input's skill (settings.nix).
  reaVersion = (lib.importJSON "${inputs.rea}/package.json").version;
  # rea's bin starts with `#!/usr/bin/env node`, so node has to be on the
  # server's PATH, not only behind npx.
  reaMcp = pkgs.writeShellScript "rea-mcp" ''
    export PATH=${lib.makeBinPath [pkgs.nodejs_24]}:$PATH
    exec npx -y rea-agents@${reaVersion} mcp
  '';
in {
  # Secrets live as individual sops entries decrypted to
  # /run/user/$UID/secrets/<NAME>; their values never enter /nix/store.
  # These secrets are shared across hosts, so they're sourced from
  # secrets/shared.yaml rather than the per-host sops file.
  sops.secrets = let
    sharedFile = ../../../../secrets/shared.yaml;
  in {
    CLAUDE_SANITY_MCP_BEARER.sopsFile = sharedFile;
    CLOCKIFY_API_KEY.sopsFile = sharedFile;
    FIRECRAWL_API_KEY.sopsFile = sharedFile;
    N8N_ACCESS_TOKEN.sopsFile = sharedFile;
    NOCODB_API_KEY.sopsFile = sharedFile;
    PAPERLESS_API_KEY.sopsFile = sharedFile;
    # https://psoldunov:<password>@search.theswisscheese.com, BigTasty's SearXNG.
    SEARXNG_URL.sopsFile = sharedFile;
  };

  # Expose the Claude MCP secrets as shell env vars, for Codex and pi's HTTP
  # servers and for scripts. The MCP server declarations below reference them
  # as `${VAR}` placeholders, so no value reaches /nix/store; mcp-secrets.nix
  # reads each one at launch for Claude Code, and for every client of a stdio
  # server.
  programs.fish.shellInitLast = lib.mkAfter ''
    for pair in \
        CLAUDE_SANITY_MCP_BEARER:${config.sops.secrets.CLAUDE_SANITY_MCP_BEARER.path} \
        CLOCKIFY_API_KEY:${config.sops.secrets.CLOCKIFY_API_KEY.path} \
        FIRECRAWL_API_KEY:${config.sops.secrets.FIRECRAWL_API_KEY.path} \
        N8N_ACCESS_TOKEN:${config.sops.secrets.N8N_ACCESS_TOKEN.path} \
        NOCODB_API_KEY:${config.sops.secrets.NOCODB_API_KEY.path} \
        PAPERLESS_API_KEY:${config.sops.secrets.PAPERLESS_API_KEY.path} \
        SEARXNG_URL:${config.sops.secrets.SEARXNG_URL.path}
      set name (string split -m1 ':' $pair)[1]
      set path (string split -m1 ':' $pair)[2]
      if test -r $path
        set -gx $name (command cat $path)
      end
    end
  '';
  # zsh ties $path to $PATH, so this copy names the file variable differently.
  programs.zsh.initContent = lib.mkAfter ''
    for pair in \
        CLAUDE_SANITY_MCP_BEARER:${config.sops.secrets.CLAUDE_SANITY_MCP_BEARER.path} \
        CLOCKIFY_API_KEY:${config.sops.secrets.CLOCKIFY_API_KEY.path} \
        FIRECRAWL_API_KEY:${config.sops.secrets.FIRECRAWL_API_KEY.path} \
        N8N_ACCESS_TOKEN:${config.sops.secrets.N8N_ACCESS_TOKEN.path} \
        NOCODB_API_KEY:${config.sops.secrets.NOCODB_API_KEY.path} \
        PAPERLESS_API_KEY:${config.sops.secrets.PAPERLESS_API_KEY.path} \
        SEARXNG_URL:${config.sops.secrets.SEARXNG_URL.path}; do
      name="''${pair%%:*}"
      secret_file="''${pair#*:}"
      if [ -r "$secret_file" ]; then
        export "$name"="$(<"$secret_file")"
      fi
    done
    unset pair name secret_file
  '';
  programs.bash.bashrcExtra = lib.mkAfter ''
    for pair in \
        CLAUDE_SANITY_MCP_BEARER:${config.sops.secrets.CLAUDE_SANITY_MCP_BEARER.path} \
        CLOCKIFY_API_KEY:${config.sops.secrets.CLOCKIFY_API_KEY.path} \
        FIRECRAWL_API_KEY:${config.sops.secrets.FIRECRAWL_API_KEY.path} \
        N8N_ACCESS_TOKEN:${config.sops.secrets.N8N_ACCESS_TOKEN.path} \
        NOCODB_API_KEY:${config.sops.secrets.NOCODB_API_KEY.path} \
        PAPERLESS_API_KEY:${config.sops.secrets.PAPERLESS_API_KEY.path} \
        SEARXNG_URL:${config.sops.secrets.SEARXNG_URL.path}; do
      name="''${pair%%:*}"
      path="''${pair#*:}"
      if [ -r "$path" ]; then
        export "$name"="$(<"$path")"
      fi
    done
  '';

  programs.mcp = {
    enable = true;
    servers =
      {
        # Native HTTP rather than an `npx mcp-remote` bridge: a bridge gets
        # the expanded key in its argv, where `ps` shows it to every user.
        nocodb-the-connection = {
          url = "https://nocodb.theswisscheese.com/mcp/nc5tvdxynrmu24vo";
          headers.x-api-key = "\${NOCODB_API_KEY}";
        };

        # Clockify's hosted server; the key is a personal API key, so the
        # agent gets exactly the Clockify permissions that account has.
        clockify = {
          url = "https://api.clockify.me/mcp-server/mcp";
          headers.x-api-key = "\${CLOCKIFY_API_KEY}";
        };

        Sanity = {
          url = "https://mcp.sanity.io";
          headers.Authorization = "Bearer \${CLAUDE_SANITY_MCP_BEARER}";
        };

        n8n-mcp = {
          url = "https://n8n.theswisscheese.com/mcp-server/http";
          headers.Authorization = "Bearer \${N8N_ACCESS_TOKEN}";
        };

        # One remote Figma server per Figma account. Claude Code keeps the
        # OAuth token per server name, so each one is signed in separately
        # through /mcp. The acct query parameter only tells the URLs apart.
        figma-almost-always.url = "https://mcp.figma.com/mcp?acct=almost-always";
        figma-personal.url = "https://mcp.figma.com/mcp?acct=personal";

        # One remote Linear server per Linear workspace, signed in the same
        # way as Figma above.
        linear-swiss-cheese.url = "https://mcp.linear.app/mcp?acct=swiss-cheese";
        linear-almost-always.url = "https://mcp.linear.app/mcp?acct=almost-always";

        # Cloudflare's API server: search() and execute() over the whole
        # Cloudflare API (DNS, Zero Trust tunnels, Workers and the rest), plus
        # docs(). Sign in through /mcp; the OAuth grant picks the permissions.
        cloudflare-api.url = "https://mcp.cloudflare.com/mcp";

        # Resend's hosted server for its email API. OAuth: sign in through /mcp.
        resend.url = "https://mcp.resend.com/mcp";

        # Laravel Cloud's hosted server. OAuth (scope mcp:use): sign in through /mcp.
        laravel-cloud.url = "https://cloud.laravel.com/mcp";

        # Insane Forms (github.com/psoldunov/insane-forms). Two servers, as the
        # app keeps them apart: /mcp reaches your own Workspaces, Sites, Forms
        # and Submissions; /mcp/admin is the platform admin portal (people,
        # Workspaces, Deliveries, logs) and grants its `admin` scope only to an
        # Admin with two-factor auth on. OAuth only: sign in to each via /mcp.
        insane-forms.url = "https://app.insaneforms.com/mcp";
        insane-forms-admin.url = "https://app.insaneforms.com/mcp/admin";

        # Almost Always' Kaneo (project management). OAuth (dynamic client
        # registration, PKCE): sign in through /mcp.
        kaneo.url = "https://kaneo.almostalways.dev/api/mcp";

        # Motion's hosted server, the Motion+ one: it has everything the free
        # https://mcp.motion.dev has, so one entry is enough. The motion skill
        # (settings.nix) looks it up by this name. OAuth: sign in through /mcp
        # with the Motion+ account.
        motion.url = "https://mcp.motion.dev/plus";

        # Product Hunt's hosted server: product search, launches and ads.
        # Search works signed out; the rest is OAuth: sign in through /mcp.
        product-hunt.url = "https://mcp.producthunt.com/mcp";

        # BigTasty's SearXNG (hosts/bigtasty/modules/services/searxng.nix).
        # The Basic Auth login rides in the URL, which mcp-searxng accepts.
        searxng = mcpLaunchEnv "searxng" {
          command = lib.getExe pkgs.mcp-searxng;
          env.SEARXNG_URL = "\${SEARXNG_URL}";
        };

        Paperless = mcpLaunchEnv "Paperless" {
          command = "${pkgs.bun}/bin/bunx";
          args = [
            "-y"
            "@psoldunov/paperless-mcp@0.4.2"
          ];
          env = {
            PAPERLESS_URL = "http://10.24.24.2:28981";
            PAPERLESS_API_KEY = "\${PAPERLESS_API_KEY}";
            PAPERLESS_PUBLIC_URL = "https://paperless.theswisscheese.com";
          };
        };

        # MarkLayer boards on BigTasty
        # (hosts/bigtasty/modules/services/marklayer). Without
        # MARKLAYER_API_BASE it talks to the public marklayer.app. No login:
        # a share link is the access token.
        marklayer = {
          command = "${pkgs.bun}/bin/bunx";
          args = [
            "-y"
            "marklayer-mcp@0.9.0"
          ];
          env.MARKLAYER_API_BASE = "https://marklayer.theswisscheese.com";
        };
      }
      # REA, reverse engineering over MCP. JavaScript, Electron and .NET
      # targets need no engine; native binaries go through nixpkgs' Ghidra,
      # which rea runs headless on the JDK below. Hopper is left out: its
      # Linux installer only knows deb, rpm and Arch packages. Linux only:
      # Hydra has no current aarch64-darwin Ghidra, and building it on BigMac
      # crashes (NixOS/nixpkgs#570561).
      // lib.optionalAttrs (!pkgs.stdenv.hostPlatform.isDarwin) {
        rea = {
          command = "${reaMcp}";
          env = {
            GHIDRA_INSTALL_DIR = "${pkgs.ghidra}/lib/ghidra";
            JAVA_HOME = pkgs.jdk21.home;
          };
        };
      };
  };
}
