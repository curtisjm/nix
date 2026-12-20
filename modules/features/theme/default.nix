{
  flake.modules.homeManager.theme =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib) types mkOption;
      cfg = config.fleet.theme;
    in
    {
      options.fleet.theme = {
        default = mkOption {
          type = types.str;
          default = "tokyo-night-moon";
        };
        themes = mkOption {
          type = types.attrsOf types.raw;
          default = import ../../../themes { inherit pkgs; };
        };
        apps = mkOption {
          default = { };
          type = types.attrsOf (
            types.submodule {
              options = {
                render = mkOption { type = types.functionTo (types.attrsOf types.str); };
                reload = mkOption {
                  type = types.lines;
                  default = "";
                };
                events = mkOption {
                  type = types.listOf (
                    types.enum [
                      "select"
                      "toggle"
                      "cycle"
                    ]
                  );
                  default = [ "select" ];
                };
              };
            }
          );
        };
        package = mkOption {
          type = types.package;
          readOnly = true;
          default = pkgs.writeScriptBin "fleet-theme" ''
            #!${pkgs.python3}/bin/python3 -I
            ${builtins.readFile ./_lib/switch.py}
          '';
        };
      };
      config = {
        xdg.dataFile."fleet/themes".source = import ./_lib/catalog.nix {
          inherit pkgs;
          inherit (cfg) themes apps default;
        };
        home.packages = [ cfg.package ];
        home.activation.fleetTheme = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
          run ${cfg.package}/bin/fleet-theme restore || [ "$?" -eq 3 ]
        '';
      };
    };
}
