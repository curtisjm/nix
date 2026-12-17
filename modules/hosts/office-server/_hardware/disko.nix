import ../../../features/storage/_lib/server.nix {
  host = "office-server";
  byId = null;
  sizes = {
    root = null;
    nix = null;
    persist = null;
    logs = null;
    tmp = null;
    vartmp = null;
    scratch = null;
  };
}
// {
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_blk"
    "virtio_scsi"
    "sd_mod"
  ];
}
