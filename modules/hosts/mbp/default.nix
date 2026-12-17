{ inputs, self, ... }:
let
  inherit (self.modules) darwin;
in
{
  flake.darwinConfigurations.mbp = inputs.nix-darwin.lib.darwinSystem {
    modules = [
      darwin.base
      darwin.development
      darwin.workstation
      darwin.mbp
    ];
  };

  flake.modules.darwin.mbp = {
    networking.hostName = "mbp";
    nixpkgs.hostPlatform = "aarch64-darwin";
  };
}
