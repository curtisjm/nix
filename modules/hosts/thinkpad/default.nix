{ inputs, self, ... }:
let
  inherit (self.modules) nixos;
in
{
  flake.nixosConfigurations.thinkpad = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      nixos.base
      nixos.development
      nixos.workstation
      nixos.thinkpad
    ];
  };

  flake.modules.nixos.thinkpad = {
    home-manager.users.curtis.fleet.agents.mcp.groups = [
      "shared"
      "work"
      "personal"
    ];
    networking.hostName = "thinkpad";
    imports = [
      nixos.root-rotation
      inputs.disko.nixosModules.disko
      ./_hardware/configuration.nix
      ./_hardware/disko.nix
    ];
  };
}
