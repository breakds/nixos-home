{ config, lib, osConfig, ... }:

let cfg = config.home.bds;
    homelabClient = osConfig.networking.hostName == "malenia";

    # Match the resolved HostName so aliases and direct connections use the same key.
    adminHosts = "10.77.1.185,malenia.local,10.77.1.131,octavian.local,www.breakds.org";
    radahnHosts = "10.77.1.35,radahn.local";
    userHosts = "claw.local,10.77.1.47,10.77.1.187,lorian.local,10.77.1.128,pyrechomper.local,10.77.1.1,100.118.233.13";

    # Preserve the pre-migration key on existing routes while each fleet migrates.
    legacyHosts = lib.unique (
      lib.mapAttrsToList (name: block: block.HostName or name) (removeAttrs baseBlocks [ "*" ])
      ++ [
        "*.psynk.ai" "50.18.110.49" "10.232.1.4"
        "share.breakds.org"
        "grapple.local" "brock.local" "10.77.1.45" "bolter.local" "10.77.1.157"
        "honeycrisp.local" "sweetango.local" "amber.local" "armlet.local" "ghostberry.local"
      ]
    );

    mkOffice = ip: {
      HostName = ip;
      Port = 22;
      ForwardAgent = true;
    };

    mkIntoOffice = ip: {
      HostName = ip;
      Port = 22;
      ProxyJump = "sisyphus";
      ForwardAgent = true;
    };

    mkIntoXixin = ip: {
      HostName = ip;
      Port = 22;
      ProxyJump = "xx-gateway";
      ForwardAgent = true;
    };

    # Universally useful ssh match blocks
    baseBlocks = {
      "*" = {
        HashKnownHosts = true;
        UserKnownHostsFile = "~/.ssh/known_hosts";
        ForwardAgent = false;  # explicitly set what default used to be
        AddKeysToAgent = "no";
        Compression = false;
        ServerAliveInterval = 0;
        ServerAliveCountMax = 3;

        # The master connection will automatically close if it has been idle for
        # more than 10 minutes.
        #
        # I want transient ssh connection for github since otherwise when I switch
        # the network github will hang there for a long period. Turning off the
        # control master can achieve this.
        ControlMaster = "auto";        
        ControlPersist = "600s";
        ControlPath = "~/.ssh/cm-%C";
      };

      "sisyphus" = {
        HostName = "161.189.132.45";
        Port = 9000;
      };

      "octavian" = {
        HostName = "10.77.1.131";
      };

      "xx-gateway" = {
        HostName = "118.116.4.4";
        Port = 9000;
        User = "wonder";
      };

      "malenia-home" = {
        HostName = "10.77.1.185";
      };

      "cradle" = {
        HostName = "10.77.1.136";
        User = "root";
      };

      "cradle-slot1" = {
        HostName = "10.231.1.2";
        User = "root";
        ProxyJump = "cradle";
      };

      "cradle-coda1" = {
        HostName = "10.231.1.3";
        User = "root";
        ProxyJump = "cradle";
      };

      "bassinet" = {
        HostName = "10.77.1.89";
        User = "root";
      };

      "bassinet-coda1" = {
        HostName = "10.231.1.3";
        User = "root";
        ProxyJump = "bassinet";
      };

      "into-malenia" = {
        HostName = "10.77.1.185";
        ProxyJump = "www.breakds.org";
      };

      "tailto-malenia" = {
        HostName = "10.77.1.185";
        ProxyJump = "100.118.233.13";  # via tailscale exit node
      };

      "into-lorian" = {
        HostName = "10.77.1.128";
        ProxyJump = "www.breakds.org";
      };

      "limbius" = {
        HostName = "10.77.1.193";
        User = "breakds";
      };

      "pilot1" = {
        HostName = "52.52.216.115";
        User = "breakds";
      };

      "cradle1" = {
        HostName = "50.18.30.229";
        User = "breakds";
      };

      "coda" = {
        HostName = "13.56.236.228";
        User = "breakds";
      };

      "cradle2" = {
        HostName = "50.18.95.228";
        User = "breakds";
      };

      "psynk-staging" = {
        HostName = "18.145.46.99";
        User = "breakds";
      };

      "psynk-staging-coda" = {
        HostName = "10.2323.1.4";
        User = "root";
        ProxyJump = "psynk-staging";
      };

      "into-pilot1" = {
        HostName = "52.52.216.115";
        ProxyJump = "www.breakds.org";
      };

      "into-cradle1" = {
        HostName = "50.18.30.229";
        ProxyJump = "www.breakds.org";
      };

      "hermes.researcher" = {
        HostName = "10.80.1.3";
        User = "hermes";
        ProxyJump = "root@10.77.1.136";
      };

      "hermes.psynker" = {
        HostName = "10.80.1.4";
        User = "hermes";
        ProxyJump = "root@10.77.1.136";
      };

      "into-bishop" = mkIntoOffice "192.168.110.124";
      "into-ares" = mkIntoOffice "192.168.110.105";
      "into-hades" = mkIntoOffice "192.168.110.104";
      "into-lothric" = mkIntoOffice "192.168.110.30";
      "into-thor" = mkIntoOffice "192.168.110.138";
      "into-datahub" = mkIntoOffice "192.168.110.223";

      "into-xx-database-1" = mkIntoXixin "192.168.120.207";
      "into-xx-monitor" = mkIntoXixin "192.168.120.179";
      "into-xx-cardinal" = mkIntoXixin "192.168.120.204";
    };

    # Location dependent entries for "chengdu"
    chengduBlocks = lib.mkIf (cfg.location == "chengdu") {
      # Specific requirement for China
      "github.com" = {
        HostName = "ssh.github.com";
        Port = 443;
      };
      "github-psynk" = {
        HostName = lib.mkForce "ssh.github.com";
        Port = 443;
      };

      "lothric" = mkOffice "192.168.110.30";
      "bishop" = mkOffice "192.168.110.124";
      "ares" = mkOffice "192.168.110.105";
      "hades" = mkOffice "192.168.110.104";
      "datahub" = mkOffice "192.168.110.223";
    };

