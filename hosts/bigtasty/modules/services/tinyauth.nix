# Tinyauth, the login screen at auth.theswisscheese.com for public apps that
# have no login of their own. An app opts in through nginx's auth_request; one
# login lasts a day across all of them. No app uses it now: MarkLayer did, and
# commit 893ca70 has its nginx wiring.
{config, ...}: {
  services.tinyauth = {
    enable = true;
    # TINYAUTH_AUTH_USERS=<name>:<bcrypt hash>, comma-separated: philipp, and
    # guest for clients. Every user gets into every app behind this screen, so
    # before adding a private one, block guest there: APPS_<app>_USERS_BLOCK.
    environmentFile = config.sops.secrets.TINYAUTH_ENV.path;
    settings = {
      APPURL = "https://auth.theswisscheese.com";
      SERVER_ADDRESS = "127.0.0.1";
      SERVER_PORT = 3012;
      AUTH_SECURECOOKIE = true;
      AUTH_TRUSTEDPROXIES = "127.0.0.1";
    };
  };
}
