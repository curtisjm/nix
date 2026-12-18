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
      checks.containers = pkgs.testers.runNixOSTest {
        name = "containers";
        requiredFeatures.kvm = false;
        nodes.machine = {
          imports = [
            inputs.impermanence.nixosModules.impermanence
            self.modules.nixos.containers
          ];
          users.users.curtis.isNormalUser = true;
          environment.persistence."/persist".directories = [ "/var/lib/nixos" ];
          virtualisation = {
            memorySize = 1536;
            diskImage = null;
            emptyDiskImages = [ 1024 ];
            fileSystems."/persist" = {
              device = "/dev/vda";
              fsType = "ext4";
              autoFormat = true;
              neededForBoot = true;
            };
          };
          networking.firewall.allowedTCPPorts = [
            8080
            8081
            8082
          ];
          environment.etc."compose.yaml".text = ''
            services:
              web:
                image: fixture:local
                ports: ["8081:80"]
                volumes: ["data:/data"]
            volumes:
              data: {}
          '';
        };
        testScript =
          let
            image = pkgs.dockerTools.buildLayeredImage {
              name = "fixture";
              tag = "local";
              contents = [
                pkgs.pkgsStatic.busybox
                (pkgs.writeTextDir "www/index.html" "fixture")
              ];
              config.Cmd = [
                "/bin/httpd"
                "-f"
                "-h"
                "/www"
              ];
            };
          in
          ''
            def docker(args):
                return machine.succeed(f"su - curtis -c 'docker {args}'")

            compose = "compose -p test -f /etc/compose.yaml"
            machine.wait_for_unit("docker.service")
            machine.succeed(
                "ip netns add peer",
                "ip link add host type veth peer name client netns peer",
                "ip link set host up",
                "ip addr add 192.0.2.1/24 dev host",
                "ip addr add fd00::1/64 dev host nodad",
                "ip -n peer link set client up",
                "ip -n peer addr add 192.0.2.2/24 dev client",
                "ip -n peer addr add fd00::2/64 dev client nodad",
            )
            docker("load -i ${image}")
            docker("run -d --rm --name bridge -p 8080:80 -p 192.0.2.1:8082:80 -p [fd00::1]:8082:80 fixture:local")
            docker(f"{compose} up -d --pull never")

            for port in (8080, 8081):
                machine.wait_until_succeeds(f"curl -fsS http://127.0.0.1:{port}/ | grep -Fx fixture")
                listeners = machine.succeed(f"ss -H -ltn 'sport = :{port}'")
                assert [line.split()[3] for line in listeners.splitlines()] == [f"127.0.0.1:{port}"], listeners

            for address in ("192.0.2.1", "[fd00::1]"):
                peer = f"ip netns exec peer curl -gfsS --connect-timeout 3 http://{address}"
                machine.succeed(f"{peer}:8082/ | grep -Fx fixture")
                for port in (8080, 8081):
                    status, output = machine.execute(f"{peer}:{port}/")
                    assert status in (7, 28), output

            docker("stop bridge")
            docker(f"{compose} exec -T web touch /data/marker")
            docker(f"{compose} down")
            for _ in range(2):
                machine.succeed("touch /ephemeral")
                machine.shutdown()
                machine.start()
                machine.wait_for_unit("docker.service")
                machine.succeed("test ! -e /ephemeral", "mountpoint /var/lib/containerd")
                docker("run --rm --pull never -v test_data:/data fixture:local /bin/test -f /data/marker")

            docker("volume rm test_data")
            machine.succeed("systemctl stop var-lib-docker.mount")
            machine.fail("systemctl is-active docker.service")
          '';
      };
    };
}
