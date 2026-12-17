{
  flake.modules.nixos.temporary-storage =
    { pkgs, ... }:
    {
      boot.tmp.useTmpfs = false;
      fileSystems."/tmp".neededForBoot = true;
      fileSystems."/var/tmp".neededForBoot = true;
      nix.settings.build-dir = "/nix/var/nix/builds";
      systemd.services.nix-daemon.unitConfig.RequiresMountsFor = [ "/nix/var/nix/builds" ];

      # systemd supplies 10d for /tmp and 30d for /var/tmp. Reapply sticky
      # modes to mounted filesystems and age only the scratch job directory.
      systemd.tmpfiles.rules = [
        "z /tmp 1777 root root -"
        "z /var/tmp 1777 root root -"
        "d /scratch/jobs 1777 root root 1d"
      ];

      environment.systemPackages = [
        (pkgs.writeShellApplication {
          name = "with-scratch";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.util-linux
          ];
          text = ''
            if (( $# == 0 )); then
              echo "Usage: with-scratch COMMAND [ARG...]" >&2
              exit 2
            fi
            mountpoint -q /scratch || { echo "Scratch is not mounted" >&2; exit 1; }
            job=$(mktemp -d /scratch/jobs/XXXXXX)
            trap 'rm -rf --one-file-system -- "$job"' EXIT
            # tmpfiles respects an exclusive BSD lock on a directory.
            exec 9<"$job"
            flock -x 9
            TMPDIR="$job" "$@"
          '';
        })
      ];
    };
}
