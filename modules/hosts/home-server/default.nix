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
    home-manager.users.curtis.fleet.agents.mcp.groups = [
      "shared"
      "personal"
    ];
    networking.hostName = "home-server";
    imports = [
      inputs.disko.nixosModules.disko
      ./_hardware/configuration.nix
      ./_hardware/disko.nix
    ];
  };
}
