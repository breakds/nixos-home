{ lib, ... }:

# Git reaches GitHub and Forgejo over SSH with one ecdsa-sha2-nistp521 key per
# device and account (T102, Break 2026-12-05). The paths are the same on every
# device; the device is in the key's comment and its title at the forge, e.g.
# github_breakds@claw, and nixos-machines data/keys/<key>_<device>.pub holds
# its public half. A device without a key for an account cannot use it.

let forgeKey = key: {
      IdentityFile = "~/.k/${key}";
      IdentitiesOnly = true;
      IdentityAgent = "none";
      # github.com and github-psynk reach the same server as the same user, so a
      # shared master connection would log in with the other account's key.
      ControlPath = "none";
    };

    # psynk-ai and break-yang repos belong to the break-yang account.
    psynkOwners = [ "psynk-ai" "break-yang" ];

in {
  programs.ssh.settings = {
    "github.com" = forgeKey "github_breakds";
    "github-psynk" = forgeKey "github_psynk" // {
      HostName = "github.com";
      HostKeyAlias = "github.com";
    };
    "git.breakds.org" = forgeKey "forgejo_breakds" // { User = "forgejo"; };
  };

  programs.git = {
    enable = true;
    settings.url = lib.listToAttrs (map (owner: {
      name = "git@github-psynk:${owner}/";
      value.insteadOf = [ "git@github.com:${owner}/" "ssh://git@github.com/${owner}/" ];
    }) psynkOwners);
  };
}
