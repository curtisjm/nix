{ self, lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      checks.account = pkgs.testers.runNixOSTest {
        name = "account";
        requiredFeatures.kvm = false;
        node.specialArgs.fleetHostFile = "/persist/machine.yaml";
        nodes.machine = {
          imports = [ self.modules.nixos.secrets ];
          system.stateVersion = "26.11";
          users.users.curtis = {
            isNormalUser = true;
            extraGroups = [ "wheel" ];
          };
          # The test driver generates the encrypted file immediately before boot.
          sops.validateSopsFiles = false;
          virtualisation = {
            diskImage = null;
            sharedDirectories.persist = {
              source = "$SHARED_DIR/persist";
              target = "/persist";
            };
          };
          environment.systemPackages = [ (pkgs.python3.withPackages (ps: [ ps.pexpect ])) ];
          environment.etc."check-sudo.py".text = ''
            import pexpect

            sudo = pexpect.spawn("sudo", ["-p", "Password:", "id", "-u"], encoding="utf-8")
            sudo.expect_exact("Password:")
            sudo.sendline(input())
            sudo.expect(pexpect.EOF)
            sudo.close()
            assert sudo.exitstatus == 0
            assert sudo.before.strip() == "0"
          '';
        };

        testScript = ''
          import json
          import secrets
          import subprocess

          persist = machine.shared_dir / "persist"
          key = persist / "var/lib/sops-nix/key.txt"
          key.parent.mkdir(parents=True)
          keygen = "${pkgs.age}/bin/age-keygen"
          subprocess.run([keygen, "-o", key], check=True, stderr=subprocess.DEVNULL)
          recipient = subprocess.check_output([keygen, "-y", key], text=True).strip()
          secret = "curtis-password-hash"
          password = secrets.token_hex(16)
          prompt_input = machine.shared_dir / "password"
          prompt_input.touch(mode=0o600)
          prompt_input.write_text(password + "\n")
          hashed = subprocess.check_output(
              ["${pkgs.mkpasswd}/bin/mkpasswd", "-m", "yescrypt", "-s"],
              input=password + "\n", text=True,
          ).strip()
          subprocess.run(
              ["${pkgs.sops}/bin/sops", "encrypt", "--age", recipient,
               "--filename-override", "machine.json", "--output-type", "yaml", "--output", persist / "machine.yaml"],
              input=json.dumps({secret: hashed}), text=True, check=True,
          )

          machine.start(allow_reboot=True)
          for boot in range(3):
              with subtest(f"fresh interactive sudo on boot {boot + 1}"):
                  if boot:
                      machine.reboot()
                  machine.wait_for_unit("multi-user.target")
                  machine.succeed(
                      "test ! -e /discard-me",
                      f"test $(stat -Lc %u:%a /run/secrets-for-users/{secret}) = 0:400",
                  )
                  machine.fail("su - curtis -c 'sudo -n id -u'")
                  machine.succeed("su - curtis -c 'sudo -k && python3 /etc/check-sudo.py' < /tmp/shared/password")
                  if boot < 2:
                      machine.succeed("touch /discard-me", "passwd -l curtis")
        '';
      };
    };
}
