let
  disk = label: {
    device = "/dev/disk/by-label/${label}";
    fsType = "ext4";
  };
in
{
  fileSystems = {
    "/" = {
      device = "tmpfs";
      fsType = "tmpfs";
      options = [
        "mode=755"
        "size=4G"
      ];
    };
    "/boot" = {
      device = "/dev/disk/by-label/ESP";
      fsType = "vfat";
      options = [ "umask=0077" ];
    };
    "/nix" = disk "nix";
    "/home" = disk "home";
    "/persist" = (disk "persist") // {
      neededForBoot = true;
    };
    "/var/log" = disk "logs";
    "/tmp" = disk "tmp";
    "/var/tmp" = disk "vartmp";
  };
  systemd.tmpfiles.rules = [
    "z /tmp 1777 root root -"
    "z /var/tmp 1777 root root -"
  ];
}
