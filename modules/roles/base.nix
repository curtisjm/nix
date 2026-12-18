{ inputs, self, ... }:
let
  home = {
    useGlobalPkgs = true;
    useUserPackages = true;
  };
in
{
  flake.modules.nixos.account = {
    imports = [ self.modules.nixos.secrets ];
    users.users.curtis = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
    };
  };

  flake.modules.nixos.base = {
    system.stateVersion = "26.11";
    imports = [
      self.modules.nixos.account
      inputs.home-manager.nixosModules.home-manager
      self.modules.nixos.maintenance
      inputs.impermanence.nixosModules.impermanence
      self.modules.nixos.impermanence
      self.modules.nixos.temporary-storage
      self.modules.nixos.storage-monitoring
    ];
    boot.loader.systemd-boot.enable = true;
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    time.timeZone = "America/Los_Angeles";
    home-manager = home // {
      users.curtis.home.stateVersion = "26.11";
    };
  };

  flake.modules.darwin.base = {
    imports = [
      inputs.home-manager.darwinModules.home-manager
      self.modules.darwin.maintenance
      self.modules.darwin.secrets
    ];
    nix.enable = false;
    users.users.curtis.home = "/Users/curtis";
    system.primaryUser = "curtis";
    system.stateVersion = 6;
    home-manager = home // {
      users.curtis.home.stateVersion = "25.05";
    };
  };
}
