{
  flake.modules.homeManager.shell =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      current = "${config.xdg.stateHome}/fleet/current";
      link = name: config.lib.file.mkOutOfStoreSymlink "${current}/${name}";
      syntax = import ../theme/_lib/syntax.nix lib;
    in
    {
      # Home Manager builds bat's cache once per generation. Select by name
      # on each invocation so a switch never needs to rebuild that cache.
      programs.bat.themes = lib.mapAttrs' (
        id: theme:
        lib.nameValuePair "fleet-${id}" {
          src = pkgs.writeText "fleet-${id}.tmTheme" (syntax theme).textmate;
        }
      ) config.fleet.theme.themes;
      xdg.configFile."bat/config".source = link "bat.conf";

      home.sessionVariables.FZF_DEFAULT_OPTS_FILE = "${current}/fzf.opts";

      programs.btop = {
        enable = true;
        settings.color_theme = "fleet";
      };
      xdg.configFile."btop/themes/fleet.theme".source = link "btop.theme";

      fleet.theme.apps = {
        bat = {
          render = theme: { "bat.conf" = "--theme=fleet-${theme.name}\n"; };
          reload = ''echo "bat: next launch" >&2'';
        };
        fzf = {
          render = { roles, ... }: {
            "fzf.opts" = with roles; ''
              --color=fg:${fg},bg:${bg},hl:${accent},fg+:${fg},bg+:${selection},hl+:${tertiary}
              --color=info:${secondary},prompt:${accent},pointer:${accent},marker:${tertiary}
              --color=spinner:${secondary},header:${tertiary},border:${border},gutter:${bg}
            '';
          };
          reload = ''echo "fzf: next launch" >&2'';
        };
        btop = {
          render = { roles, ... }: {
            "btop.theme" = import ./_btop.nix lib roles;
          };
          reload = ''echo "btop: Ctrl+R to reload or next launch" >&2'';
        };
      };
    };
}
