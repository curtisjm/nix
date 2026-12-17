{ inputs, self, ... }:
let
  inherit (self.modules) nixos;
in
{
  flake.nixosConfigurations.cm-server = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      nixos.base
      nixos.development
      nixos.remote-server
      nixos.cm-server
    ];
  };

  flake.modules.nixos.cm-server = {
    networking.hostName = "cm-server";
    imports = [ ./_hardware/configuration.nix ];
    services.qemuGuest.enable = true;
  };
}
