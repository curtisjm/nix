{ inputs, self, ... }:
{
  flake.modules.homeManager.neovim =
    { pkgs, ... }:
    {
      home.packages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.neovim ];
      home.sessionVariables.EDITOR = "nvim";
    };

  perSystem =
    { system, pkgs, ... }:
    let
      editor = inputs.nixvim.lib.evalNixvim {
        inherit system;
        modules = [
          self.modules.generic.neovim
          { nixpkgs.source = inputs.nixpkgs; }
        ];
      };
      inherit (editor.config.build) package test;
    in
    {
      packages.neovim = package;
      checks.neovim = test;
      checks.neovim-workflow =
        pkgs.runCommand "neovim-workflow"
          {
            nativeBuildInputs = [
              package
              pkgs.rustfmt
              pkgs.prettier
            ];
          }
          ''
            export HOME=$TMPDIR/home
            export XDG_STATE_HOME=$HOME/.local/state
            mkdir -p "$HOME/project/nested" "$HOME/project/.git"
            cd "$HOME/project/nested"
            SSH_CONNECTION=fixture nvim --headless -i NONE -c 'luafile ${./workflow.lua}' -c 'cquit 1'
            touch "$out"
          '';
    };
}
