{
  flake.modules.nixos.root-rotation =
    {
      config,
      pkgs,
      utils,
      ...
    }:
    let
      device = config.fileSystems."/".device;
      deviceUnit = "${utils.escapeSystemdPath device}.device";
      withTopLevel = action: ''
        set -euo pipefail
        top="$RUNTIME_DIRECTORY/top"
        mkdir -p "$top"
        mount -t btrfs -o subvolid=5,compress=zstd ${device} "$top"
        trap 'umount "$top"' EXIT
        ${action}
      '';
      serviceConfig = {
        Type = "oneshot";
        RuntimeDirectoryMode = "0700";
        PrivateMounts = true;
      };
    in
    {
      boot.initrd.systemd.services.rotate-root = {
        description = "Retire the previous ThinkPad root before mounting /sysroot";
        unitConfig.DefaultDependencies = false;
        requiredBy = [ "sysroot.mount" ];
        before = [ "sysroot.mount" ];
        requires = [ deviceUnit ];
        after = [
          deviceUnit
          "systemd-hibernate-resume.service"
          "local-fs-pre.target"
        ];
        serviceConfig = serviceConfig // {
          RuntimeDirectory = "rotate-root";
          RemainAfterExit = true;
        };
        script = withTopLevel (builtins.readFile ./_lib/rotate-root.sh);
      };

      systemd.services.prune-roots = {
        description = "Remove Btrfs roots retired at least 30 days ago";
        path = [
          pkgs.btrfs-progs
          pkgs.util-linux
          pkgs.coreutils
        ];
        serviceConfig = serviceConfig // {
          RuntimeDirectory = "prune-roots";
        };
        script = withTopLevel (builtins.readFile ./_lib/prune-roots.sh);
      };
      systemd.timers.prune-roots = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "daily";
          # A clean root also resets systemd's last-run timestamp.
          OnBootSec = "5min";
        };
      };
    };
}
