{ self, lib, ... }:
{
  perSystem =
    { system, ... }:
    let
      hosts = self.nixosConfigurations // self.darwinConfigurations;
      native = lib.filterAttrs (_: host: host.pkgs.stdenv.hostPlatform.system == system) hosts;
    in
    {
      checks = lib.mapAttrs' (
        name: host:
        lib.nameValuePair "home-${name}" host.config.home-manager.users.curtis.home.activationPackage
      ) native;
    };
}
