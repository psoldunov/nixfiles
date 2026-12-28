# MarkLayer, a webpage annotator with shared boards, at
# marklayer.theswisscheese.com, open to anyone. nginx proxies it
# (../../services-web.nix) and cloudflare-dyndns keeps its record
# (../../services-cloudflare.nix).
#
# Upstream runs it on Cloudflare Workers only and publishes no server image, so
# marklayer-image builds one from a pinned commit and ./server.mjs runs the
# worker in Miniflare, Cloudflare's local runtime. Voice-note transcripts need
# Workers AI and stay off. To update, bump `rev` and `hash`: the image tag
# follows the source and the files here, so the next switch builds and restarts.
{
  config,
  pkgs,
  ...
}: let
  url = "https://marklayer.theswisscheese.com";
  # nginx and ../../monitoring/services.nix use it too.
  port = 3011;
  dataDir = "/RAID/apps/marklayer";
  docker = "${config.virtualisation.docker.package}/bin/docker";

  src = pkgs.applyPatches {
    name = "marklayer-src";
    src = pkgs.fetchFromGitHub {
      owner = "thevrus";
      repo = "MarkLayer";
      rev = "d6bbc8b56d2a58b2177db73fadaaca4d54b900a4";
      hash = "sha256-o0GU6kI+WnUp6jaTCyeLwQL34IqXwztU0/uwpkD2HbA=";
    };
    # The proxy rewrites every script's `src`, and Turbopack (Next.js) knows its
    # chunks by that attribute: it waited forever for them, so no JavaScript ran
    # on those pages. The patch makes scripts report the `src` the site wrote.
    patches = [./turbopack.patch];
    # Upstream's origin is a constant that ends up in embed codes, the API spec
    # and page links. Its .dockerignore leaves out everything but its relay.
    postPatch = ''
      substituteInPlace packages/brand/src/index.ts \
        --replace-fail "export const ORIGIN = 'https://marklayer.app'" "export const ORIGIN = '${url}'"
      rm .dockerignore
      cp ${./Dockerfile} Dockerfile
      cp ${./server.mjs} server.mjs
    '';
  };

  tag = builtins.substring 0 12 (
    builtins.hashString "sha256" (builtins.unsafeDiscardStringContext "${src}")
  );
  repo = "localhost/marklayer";
  image = "${repo}:${tag}";
in {
  # The Resend key the other services use, under the name MarkLayer reads.
  # Sign-in links and invites go through it.
  sops.templates."marklayer-env" = {
    content = ''
      RESEND_API_KEY=${config.sops.placeholder.CONCIERGE_SMTP_PASSWORD}
    '';
    restartUnits = ["docker-marklayer.service"];
  };

  virtualisation.oci-containers.containers.marklayer = {
    inherit image;
    # No registry has this image: marklayer-image builds it.
    pull = "never";
    ports = ["127.0.0.1:${toString port}:8787"];
    volumes = ["${dataDir}:/data"];
    environment = {
      APP_ORIGIN = url;
      MAIL_FROM = "marklayer@theswisscheese.com";
    };
    environmentFiles = [config.sops.templates."marklayer-env".path];
    # Watchtower would look for this tag in a registry and find nothing.
    labels."com.centurylinklabs.watchtower.enable" = "false";
    # Strangers choose what this container fetches.
    extraOptions = [
      "--cap-drop=ALL"
      "--security-opt=no-new-privileges"
      "--memory=2g"
    ];
  };

  # 1000 is the image's `node` user. Without /RAID the container stays down
  # instead of starting an empty database on the system disk.
  systemd.tmpfiles.rules = ["d ${dataDir} 0700 1000 1000 -"];
  systemd.services.docker-marklayer.unitConfig.RequiresMountsFor = [dataDir];

  # Builds the image when its tag is missing, and drops older tags, for the
  # reasons in ../cal-diy.nix.
  systemd.services.marklayer-image = {
    description = "Build the MarkLayer image";
    after = ["docker.service" "network-online.target"];
    requires = ["docker.service"];
    wants = ["network-online.target"];
    before = ["docker-marklayer.service"];
    requiredBy = ["docker-marklayer.service"];
    serviceConfig = {
      Type = "oneshot";
      TimeoutStartSec = "1h";
    };
    script = ''
      set -euo pipefail
      if ${docker} image inspect ${image} >/dev/null 2>&1; then
        echo "${image} is already built."
      else
        ${docker} build --progress=plain --tag ${image} ${src}
      fi
      ${docker} image ls ${repo} --format '{{.Repository}}:{{.Tag}}' \
        | { grep -vxF ${image} || true; } \
        | xargs -r ${docker} image rm \
        || echo "Could not remove an old ${repo} tag; the next start retries." >&2
    '';
  };
}
