{ lib, ... }:
let
  keys = {
    thinkpad = null;
    mbp = null;
    office-server = null;
    home-server = null;
  };

  settings = {
    AllowUsers = [ "curtis" ];
    AuthenticationMethods = "publickey";
    PubkeyAuthentication = true;
    PasswordAuthentication = false;
    KbdInteractiveAuthentication = false;
    PermitRootLogin = "no";
    AllowAgentForwarding = false;
    AllowTcpForwarding = true;
    GatewayPorts = "no";
    PermitTTY = true;
    UsePAM = true;
  };

  enrolled = config: lib.filterAttrs (_: key: key != null) config.fleet.ssh.publicKeys;
  peerKeys =
    config: builtins.attrValues (removeAttrs (enrolled config) [ config.networking.hostName ]);

  common =
    { config, ... }:
    {
      options.fleet.ssh.publicKeys = lib.mapAttrs (
        name: default:
        lib.mkOption {
          inherit default;
          description = "Public Ed25519 client key for ${name}, without a comment.";
          type = lib.types.nullOr (
            lib.types.strMatching "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI[A-P][A-Za-z0-9+/]{42}"
          );
        }
      ) keys;

      config = {
        assertions = [
          {
            assertion =
              builtins.hasAttr config.networking.hostName keys
              && lib.allUnique (builtins.attrValues (enrolled config));
            message = "Each fleet machine needs its own SSH client key.";
          }
          {
            assertion =
              config.users.users.curtis.openssh.authorizedKeys.keys == peerKeys config
              && config.users.users.curtis.openssh.authorizedKeys.keyFiles == [ ];
            message = "Only enrolled fleet peers may SSH as curtis.";
          }
        ];
        services.tailscale.enable = true;
        users.users.curtis.openssh.authorizedKeys.keys = peerKeys config;
        programs.ssh.extraConfig = ''
          ForwardAgent no
          Host ${lib.concatStringsSep " " (builtins.attrNames keys)}
            User curtis
            IdentityFile ~/.ssh/id_ed25519
            IdentitiesOnly yes
          Host *
        '';
      };
    };
in
{
  flake.modules.nixos.ssh =
    { config, ... }:
    let
      enabled = peerKeys config != [ ];
      hostKey = "/persist/etc/ssh/ssh_host_ed25519_key";
      firewall = config.networking.firewall;
      ssh = config.services.openssh;
      opensSSH =
        rule:
        builtins.elem 22 rule.allowedTCPPorts
        || lib.any (range: range.from <= 22 && range.to >= 22) rule.allowedTCPPortRanges;
    in
    {
      imports = [ common ];
      environment.persistence."/persist".directories = [
        {
          directory = "/var/lib/tailscale";
          mode = "0700";
        }
      ];
      systemd.services.tailscaled.unitConfig = {
        RequiresMountsFor = [
          "/persist"
          "/var/lib/tailscale"
        ];
        AssertPathIsMountPoint = [
          "/persist"
          "/var/lib/tailscale"
        ];
      };
      services.tailscale.extraSetFlags = [
        "--ssh=false"
        "--shields-up=false"
      ];
      networking.firewall = {
        enable = true;
        interfaces.tailscale0.allowedTCPPorts = lib.optional enabled 22;
      };
      assertions = [
        {
          assertion =
            ssh.ports == [ 22 ]
            && config.services.tailscale.interfaceName == "tailscale0"
            && firewall.enable
            && firewall.trustedInterfaces == [ "lo" ]
            && !opensSSH firewall
            && lib.all (rule: !opensSSH rule) (
              builtins.attrValues (removeAttrs firewall.interfaces [ "tailscale0" ])
            );
          message = "Allow SSH only on tailscale0.";
        }
        {
          assertion =
            !enabled
            || (
              ssh.authorizedKeysFiles == [ "/etc/ssh/authorized_keys.d/%u" ]
              && ssh.authorizedKeysCommand == "none"
              && !ssh.startWhenNeeded
              && map (k: k.path) ssh.hostKeys == [ hostKey ]
            );
          message = "Use only the fleet keys and the persistent host identity with sshd.service.";
        }
      ];
      services.openssh = {
        enable = enabled;
        inherit settings;
        openFirewall = false;
        authorizedKeysInHomedir = false;
        generateHostKeys = false;
        hostKeys = [
          {
            type = "ed25519";
            path = hostKey;
          }
        ];
      };
      systemd.services.sshd = lib.mkIf enabled {
        requires = [ "firewall.service" ];
        after = [ "firewall.service" ];
        unitConfig = {
          RequiresMountsFor = [ "/persist" ];
          AssertPathIsMountPoint = "/persist";
          AssertFileNotEmpty = hostKey;
        };
      };
    };

  flake.modules.darwin.ssh =
    { config, ... }:
    let
      enabled = peerKeys config != [ ];
      hostKey = "/etc/ssh/ssh_host_ed25519_key";
      sshd = config.environment.etc."ssh/fleet_sshd_config";
      tailscale = lib.getExe config.services.tailscale.package;
      value = v: if builtins.isBool v then lib.boolToYesNo v else toString v;
    in
    {
      imports = [ common ];

      # Apple's Remote Login owns a launchd socket independent of ListenAddress.
      services.openssh = {
        enable = false;
        hostKeys = lib.optional enabled {
          type = "ed25519";
          path = hostKey;
        };
      };
      environment.etc."ssh/fleet_sshd_config" = lib.mkIf enabled {
        text = ''
          ListenAddress 127.0.0.1:222
          HostKey ${hostKey}
          AuthorizedKeysFile none
          AuthorizedKeysCommand /bin/cat /etc/ssh/nix_authorized_keys.d/%u
          AuthorizedKeysCommandUser _sshd
          Subsystem sftp internal-sftp
          ${lib.concatStringsSep "\n" (lib.mapAttrsToList (k: v: "${k} ${value v}") settings)}
        '';
      };
      launchd.daemons = lib.mkIf enabled {
        fleet-sshd = {
          command = "/usr/sbin/sshd -D -e -f ${sshd.source}";
          serviceConfig.KeepAlive = true;
        };
        # Foreground Serve owns just TCP 22 for the lifetime of this job.
        fleet-ssh-serve = {
          script = ''
            set -eu
            ${tailscale} set --ssh=false --shields-up=false
            exec ${tailscale} serve --tcp=22 tcp://127.0.0.1:222
          '';
          serviceConfig.KeepAlive = true;
        };
      };
    };
}
