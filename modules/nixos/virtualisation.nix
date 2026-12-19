# Container + VM baseline. Watchtower is the only OCI container shared
# by every host; everything else (portainer agent, transmission, slskd,
# immich, …) lives in the host's virtualisation module and merges into
# `oci-containers.containers` by key. The daily image prune is shared too.
{
  config,
  lib,
  ...
}: {
  virtualisation = {
    docker.enable = true;
    docker.enableOnBoot = true;
    libvirtd.enable = true;
    containerd.enable = true;
  };

  virtualisation.oci-containers = {
    backend = "docker";
    containers.watchtower = {
      image = "nickfedor/watchtower:latest";
      volumes = [
        "/var/run/docker.sock:/var/run/docker.sock"
      ];
      environment = {
        TZ = "Asia/Nicosia";
        WATCHTOWER_SCHEDULE = "0 0 4 * * *";
        WATCHTOWER_CLEANUP = "true";
      };
    };
  };

  # Watchtower updates a container by stopping it and starting a replacement.
  # An app that exits 0 on SIGTERM (Infisical) ends its unit cleanly, so the
  # nixpkgs default Restart=on-failure left it dead, and the unit's
  # ExecStopPost `docker rm -f` removed watchtower's replacement too. With
  # Restart=always the unit comes straight back on the freshly pulled image.
  systemd.services =
    lib.mapAttrs' (_: c: lib.nameValuePair c.serviceName {serviceConfig.Restart = lib.mkForce "always";})
    config.virtualisation.oci-containers.containers
    // {
      # A systemd bump changes machined's unit, and switch-to-configuration
      # then stops machined and its socket and starts only the socket. If
      # libvirtd starts first, it pulls machined in and the socket refuses to
      # listen ("Socket service systemd-machined.service already active"), so
      # the switch exits 4 (BigKing, 2026-12-19). Restarting machined in place
      # leaves the socket alone, as nixpkgs does for journald.
      systemd-machined.stopIfChanged = false;

      # Watchtower's cleanup only drops the image it just replaced. Images left
      # behind any other way (a container dropped from the config, a pinned tag
      # bumped) pile up, so prune every image no container uses once a day, an
      # hour after watchtower runs; Persistent catches up a run missed while the
      # machine was off. Images only: `virtualisation.docker.autoPrune` runs
      # `docker system prune`, which also removes unused networks and would
      # delete BigTasty's immich-network & co. from under a container that is
      # down at the time. `until=24h` spares an image pulled moments ago.
      docker-image-prune = {
        description = "Prune unused docker images";
        after = ["docker.service"];
        requires = ["docker.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${config.virtualisation.docker.package}/bin/docker image prune --all --force --filter until=24h";
        };
      };
    };

  systemd.timers.docker-image-prune = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "*-*-* 05:00:00";
      Persistent = true;
    };
  };
}
