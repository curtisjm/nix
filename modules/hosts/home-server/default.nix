{ inputs, self, ... }:
let
  inherit (self.modules) nixos;
in
{
  flake.nixosConfigurations.home-server = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      nixos.base
      nixos.development
      nixos.remote-server
      nixos.home-server
    ];
  };

  flake.modules.nixos.home-server = {
    networking.hostName = "home-server";
    imports = [ ./_hardware/configuration.nix ];
  };
}
