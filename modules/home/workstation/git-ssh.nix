# SSH to GitHub and GitLab with ~/.ssh/github, a passwordless ed25519 key
# from secrets/shared.yaml (public half in lib/ssh-keys.nix). ./ssh.nix
# imports this on the workstations, hosts/bigtasty/home/agents.nix on
# BigTasty, so all four use one key for both services.
#
# The same key is in lib/ssh-keys.nix `authorized`: every host accepts it for
# login, and BigTasty's and BigKing's sudo accept it from an agent. On
# BigTasty that lets a psoldunov process holding the key reach root there and
# on BigKing; one key everywhere was chosen over that. Loading it into an
# agent stays a workstation setting (./ssh.nix): BigTasty's agent is a
# long-lived gpg-agent, which would keep the key and could stall git on a
# passphrase prompt.
#
# accept-new records each service's host key on first contact, so a host that
# has never reached it does not stop at the yes/no prompt.
{config, ...}: {
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "github.com" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/github";
        StrictHostKeyChecking = "accept-new";
      };
      "gitlab.com" = {
        IdentityFile = "~/.ssh/github";
        PreferredAuthentications = "publickey";
        StrictHostKeyChecking = "accept-new";
      };
    };
  };

  sops.secrets.SSH_KEY_GITHUB = {
    sopsFile = ../../../secrets/shared.yaml;
    path = "${config.home.homeDirectory}/.ssh/github";
  };
}
