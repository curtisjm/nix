{
  flake.modules.nixos.storage-monitoring =
    { pkgs, ... }:
    {
      systemd.services.storage-pressure = {
        description = "Report low space or inode availability to the journal";
        serviceConfig.Type = "oneshot";
        path = [
          pkgs.coreutils
          pkgs.gawk
        ];
        script = ''
          set -o pipefail
          export LC_ALL=C
          df -B1 --output=target,avail,pcent,iavail,ipcent \
            / /home /nix /persist /var/log /tmp /var/tmp /scratch |
          awk 'NR > 1 {
            print $1, $2 " bytes free,", $4 " inodes free"
            if ($3 + 0 >= 90) print "<4>Low free space on " $1 " (" $3 " used)"
            if ($5 + 0 >= 90) print "<4>Low free inodes on " $1 " (" $5 " used)"
          }'
        '';
      };
      systemd.timers.storage-pressure = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "5min";
          OnUnitActiveSec = "15min";
        };
      };
    };
}
