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
    fleet.ssh.publicKeys.office-server = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB4+3vMclkVKrRKQY4bq3XS+V22MONDSbz5QQQI+zjv/";
    imports = [
      inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x1-13th-gen
      nixos.laptop-power
      nixos.root-rotation
      nixos.secure-boot
      inputs.disko.nixosModules.disko
      ./_hardware/configuration.nix
      ./_hardware/disko.nix
    ];
  };
}