in {
  options.home.bds = with lib; {
    location = mkOption {
      type = types.enum [ "valley" "chengdu" ];
      default = "valley";
      description = ''
        Specify the location where the machine is physically located.
        For example, ssh jump proxies may depend on this.
      '';
    };
  };

  config = {

    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      # TODO(breakds): Setup Agent Forwarding

      settings = lib.mkMerge [
        baseBlocks
        chengduBlocks
        (lib.mkIf homelabClient {
          claw.HostName = "claw.local";
          lorian.HostName = "lorian.local";
          radahn.HostName = "10.77.1.35";
          malenia.HostName = "10.77.1.185";
          pyrechomper.HostName = "10.77.1.1";

          # The public and tailnet jump addresses reach the same sshd as on the LAN.
          "www.breakds.org".HostKeyAlias = "10.77.1.131";
          "100.118.233.13".HostKeyAlias = "10.77.1.1";
          "into-lorian 10.77.1.128".HostKeyAlias = "lorian.local";
        })
        ({
          "github.com" = {
            ControlPersist = "30s";
          };
        })
      ];

      # These Match blocks run after the host aliases above, including for jump hosts.
      extraConfig = if !homelabClient then ''
        Match !host github.com,ssh.github.com,git.breakds.org
          IdentityFile ~/.ssh/breakds_malenia
      '' else ''
        Match host ${adminHosts} user breakds,root,nixbuilder
          Tag homelab
        Match host ${radahnHosts} user breakds,nixbuilder
          Tag homelab
        Match host ${userHosts} user breakds
          Tag homelab
        Match tagged homelab
          IdentityFile ~/.k/homelab_malenia_pq
          IdentitiesOnly yes
          IdentityAgent none
        Match !tagged homelab host ${lib.concatStringsSep "," legacyHosts}
          Tag legacy
          IdentityFile ~/.ssh/breakds_malenia
        Match !tagged homelab !tagged legacy
          IdentityFile none
          IdentitiesOnly yes
          IdentityAgent none
      '';
    };
  };
}
