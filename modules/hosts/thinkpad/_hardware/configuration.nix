{
  nixpkgs.hostPlatform = "x86_64-linux";
  boot.loader.systemd-boot.enable = true;
  fileSystems."/" = {
    device = "/dev/disk/by-label/fleet";
    fsType = "btrfs";
    options = [
      "subvol=root"
      "compress=zstd"
    ];
  };
}
