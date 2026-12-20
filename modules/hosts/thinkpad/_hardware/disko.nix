let
  sizes = {
    scratch = 64;
    swap = 64;
  };
  volume = mountpoint: {
    inherit mountpoint;
    mountOptions = [ "compress=zstd" ];
  };
in
{
  disko.devices =
    import ../../../features/storage/_lib/disk.nix {
      host = "thinkpad";
      byId = "/dev/disk/by-id/nvme-eui.002538c551b06f71";
      inherit sizes;
      partitions.encrypted = {
        size = "100%";
        content = {
          type = "luks";
          name = "cryptroot";
          settings.crypttabExtraOpts = [ "tpm2-device=auto" ];
          extraFormatArgs = [
            "--type"
            "luks2"
          ];
          content = {
            type = "lvm_pv";
            vg = "thinkpad";
          };
        };
      };
    }
    // {
      lvm_vg.thinkpad = {
        type = "lvm_vg";
        lvs = {
          swap = {
            size = "${toString sizes.swap}G";
            content = {
              type = "swap";
              priority = 10;
            };
          };
          scratch = {
            size = "${toString sizes.scratch}G";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/scratch";
            };
          };
          system = {
            size = "100%";
            content = {
              type = "btrfs";
              subvolumes = {
                root = volume "/";
                home = volume "/home";
                nix = volume "/nix";
                persist = volume "/persist";
                logs = volume "/var/log";
                tmp = volume "/tmp";
                vartmp = volume "/var/tmp";
              };
            };
          };
        };
      };
    };

  zramSwap = {
    enable = true;
    priority = 100;
  };
  boot.kernelParams = [ "nohibernate" ];
}
