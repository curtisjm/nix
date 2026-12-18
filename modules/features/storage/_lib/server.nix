{
  host,
  byId,
  sizes,
}:
let
  ext4 = mountpoint: size: {
    inherit size;
    content = {
      type = "filesystem";
      format = "ext4";
      inherit mountpoint;
    };
  };
  gib = name: "${toString sizes.${name}}G";
in
{
  disko.devices =
    import ./disk.nix {
      inherit host byId sizes;
      partitions = {
        nix = ext4 "/nix" (gib "nix");
        persist = ext4 "/persist" (gib "persist");
        logs = ext4 "/var/log" (gib "logs");
        tmp = ext4 "/tmp" (gib "tmp");
        vartmp = ext4 "/var/tmp" (gib "vartmp");
        scratch = ext4 "/scratch" (gib "scratch");
        home = ext4 "/home" "100%";
      };
    }
    // {
      nodev."/" = {
        fsType = "tmpfs";
        mountOptions = [
          "mode=755"
          (if sizes.root == null then "size=4G" else "size=${gib "root"}")
        ];
      };
    };
}
