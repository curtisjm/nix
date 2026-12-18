{
  flake.modules.nixos.impermanence = {
    fileSystems = {
      "/persist".neededForBoot = true;
      "/home".neededForBoot = true;
      "/var/log".neededForBoot = true;
    };
    boot.initrd.systemd.services.initrd-nixos-activation.unitConfig.RequiresMountsFor = [
      "/sysroot/persist"
      "/sysroot/home"
      "/sysroot/var/log"
    ];
    environment.persistence."/persist" = {
      files = [ "/etc/machine-id" ];
      directories = [ "/var/lib/nixos" ];
    };
  };
}
