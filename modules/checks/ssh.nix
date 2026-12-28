{ self, lib, ... }:
let
  hosts = self.nixosConfigurations // self.darwinConfigurations;

  syntheticEd25519PublicKey =
    letter: "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI" + lib.concatStrings (lib.replicate 43 letter);
  keys = {
    thinkpad = syntheticEd25519PublicKey "A";
    mbp = syntheticEd25519PublicKey "B";
    office-server = syntheticEd25519PublicKey "C";
    home-server = syntheticEd25519PublicKey "D";
  };
  fixture =
    host: publicKeys: extra:
    (host.extendModules {
      modules = [
        { fleet.ssh.publicKeys = lib.mapAttrs (_: lib.mkForce) publicKeys; }
        extra
      ];
    }).config;
  empty = lib.mapAttrs (_: _: null) keys;
  valid = cfg: lib.all (a: a.assertion) cfg.assertions;
  malformed = fixture hosts.thinkpad (keys // { mbp = keys.mbp + "\n" + keys.thinkpad; }) { };
  denied = extra: !valid (fixture hosts.thinkpad keys extra);

  checkHost =
    name: host:
    let
      closed = fixture host empty { };
      cfg = fixture host keys { };
      expected = lib.concatStringsSep "\n" (builtins.attrValues (removeAttrs keys [ name ]));
      linux = name != "mbp";
      t3Ports = lib.optional (lib.elem name [
        "home-server"
        "office-server"
      ]) 3773;
      fw = cfg.networking.firewall;
      daemon = cfg.systemd.services.sshd;
      ts = cfg.systemd.services.tailscaled;
      jobs = cfg.launchd.daemons;
      etc = cfg.environment.etc;
    in
    assert valid closed && valid cfg;
    assert closed.users.users.curtis.openssh.authorizedKeys.keys == [ ];
    assert !closed.services.openssh.enable;
    assert cfg.services.tailscale.enable;
    assert lib.hasInfix "ForwardAgent no" cfg.programs.ssh.extraConfig;
    assert
      if linux then
        closed.networking.firewall.interfaces.tailscale0.allowedTCPPorts == t3Ports
        && cfg.services.openssh.enable
        && !cfg.services.openssh.generateHostKeys
        && !(cfg.systemd.services ? sshd-keygen)
        && daemon.unitConfig.AssertFileNotEmpty == "/persist/etc/ssh/ssh_host_ed25519_key"
        && builtins.elem "/persist" daemon.unitConfig.RequiresMountsFor
        && builtins.elem "firewall.service" daemon.requires
        && builtins.elem "/var/lib/tailscale" ts.unitConfig.RequiresMountsFor
        && lib.any (
          m: m.where == "/var/lib/tailscale" && m.what == "/persist/var/lib/tailscale"
        ) cfg.systemd.mounts
        && builtins.elem "--ssh=false" cfg.services.tailscale.extraSetFlags
        && fw.enable
        && fw.interfaces.tailscale0.allowedTCPPorts == [ 22 ] ++ t3Ports
        && !(builtins.elem 22 fw.allowedTCPPorts)
      else
        !(closed.launchd.daemons ? fleet-sshd || closed.launchd.daemons ? fleet-ssh-serve)
        && cfg.services.openssh.enable == false
        && lib.hasInfix "launchctl disable system/com.openssh.sshd" cfg.system.activationScripts.launchd.text
        && jobs.fleet-sshd.command == "/usr/sbin/sshd -D -e -f ${etc."ssh/fleet_sshd_config".source}"
        && lib.hasInfix "serve --tcp=22 tcp://127.0.0.1:222" jobs.fleet-ssh-serve.script
        && !(lib.hasInfix "funnel" jobs.fleet-ssh-serve.script);
    pkgs:
    let
      sshdConfig =
        if linux then
          etc."ssh/sshd_config".source
        else
          pkgs.writeText "darwin-sshd" etc."ssh/fleet_sshd_config".text;
      authorized =
        if linux then
          etc."ssh/authorized_keys.d/curtis".source
        else
          pkgs.writeText "darwin-keys" etc."ssh/nix_authorized_keys.d/curtis".text;
    in
    ''
      echo "Checking ${name}"
      test "$(cat ${authorized})" = ${lib.escapeShellArg expected}
      ssh-keygen -l -f ${authorized}
      sshd -G -T -C user=curtis -f ${sshdConfig} > policy
      require AllowUsers curtis
      require AuthenticationMethods publickey
      require PermitRootLogin no
      require PubkeyAuthentication yes
      require PasswordAuthentication no
      require KbdInteractiveAuthentication no
      require AllowAgentForwarding no
      require AllowTcpForwarding yes
      require DisableForwarding no
      require GatewayPorts no
      require PermitTTY yes
      require ForceCommand none
      grep -qi '^Subsystem sftp ' policy
      ${
        if linux then
          ''
            require AuthorizedKeysFile /etc/ssh/authorized_keys.d/%u
            require AuthorizedKeysCommand none
            require HostKey /persist/etc/ssh/ssh_host_ed25519_key
          ''
        else
          ''
            require ListenAddress 127.0.0.1:222
            require HostKey /etc/ssh/ssh_host_ed25519_key
            if grep -qi "^AuthorizedKeysFile " policy; then exit 1; fi
            require AuthorizedKeysCommand /bin/cat /etc/ssh/nix_authorized_keys.d/%u
            require AuthorizedKeysCommandUser _sshd
          ''
      }
    '';
in
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      checks.ssh =
        assert !(builtins.tryEval malformed.fleet.ssh.publicKeys.mbp).success;
        assert !valid (fixture hosts.thinkpad (keys // { mbp = keys.thinkpad; }) { });
        assert denied { networking.firewall.allowedTCPPorts = [ 22 ]; };
        assert denied {
          networking.firewall.interfaces.eth0.allowedTCPPortRanges = [
            {
              from = 20;
              to = 25;
            }
          ];
        };
        pkgs.runCommand "fleet-ssh" { nativeBuildInputs = [ pkgs.openssh.out ]; } ''
          require() {
            actual=$(grep -i "^$1 " policy || true)
            if [[ "''${actual,,}" != "''${*,,}" ]]; then
              echo "Expected $*, got $actual" >&2
              exit 1
            fi
          }
          ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: _: checkHost name hosts.${name} pkgs) keys)}
          touch "$out"
        '';
    };
}
