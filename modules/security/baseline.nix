{
  flake.modules.nixos.baseline = {
    security.sudo.wheelNeedsPassword = true;
    nix.settings.sandbox = true;
    boot.kernel.sysctl."kernel.dmesg_restrict" = 1;
  };
}
