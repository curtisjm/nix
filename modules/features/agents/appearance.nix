{ inputs, ... }:
{
  flake.modules.homeManager.agents =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      link = name: config.lib.file.mkOutOfStoreSymlink "${config.xdg.stateHome}/fleet/current/${name}";
      syntax = import ../theme/_lib/syntax.nix lib;
      grok = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.grok;
    in
    {
      programs.codex.settings.tui.theme = "fleet";
      programs.claude-code.settings.theme = "custom:fleet";
      home = {
        file = {
          ".codex/themes/fleet.tmTheme".source = link "fleet.tmTheme";
          "${config.programs.claude-code.configDir}/themes/fleet.json".source = link "claude.json";
        };

        # Keep both upstream launchers and their argv[0] semantics. Explicit
        # theme overrides win, including those forwarded through SSH.
        packages = [
          (pkgs.symlinkJoin {
            name = "fleet-grok";
            paths = [ grok ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              for bin in grok agent; do
                wrapProgram "$out/bin/$bin" --run '
                  theme="''${XDG_STATE_HOME:-$HOME/.local/state}/fleet/current/grok.theme"
                  if [[ -z ''${GROK_THEME:-} && -z ''${LC_GROK_THEME:-} && -r $theme ]]; then
                    export GROK_THEME="$(< "$theme")"
                    if [[ $GROK_THEME == terminal ]]; then
                      export GROK_TERMINAL_THEME="''${GROK_TERMINAL_THEME:-1}"
                    fi
                  fi'
              done
            '';
          })
        ];
      };

      fleet.theme.apps = {
        codex = {
          render = theme: { "fleet.tmTheme" = (syntax theme).textmate; };
          reload = ''echo "codex: syntax and diffs on next launch" >&2'';
        };
        claude-code = {
          render =
            theme:
            let
              inherit (theme.roles)
                bg
                fg
                accent
                secondary
                tertiary
                border
                raised
                selection
                ansi
                error
                ;
            in
            {
              "claude.json" = builtins.toJSON {
                name = "Fleet";
                base = "dark";
                overrides = {
                  claude = accent;
                  text = fg;
                  inverseText = bg;
                  subtle = border;
                  suggestion = accent;
                  permission = secondary;
                  remember = tertiary;
                  success = builtins.elemAt ansi 2;
                  warning = builtins.elemAt ansi 3;
                  inherit error;
                  merged = secondary;
                  promptBorder = border;
                  planMode = tertiary;
                  autoAccept = secondary;
                  bashBorder = accent;
                  diffAdded = (syntax theme).added;
                  diffRemoved = (syntax theme).removed;
                  userMessageBackground = raised;
                  userMessageBackgroundHover = selection;
                  selectionBg = selection;
                  composerSidebarBackground = raised;
                };
              };
            };
          reload = ''echo "claude-code: next launch" >&2'';
        };
        grok = {
          render = theme: {
            "grok.theme" =
              {
                tokyo-night-moon = "tokyonight";
                gruvbox-dark = "gruvbox-dark-hard";
                rose-pine-main = "rose-pine-moon";
              }
              .${theme.name} or "terminal";
          };
          reload = ''echo "grok: next launch, minimal mode follows terminal colors" >&2'';
        };
      };
    };
}
