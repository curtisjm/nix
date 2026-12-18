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
    home-manager.users.curtis.fleet.agents.mcp.groups = [
      "shared"
      "work"
    ];
    networking.hostName = "office-server";
    imports = [
      inputs.disko.nixosModules.disko
      ./_hardware/configuration.nix
      ./_hardware/disko.nix
    ];
  };
}
