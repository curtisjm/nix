{
  imports = [ ../../../features/storage/_lib/server-mounts.nix ];
  nixpkgs.hostPlatform = "x86_64-linux";
  boot.loader.systemd-boot.enable = true;
}
