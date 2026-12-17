{ inputs, self, ... }:
let
  inherit (self.modules) nixos;
in
{
  flake.nixosConfigurations.office-server = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      nixos.base
      nixos.development
      nixos.remote-server
      nixos.office-server
    ];
  };

  flake.modules.nixos.office-server = {
    networking.hostName = "office-server";
    imports = [ ./_hardware/configuration.nix ];
  };
}
