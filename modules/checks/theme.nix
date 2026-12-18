{ self, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      host =
        if pkgs.stdenv.hostPlatform.isDarwin then
          self.darwinConfigurations.mbp
        else
          self.nixosConfigurations.office-server;
      home = host.config.home-manager.users.curtis;
      cfg = home.fleet.theme;
      rollback = import ../features/theme/_lib/catalog.nix {
        inherit pkgs;
        inherit (cfg) default;
        themes = {
          one-dark = pkgs.lib.recursiveUpdate cfg.themes.one-dark { editor.palette.fg = "#aaffcc"; };
          rose-pine-main = pkgs.lib.recursiveUpdate cfg.themes.rose-pine-main {
            editor.palette.text = "#aaffcc";
          };
          tokyo-night-moon = pkgs.lib.recursiveUpdate cfg.themes.tokyo-night-moon {
            editor.palette = {
              bg_visual = "#334455";
              bg_dark = "#112233";
              blue = "#91bbff";
            };
          };
        };
        apps = {
          inherit (cfg.apps) neovim;
          probe = {
            events = [ ];
            reload = ":";
            render = theme: { "surfaces.json" = builtins.toJSON theme.surfaces; };
          };
        };
      };
    in
    {
      checks.theme-catalog =
        pkgs.runCommand "theme-catalog-check"
          {
            nativeBuildInputs = [
              cfg.package
              self.packages.${system}.neovim
              pkgs.jq
            ];
            catalog = home.xdg.dataFile."fleet/themes".source;
            inherit rollback;
          }
          ''
            bash ${./theme.sh}
            touch "$out"
          '';
    };
}
