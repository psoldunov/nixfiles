# Concierge's Sync server. Plain HTTP on loopback; CFD_MAIN_TUNNEL exposes
# it and TLS ends at Cloudflare. The public hostname (the ingress rule and
# the proxied CNAME) lives on the Cloudflare side, not here; see the note in
# ../services-cloudflare.nix. MCP IS AVAILABLE FOR ALL CLOUDFLARE NEEDS.
{
  config,
  inputs,
  pkgs,
  ...
}: {
  imports = [inputs.ensemblr.nixosModules.concierge-server];

  # shortcut: nixpkgs#537108's cargo hook makes rusqlite link a system
  # SQLite the package doesn't have; it bundles its own. Drop once
  # ensemblr-hq/ensemblr's nix/concierge-server.nix sets dontCargoUseSystemLibs.
  services.concierge-server.package = inputs.ensemblr.packages.${pkgs.stdenv.hostPlatform.system}.concierge-server.overrideAttrs {
    dontCargoUseSystemLibs = true;
  };

  # No effect: the dashboard owns this tunnel's ingress (see the header).
  services.cloudflared.tunnels."CFD_MAIN_TUNNEL".ingress = {
    # 127.0.0.1, not localhost: the server listens on IPv4 loopback only,
    # and localhost can resolve to ::1.
    "concierge.theswisscheese.com".service = "http://127.0.0.1:8470";
  };

  services.concierge-server = {
    enable = true;
    settings = {
      listen = "127.0.0.1:8470";
      # Named in the code email.
      address = "https://concierge.theswisscheese.com";
      # cloudflared connects from loopback, which trusted_proxies trusts by
      # default, so the per-IP rate limits see the real client IP.
      accounts = {
        sign_ups = true;
        allowed_domains = ["theswisscheese.com"];
      };
      mail.smtp = {
        host = "smtp.resend.com";
        port = 2465;
        # Implicit TLS, like Vaultwarden's force_tls.
        security = "tls";
        username = "resend";
        from = "Concierge <concierge@theswisscheese.com>";
      };
    };
    # A Resend API key. systemd's LoadCredential copies it, so only root
    # needs to read the sops file.
    smtpPasswordFile = config.sops.secrets.CONCIERGE_SMTP_PASSWORD.path;
  };
}
