{ inputs, ... }:
{
  flake.modules = {
    homeManager.agents =
      { pkgs, ... }:
      let
        agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      in
      {
        fleet.theme.apps.t3 = {
          render = { roles, ... }: {
            "fleet.json" = builtins.toJSON {
              name = "Fleet";
              appearance = "dark";
              canvas = roles.bg;
              inherit (roles) accent;
              colors = {
                inherit (roles) error;
                text = roles.fg;
                messageForeground = roles.fg;
                codeForeground = roles.fg;
                sidebar = roles.bg;
                sidebarForeground = roles.fg;
                sidebarRowSelected = roles.raised;
                terminalBackground = roles.bg;
                terminalForeground = roles.fg;
                terminalSelection = roles.selection;
              };
            };
          };
          reload = ''
            export PATH=${pkgs.coreutils}/bin
            dir="''${T3CODE_HOME:-$HOME/.t3}/userdata/themes"
            mkdir -p "$dir"
            tmp=$(mktemp "$dir/.fleet.XXXXXX")
            trap 'rm -f "$tmp"' EXIT
            cat "$1/fleet.json" > "$tmp"
            mv -fT "$tmp" "$dir/fleet.json"
          '';
        };

        home.sessionVariables.AGY_CLI_DISABLE_AUTO_UPDATE = "true";
        programs.codex.settings.check_for_update_on_startup = false;
        programs.t3code = {
          enable = true;
          package = agents.t3code;
          mutableUserSettings = false;
          userSettings.enableProviderUpdateChecks = false;
        };
      };

    nixos.remote-server.home-manager.users.curtis =
      { config, ... }:
      {
        programs.t3code.server = {
          enable = true;
          extraArgs = [
            "--host"
            "127.0.0.1"
          ];
        };
        systemd.user.services.t3code.Service = {
          # Foreground serve prints a one-time pairing URL. Use t3 pair on demand.
          StandardOutput = "null";
          StandardError = "journal";
          Environment = [
            "PATH=${config.home.profileDirectory}/bin:/run/current-system/sw/bin"
            "AGY_CLI_DISABLE_AUTO_UPDATE=true"
          ];
        };
      };
  };
}
