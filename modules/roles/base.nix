{ inputs, self, ... }:
let
  home = {
    useGlobalPkgs = true;
    useUserPackages = true;
  };
in
{
  flake.modules.nixos.base = {
    system.stateVersion = "26.11";
    imports = [
      self.modules.nixos.account
      self.modules.nixos.baseline
      self.modules.nixos.firewall
      inputs.home-manager.nixosModules.home-manager
      self.modules.nixos.maintenance
      self.modules.nixos.ssh
      inputs.impermanence.nixosModules.impermanence
      self.modules.nixos.impermanence
      self.modules.nixos.temporary-storage
      self.modules.nixos.storage-monitoring
    ];
    boot.loader.systemd-boot.enable = true;
    nix.settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      substituters = [ "https://cache.numtide.com" ];
      trusted-public-keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
    };
    time.timeZone = "America/Los_Angeles";
    home-manager = home // {
      users.curtis.home.stateVersion = "26.11";
    };
  };

  flake.modules.darwin.base = {
    imports = [
      inputs.home-manager.darwinModules.home-manager
      self.modules.darwin.baseline
      self.modules.darwin.maintenance
      self.modules.darwin.secrets
      self.modules.darwin.ssh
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
