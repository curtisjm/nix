{ self, ... }:
let
  profile.home-manager.users.curtis.imports = [ self.modules.homeManager.development ];
in
{
  flake.modules = {
    nixos.development = profile // {
      imports = [ self.modules.nixos.shell ];
    };
    darwin.development = profile;
    homeManager.development = {
      imports = [
        self.modules.homeManager.shell
        self.modules.homeManager.developmentTools
      ];
      programs.git.enable = true;
    };
  };
}
