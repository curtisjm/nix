{
  inputs,
  self,
  lib,
  ...
}:
let
  inherit (self.modules) nixos;
  thinkpad = self.nixosConfigurations.thinkpad.config;
  installer = thinkpad.system.build.installBootLoader;
  subvol = name: {
    device = "/dev/vda";
    fsType = "btrfs";
    options = [
      "subvol=${name}"
      "compress=zstd"
    ];
    neededForBoot = true;
  };
in
{
  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == "x86_64-linux") {
      checks.storage = pkgs.testers.runNixOSTest {
        name = "storage-rotation";
        requiredFeatures.kvm = false;
        nodes.machine = { pkgs, ... }: {
          imports = [
            inputs.impermanence.nixosModules.impermanence
            nixos.impermanence
            nixos.root-rotation
            nixos.libvirt-credential
            nixos.secure-boot
            nixos.storage-monitoring
            nixos.temporary-storage
          ];

          virtualisation = {
            memorySize = 1536;
            additionalPaths = [ installer ];
            diskImage = null;
            useDefaultFilesystems = false;
            emptyDiskImages = [
              1024
              64
            ];
            fileSystems = {
              "/" = subvol "root";
              "/boot" = subvol "esp";
              "/home" = subvol "home";
              "/persist" = subvol "persist";
              "/nix" = subvol "nix";
              "/var/log" = subvol "logs";
              "/tmp" = subvol "tmp";
              "/var/tmp" = subvol "vartmp";
              "/scratch" = {
                device = "/dev/vdb";
                fsType = "ext4";
                neededForBoot = true;
                noCheck = true;
              };
            };
          };

          boot.initrd.systemd.services.prepare-virtual-disks = {
            unitConfig.DefaultDependencies = false;
            requires = [
              "dev-vda.device"
              "dev-vdb.device"
            ];
            after = [
              "dev-vda.device"
              "dev-vdb.device"
            ];
            before = [
              "rotate-root.service"
              "sysroot.mount"
            ];
            requiredBy = [ "sysroot.mount" ];
            serviceConfig = {
              Type = "oneshot";
              RemainAfterExit = true;
            };
            script = ''
              set -eux
              if ! btrfs inspect-internal dump-super /dev/vda >/dev/null 2>&1; then
                mkfs.btrfs /dev/vda
                mkdir -p /run/provision
                mount -t btrfs /dev/vda /run/provision
                for s in root esp home nix persist logs tmp vartmp; do
                  btrfs subvolume create /run/provision/$s
                done
                umount /run/provision
                mkfs.ext4 -N 256 /dev/vdb
              fi
            '';
          };
          environment.systemPackages = [
            pkgs.btrfs-progs
            pkgs.util-linux
            pkgs.openssl
            pkgs.sbsigntool
          ];
          system.stateVersion = "26.11";
        };
        testScript = ''
          machine.start(allow_reboot=True)
          machine.wait_for_unit("multi-user.target")
          markers = "/persist/ok /home/ok /nix/ok /var/log/ok /tmp/ok /var/tmp/ok /scratch/ok"
          machine.succeed(f"touch {markers}")
          for directory in ("/tmp", "/var/tmp"):
              machine.succeed(f"test $(stat -c %a {directory}) = 1777")
              machine.succeed(f"test $(findmnt -n -M {directory} -o FSTYPE) = btrfs")
          identity = machine.succeed("cat /etc/machine-id").strip()
          assert len(identity) == 32
          machine.succeed("systemctl start var-lib-systemd-credential.secret.mount",
                          "echo test | systemd-creds encrypt --with-key=host - /persist/test.cred")

          with subtest("tmpfiles spares the active job and reaps abandoned jobs"):
              machine.succeed("mkdir /scratch/jobs/stale; echo d /scratch/jobs 1777 root root 0 >/run/clean.conf")
              machine.succeed("with-scratch sh -ec 'echo $TMPDIR >/tmp/job; touch $TMPDIR/working; "
                              "systemd-tmpfiles --clean /run/clean.conf; test -f $TMPDIR/working'")
              machine.succeed("test ! -e $(cat /tmp/job)")
              machine.fail("with-scratch false")
              machine.succeed('test -z "$(ls -A /scratch/jobs)"')

          with subtest("the system temp pool survives both kinds of exhaustion"):
              machine.fail("dd if=/dev/zero of=/scratch/exhaust bs=1M count=80")
              machine.succeed("touch /tmp/free", "systemctl start storage-pressure",
                              "journalctl -u storage-pressure | grep 'Low free space on /scratch'")
              machine.succeed("rm /scratch/exhaust")
              machine.fail("touch /scratch/item{1..500} 2>/dev/null")
              machine.succeed("touch /tmp/still-free", "systemctl start storage-pressure",
                              "journalctl -u storage-pressure | grep 'Low free inodes on /scratch'")
              machine.succeed("rm -f /scratch/item*")

          sign = "${installer} /run/current-system"
          db = "/var/lib/sbctl/keys/db"
          verify = f"sbverify --cert {db}/db.pem /boot/EFI"
          profile = "/nix/var/nix/profiles/system"
          with subtest("missing or exposed signing keys cannot install a generation"):
              machine.succeed("test $(stat -c %u:%g:%a /var/lib/sbctl) = 0:0:700",
                              f"mkdir -p {db} /nix/var/nix/profiles",
                              f"ln -sfn /run/current-system {profile}-1-link")
              machine.fail(sign)
              machine.succeed(f"cd {db} && openssl req -x509 -newkey rsa:2048 -nodes -subj /CN=fixture "
                              "-keyout db.key -out db.pem 2>/dev/null",
                              f"chmod 644 {db}/db.key")
              machine.fail(sign)
              machine.succeed("test ! -e /boot/EFI", f"chmod 400 {db}/db.key", sign,
                              f"{verify}/BOOT/BOOTX64.EFI", f"{verify}/systemd/systemd-bootx64.efi",
                              f"{verify}/Linux/nixos-generation-1-*.efi")

          for _ in range(2):
              machine.succeed("touch /discard-me")
              machine.reboot()
              machine.wait_for_unit("multi-user.target")
              machine.succeed("test ! -e /discard-me", f"ls {markers}")
              assert identity == machine.succeed("cat /etc/machine-id").strip()
              machine.succeed("systemctl start var-lib-systemd-credential.secret.mount",
                              "systemd-creds decrypt /persist/test.cred - | grep -qx test")

          with subtest("the original key signs a second entry after root rotation"):
              machine.succeed(f"{verify}/Linux/nixos-generation-1-*.efi",
                              f"ln -sfn /run/current-system {profile}-2-link", sign,
                              f"{verify}/Linux/nixos-generation-1-*.efi",
                              f"{verify}/Linux/nixos-generation-2-*.efi")
              machine.succeed("mount -t tmpfs tmpfs /persist")
              machine.fail(sign)
              machine.succeed("umount /persist")

          with subtest("only retired subvolumes older than 30 days are pruned"):
              machine.succeed("mkdir /run/inspect; mount -o subvolid=5 /dev/vda /run/inspect")
              old = "/run/inspect/old_roots"
              machine.fail(f"ls {old}/*{db}/db.key")
              expired = f"{old}/1000000000-00000000-0000-0000-0000-000000000000"
              link = f"{old}/1000000001-00000000-0000-0000-0000-000000000000"
              machine.succeed(f"btrfs subvolume create {expired}", f"btrfs subvolume create {expired}/nested")
              machine.succeed(f"ln -s ../persist {link}", "systemctl start prune-roots")
              machine.succeed(f"test ! -d {expired}", f"test -L {link}", f"ls {markers}")
              machine.succeed(f"test $(ls {old}/*/discard-me | wc -l) = 2")
              machine.fail(f"ls {old}/*/tmp/ok")
        '';
      };
    };
}
