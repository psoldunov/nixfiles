{config, ...}: {
  # NOTE: CFD_MAIN_TUNNEL (c6f55ee4-168e-4343-8df7-74810ef99d5b) is remotely
  # managed. On start, cloudflared loads the ingress from the Cloudflare
  # dashboard, and that replaces the local config. The `ingress` entries the
  # service modules add below have no effect; they only record which hostname
  # goes to which port. Add or change a public hostname on the Cloudflare side
  # instead: the ingress rule goes before the http_status:404 catch-all, plus a
  # proxied CNAME to <tunnel id>.cfargotunnel.com.
  # MCP IS AVAILABLE FOR ALL CLOUDFLARE NEEDS: the cloudflare-api server
  # (modules/home/programs/claude-code/mcp.nix) reaches the whole API.
  services.cloudflared = {
    enable = true;
    tunnels = {
      "CFD_MAIN_TUNNEL" = {
        credentialsFile = config.sops.secrets.CFD_MAIN_TUNNEL.path;
        default = "http_status:404";
      };
    };
  };

  # Proxied A records for the WAN IP, which forwards 443 to nginx from
  # Cloudflare's ranges only. Syncthing, Prowlarr and Portainer were dropped
  # from this list and are LAN-only (./services-web.nix). SotF was dropped too:
  # its server is UDP-only, which the proxy cannot carry, and nginx has no
  # vhost for it. Removing a name here does not delete its record in
  # Cloudflare.
  services.cloudflare-dyndns = {
    enable = true;
    proxied = true;
    apiTokenFile = config.sops.secrets.CFDYNDNS_TOKEN.path;
    domains = [
      "kuma.theswisscheese.com"
      "jellyfin.theswisscheese.com"
      "immich.theswisscheese.com"
      "homeassistant.theswisscheese.com"
      "cal.theswisscheese.com"
      "marklayer.theswisscheese.com"
      "auth.theswisscheese.com"
    ];
  };
}
