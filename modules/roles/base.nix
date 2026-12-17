{ inputs, ... }:
let
  home = {
    useGlobalPkgs = true;
    useUserPackages = true;
  };
in
{
  flake.modules.nixos.base = {
    imports = [
      inputs.home-manager.nixosModules.home-manager
      inputs.impermanence.nixosModules.impermanence
    ];
    boot.loader.systemd-boot.enable = true;
    fileSystems."/boot" = {
      device = "/dev/disk/by-label/ESP";
      fsType = "vfat";
      options = [ "umask=0077" ];
    };
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    time.timeZone = "America/Los_Angeles";
    users.users.curtis = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
    };
    home-manager = home // {
      users.curtis.home.stateVersion = "26.11";
    };
    system.stateVersion = "26.11";
  };

  flake.modules.darwin.base = {
    imports = [ inputs.home-manager.darwinModules.home-manager ];
    nix.enable = false;
    users.users.curtis.home = "/Users/curtis";
    system.primaryUser = "curtis";
    system.stateVersion = 6;
    home-manager = home // {
      users.curtis.home.stateVersion = "25.05";
    };
  };
}
