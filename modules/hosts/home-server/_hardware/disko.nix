import ../../../features/storage/_lib/server.nix {
  host = "home-server";
  byId = "/dev/disk/by-id/nvme-eui.e8238fa6bf530001001b448b48c1a9f5";
  sizes = {
    root = 4;
    nix = 128;
    persist = 80;
    logs = 8;
    tmp = 32;
    vartmp = 8;
    scratch = 64;
  };
}
