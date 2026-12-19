{ self, ... }:
let
  profile.home-manager.users.curtis.imports = [
    self.modules.homeManager.development
    self.modules.homeManager.agents
  ];
in
{
  flake.modules = {
    nixos.development = profile // {
      imports = [
        self.modules.nixos.shell
        self.modules.nixos.containers
      ];
    };
    darwin.development = profile;
    homeManager.development = {
      imports = [
        self.modules.homeManager.shell
        self.modules.homeManager.theme
        self.modules.homeManager.developmentTools
        self.modules.homeManager.neovim
      ];
      programs.git.enable = true;
      home.sessionVariables.NH_FLAKE = "$HOME/nix";
    };
  };
}
