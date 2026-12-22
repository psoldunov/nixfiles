# Port 443 is forwarded from the WAN for Cloudflare's ranges only (UniFi
# "Reverse Proxy" port forward). Vhosts with `lanOnly` have no public DNS
# record or stay home-only on purpose; the rest are proxied by Cloudflare
# (./services-cloudflare.nix).
{config, ...}: let
  lanOnly = import ./nginx-lan-only.nix;
in {
  services.nginx = {
    enable = true;
    appendHttpConfig = ''
      proxy_cache_path /var/cache/nginx levels=1:2 keys_zone=my_cache:10m max_size=20g inactive=60m use_temp_path=off;
    '';
    virtualHosts = {
      # A request for the bare IP or a name no vhost serves gets its TLS
      # handshake refused (or, over HTTP, the connection dropped) instead of
      # whichever vhost nginx would pick first.
      "_" = {
        default = true;
        rejectSSL = true;
        locations."/".return = "444";
      };
      "sonarr.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig =
          ''
            client_max_body_size 500000M;
          ''
          + lanOnly;
        locations."/" = {
          proxyPass = "http://localhost:8989";
          proxyWebsockets = true;
        };
      };
      "lidarr.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig =
          ''
            client_max_body_size 500000M;
          ''
          + lanOnly;
        locations."/" = {
          proxyPass = "http://localhost:8686";
          proxyWebsockets = true;
        };
      };
      # Holds every indexer's credentials.
      "prowlarr.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig = lanOnly;
        locations."/" = {
          proxyPass = "http://localhost:9696";
          proxyWebsockets = true;
        };
      };
      "radarr.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig =
          ''
            client_max_body_size 500000M;
          ''
          + lanOnly;
        locations."/" = {
          proxyPass = "http://localhost:7878";
          proxyWebsockets = true;
        };
      };
      # Portainer holds the Docker socket, i.e. root on this host.
      "portainer.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig = lanOnly;
        locations."/" = {
          proxyPass = "https://localhost:9443";
          proxyWebsockets = true;
        };
      };
      "kuma.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        locations."/" = {
          proxyPass = "http://localhost:3001";
          proxyWebsockets = true;
        };
      };
      "jellyseerr.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig = lanOnly;
        locations."/" = {
          proxyPass = "http://localhost:5055";
          proxyWebsockets = true;
        };
      };
      "homarr.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig = lanOnly;
        locations."/" = {
          proxyPass = "http://localhost:7575";
          proxyWebsockets = true;
        };
      };
      # The GUI controls every synced folder.
      "syncthing.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig =
          ''
            client_max_body_size 50000M;
          ''
          + lanOnly;
        locations."/" = {
          proxyPass = "http://localhost:8384";
          proxyWebsockets = true;
        };
      };
      "jellyfin.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        locations."/" = {
          proxyPass = "http://localhost:8096";
        };
      };
      "immich.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig = ''
          client_max_body_size 50000M;
          proxy_read_timeout 600s;
          proxy_send_timeout 600s;
          send_timeout 600s;
        '';
        locations."/" = {
          proxyPass = "http://localhost:2283";
          proxyWebsockets = true;
          extraConfig = ''
            proxy_set_header Host              $host;
            proxy_set_header X-Real-IP         $remote_addr;
            proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_redirect off;
          '';
        };
      };
      "homeassistant.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        locations."/" = {
          proxyPass = "http://localhost:8123";
          proxyWebsockets = true;
        };
      };
      # Public, so people can book. 127.0.0.1: the container publishes on
      # IPv4 loopback only.
      "cal.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig = ''
          client_max_body_size 10M;
        '';
        locations."/" = {
          proxyPass = "http://127.0.0.1:3010";
          proxyWebsockets = true;
          recommendedProxySettings = true;
        };
        # The first-admin wizard: on an instance with no users, whoever submits
        # it becomes admin. cal-diy-bootstrap submits it on loopback
        # (./services/cal-diy.nix). Case-insensitive, so /Auth/Setup can't
        # get round it.
        locations."~* ^/(api/)?auth/setup" = {
          proxyPass = "http://127.0.0.1:3010";
          recommendedProxySettings = true;
          extraConfig = lanOnly;
        };
        # Static pages the Google OAuth consent screen links to. Exact
        # matches, so they win over the proxy; the URI has no extension, so
        # nginx needs the type spelled out.
        locations."= /privacy" = {
          alias = ./services/cal-diy-pages/privacy.html;
          extraConfig = "default_type text/html;";
        };
        locations."= /terms" = {
          alias = ./services/cal-diy-pages/terms.html;
          extraConfig = "default_type text/html;";
        };
      };
      # The login screen (./services/tinyauth.nix).
      "auth.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        locations."/" = {
          proxyPass = "http://127.0.0.1:3012";
          recommendedProxySettings = true;
        };
      };
      # Behind the login screen, share links included: a board loads its page
      # through /proxy, which would let strangers browse from the home IP.
      # Uploads stop at 25 MB in the app.
      "marklayer.theswisscheese.com" = {
        forceSSL = true;
        enableACME = true;
        extraConfig = ''
          client_max_body_size 30M;
        '';
        locations."/" = {
          proxyPass = "http://127.0.0.1:3011";
          proxyWebsockets = true;
          recommendedProxySettings = true;
          # Miniflare trusts these from any client. They pick another worker or
          # rewrite the URL past the block below; an empty value drops them.
          extraConfig = ''
            auth_request /_auth;
            auth_request_set $login_url $upstream_http_x_tinyauth_location;
            error_page 401 =302 $login_url;
            proxy_set_header MF-Route-Override "";
            proxy_set_header MF-Original-URL "";
            proxy_set_header MF-Proxy-Shared-Secret "";
            proxy_set_header MF-CF-Blob "";
          '';
        };
        locations."= /_auth" = {
          proxyPass = "http://127.0.0.1:3012/api/auth/nginx";
          # Not the recommended headers: Tinyauth takes the URL from
          # X-Original-URL and answers 400 when X-Forwarded-Host or
          # X-Forwarded-Uri comes with it.
          extraConfig = ''
            internal;
            proxy_pass_request_body off;
            proxy_set_header Content-Length "";
            proxy_set_header Host $host;
            proxy_set_header X-Original-URL $scheme://$host$request_uri;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Forwarded-Host "";
            proxy_set_header X-Forwarded-Uri "";
          '';
        };
        # Miniflare's development endpoints.
        locations."~* ^/(cdn-cgi|__cf_local)(/|$)".return = "404";
      };
    };
  };

  security.acme = {
    acceptTerms = true;
    defaults = {
      dnsProvider = "cloudflare";
      email = "philipp@theswisscheese.com";
      environmentFile = config.sops.secrets.CF_DNS_CREDS.path;
    };
    certs = {
      "sonarr.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "radarr.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "lidarr.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "prowlarr.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "jellyseerr.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "kuma.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "syncthing.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "homeassistant.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "jellyfin.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "immich.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "homarr.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "portainer.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
      };
      "cal.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
        # lego polls the home resolvers the moment it creates the TXT record,
        # before Cloudflare serves it, and Unbound then caches the NXDOMAIN
        # for the zone's 30-minute negative TTL, past lego's 2-minute wait.
        # Wait on Cloudflare's own nameservers instead, which are what Let's
        # Encrypt checks. Not in `defaults`: lego flags are part of each
        # cert's state hash, so that would reissue every certificate.
        extraLegoFlags = ["--dns.propagation.disable-rns"];
      };
      "marklayer.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
        # Same negative-cache race as cal's.
        extraLegoFlags = ["--dns.propagation.disable-rns"];
      };
      "auth.theswisscheese.com" = {
        webroot = null;
        dnsProvider = "cloudflare";
        # Same negative-cache race as cal's.
        extraLegoFlags = ["--dns.propagation.disable-rns"];
      };
    };
  };
}
