{
  inputs,
  lib,
  self,
  ...
}:
let
  inherit (inputs) deploy-rs;
  serverSystem = "x86_64-linux";
  client = { pkgs, ... }: {
    environment.systemPackages = [ deploy-rs.packages.${pkgs.stdenv.hostPlatform.system}.default ];
  };
in
{
  flake = {
    modules.nixos.workstation = client;
    modules.darwin.workstation = client;

    deploy.nodes = lib.genAttrs [ "office-server" "home-server" ] (hostname: {
      inherit hostname;
      sshUser = "curtis";
      remoteBuild = true;
      interactiveSudo = true;
      autoRollback = true;
      magicRollback = true;
      profiles.system = {
        user = "root";
        path = deploy-rs.lib.${serverSystem}.activate.nixos self.nixosConfigurations.${hostname};
      };
    });
  };

  perSystem =
    { system, ... }:
    let
      inherit (deploy-rs.lib.${system}) deployChecks;
      # Validate the same JSON without making server closures local build inputs.
      schema = builtins.fromJSON (builtins.unsafeDiscardStringContext (builtins.toJSON self.deploy));
    in
    {
      checks = {
        inherit (deployChecks schema) deploy-schema;
      }
      // lib.optionalAttrs (system == serverSystem) {
        inherit (deployChecks self.deploy) deploy-activate;
      };
    };
}
