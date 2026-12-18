# Disko can evaluate the installed mounts by GPT label without forcing the
# destructive device path. Withhold that path until the inventory is complete.
{
  host,
  byId,
  sizes,
  partitions,
}:
let
  missing = builtins.filter (name: !(builtins.isInt sizes.${name} && sizes.${name} > 0)) (
    builtins.attrNames sizes
  );
  device =
    if
      byId == null
      || builtins.match "/dev/disk/by-id/[a-zA-Z0-9][a-zA-Z0-9_.:+-]*" byId == null
      || builtins.match ".*-part[0-9]+" byId != null
    then
      throw "${host}: set the verified whole disk /dev/disk/by-id/... in _hardware/disko.nix"
    else if missing != [ ] then
      throw "${host}: inventory positive GiB values for ${builtins.concatStringsSep ", " missing}"
    else
      byId;
in
{
  disk.${host} = {
    type = "disk";
    inherit device;
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          priority = 1;
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
      }
      // partitions;
    };
  };
}
