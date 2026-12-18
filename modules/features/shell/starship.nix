{
  flake.modules.homeManager.shell =
    { config, lib, ... }:
    let
      colors = [
        "black"
        "red"
        "green"
        "yellow"
        "blue"
        "purple"
        "cyan"
        "white"
      ];
      names = colors ++ map (name: "bright-${name}") colors;
    in
    {
      programs.starship = {
        enable = true;
        configPath = "${config.xdg.stateHome}/fleet/current/starship.toml";
      };
      fleet.theme.apps.starship = {
        render = { roles, ... }: {
          "starship.toml" = ''
            palette = "fleet"

            [palettes.fleet]
            ${lib.concatStringsSep "\n" (
              lib.zipListsWith (name: color: ''${name} = "${color}"'') names roles.ansi
            )}

            [directory]
            style = "bold ${roles.accent}"

            [character]
            error_symbol = "[❯](bold ${roles.error})"
          '';
        };
        reload = ''echo "starship: next prompt" >&2'';
      };
    };
}
