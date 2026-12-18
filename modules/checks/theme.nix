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
      laptop = if pkgs.stdenv.hostPlatform.isDarwin then host else self.nixosConfigurations.thinkpad;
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
            reading = laptop.config.home-manager.users.curtis.xdg.dataFile."fleet/themes".source;
            inherit rollback;
          }
          ''
            for variant in "$reading"/*/{true,false}/*; do
              grep -q -- '--background-primary: #' "$variant/obsidian.css" || exit 1
              ${pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
                grep -q '^set default-bg "#' "$variant/zathurarc" || exit 1
              ''}
            done
            bash ${./theme.sh}
            touch "$out"
          '';
    };
}
