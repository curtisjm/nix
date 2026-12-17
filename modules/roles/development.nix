{ self, ... }:
let
  profile.home-manager.users.curtis.imports = [ self.modules.homeManager.development ];
in
{
  flake.modules = {
    nixos.development = profile;
    darwin.development = profile;
    homeManager.development = {
      programs.git.enable = true;
    };
  };
}
