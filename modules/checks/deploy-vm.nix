{
  inputs,
  self,
  lib,
  ...
}:
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      checks.deploy-vm = pkgs.testers.runNixOSTest (
        let
          deploy = inputs.deploy-rs.packages.${system}.default;
          inherit (import "${inputs.nixpkgs}/nixos/tests/ssh-keys.nix" pkgs)
            snakeOilPrivateKey
            snakeOilPublicKey
            ;
          node = self.deploy.nodes.office-server;
          policy = lib.generators.toPretty { } (removeAttrs node [ "profiles" ] // { hostname = "target"; });
          # Only the builder and its tools are seeded. The client creates each .drv at runtime.
          # Stopping the listener blocks new SSH sessions. The original activation survives to roll back.
          builder = pkgs.writeShellScript "fixture-builder" ''
            set -eu
            export PATH=${pkgs.coreutils}/bin
            if [ "$name" = broken-build ]; then
              echo "fixture build failed" >&2
              exit 1
            fi
            mkdir "$out"
            ln -s ${deploy}/bin/activate "$out/activate-rs"
            cat >"$out/deploy-rs-activate" <<SCRIPT
            #!/bin/sh
            set -eu
            test "\$(id -u)" = 0
            echo "$name" >> /run/activations
            case "$name" in
              broken-activation) exit 1 ;;
              disconnected) systemctl stop sshd.service ;;
              good) systemctl start sshd.service ;;
            esac
            SCRIPT
            chmod +x "$out/deploy-rs-activate"
          '';
          fixture = pkgs.writeText "flake.nix" ''
            {
              outputs = { self }: {
                deploy.nodes.target = ${policy} // {
                  profiles.system = {
                    user = "${node.profiles.system.user}";
                    path = builtins.derivation {
                      name = builtins.readFile ./scenario;
                      system = "${system}";
                      builder = builtins.appendContext "${builder}" { "${builder}".path = true; };
                    };
                  };
                };
              };
            }
          '';
          prompt = pkgs.writeScript "prompt" ''
            #!${(pkgs.python3.withPackages (ps: [ ps.pexpect ]))}/bin/python
            import pexpect, sys
            child = pexpect.spawn("deploy --skip-checks .#target", timeout=180)
            child.expect_exact(b"Password: ")
            child.waitnoecho()
            if sys.argv[1] == "cancel":
                child.sendcontrol("c")
            else:
                child.sendline(open("/etc/test-password", "rb").read().strip())
            child.expect(pexpect.EOF)
            child.close()
            print(child.before.decode())
            if sys.argv[1] == "cancel":
                assert child.signalstatus == 2 or child.exitstatus not in (None, 0)
            elif sys.argv[1] == "good":
                assert child.exitstatus == 0
            else:
                assert child.exitstatus not in (None, 0)
          '';
        in
        {
          name = "deploy-vm";
          requiredFeatures.kvm = false;
          defaults = {
            networking.useDHCP = false;
            nix.enable = true;
            nix.settings = {
              experimental-features = [
                "nix-command"
                "flakes"
              ];
              trusted-users = lib.mkForce [ "root" ];
              substituters = lib.mkForce [ ];
            };
            virtualisation = {
              writableStore = true;
              additionalPaths = [ builder ];
              memorySize = 1536;
            };
            users.users.curtis = {
              isNormalUser = true;
              extraGroups = [ "wheel" ];
            };
            environment.etc."test-password".text = builtins.hashString "sha256" snakeOilPublicKey;
            system.stateVersion = "26.11";
          };
          nodes.client = {
            environment = {
              systemPackages = [ deploy ];
              etc."fixture.nix".source = fixture;
              etc."prompt".source = prompt;
            };
          };
          nodes.target = {
            services.openssh = {
              enable = true;
              hostKeys = [
                {
                  type = "ed25519";
                  path = "/etc/ssh/ssh_host_ed25519_key";
                }
              ];
              settings = {
                PermitRootLogin = "no";
                PasswordAuthentication = false;
                KbdInteractiveAuthentication = false;
              };
            };
            users.users.curtis.openssh.authorizedKeys.keys = [ snakeOilPublicKey ];
            security.sudo.wheelNeedsPassword = true;
          };
          testScript = ''
            start_all()
            target.wait_for_unit("sshd.service")
            client.wait_for_unit("multi-user.target")
            target.succeed('echo "curtis:$(cat /etc/test-password)" | chpasswd')
            client.succeed("su - curtis -c 'install -Dm600 ${snakeOilPrivateKey} ~/.ssh/id_ecdsa'")

            def run(command: str) -> str:
                return client.succeed(f"su - curtis -c 'cd ~/test && {command}'").strip()

            client.succeed("su - curtis -c 'mkdir test && cp /etc/fixture.nix test/flake.nix'")
            run("ssh -o StrictHostKeyChecking=accept-new target true")
            target.fail("su - curtis -c 'sudo -kn true'")
            target.succeed("su - curtis -c 'nix store info --json' | grep -E '\"trusted\": *false'")
            profile = "/nix/var/nix/profiles/system"
            path = ".#deploy.nodes.target.profiles.system.path"

            def exercise(scenario: str) -> None:
                print(run(f"printf {scenario} > scenario && /etc/prompt {scenario}"))

            with subtest("cancel at the interactive password prompt"):
                exercise("cancel")
                cancelled = run(f"nix eval --raw {path}.drvPath")
                target.fail(f"nix path-info {cancelled}", "test -e /run/activations")

            with subtest("derivation crosses SSH and only the target builds it"):
                run("printf good > scenario")
                drv = run(f"nix eval --raw {path}.drvPath")
                out = run(f"nix eval --raw {path}.outPath")
                target.fail(f"nix path-info {drv}")
                exercise("good")
                target.succeed(f"nix path-info {drv} {out}", f"test $(readlink -f {profile}) = {out}")
                client.fail(f"nix path-info {out}")
                target.succeed("grep -Fx good /run/activations")

            for scenario in ("broken-build", "broken-activation", "disconnected"):
                with subtest(scenario):
                    exercise(scenario)
                    if scenario == "broken-build":
                        failed = run(f"nix eval --raw {path}.drvPath")
                        target.succeed(f"nix log {failed} | grep -F 'fixture build failed'")
                    else:
                        target.succeed(f"grep -Fx {scenario} /run/activations")
                    target.wait_until_succeeds(f"test $(readlink -f {profile}) = {out} && test $(tail -1 /run/activations) = good")
                    run("ssh -o BatchMode=yes target true")
          '';
        }
      );
    };
}
