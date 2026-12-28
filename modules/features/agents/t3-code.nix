{ inputs, ... }:
let
  clientSettings = {
    sidebarProjectGroupingMode = "repository_path";
    notificationMode = "notifications";
    inAppNotificationsEnabled = true;
    diffIgnoreWhitespace = false;
  };
in
{
  flake.modules = {
    nixos.workstation.home-manager.users.curtis =
      { config, ... }:
      {
        programs.t3code.clientSettings = clientSettings // {
          fontFamilySans = config.gtk.font.name;
          fontSizeInterface = 16;
          fontFamilyCode = "JetBrainsMono Nerd Font";
          fontSizeCode = 14;
          fontFamilyTerminal = "JetBrainsMono Nerd Font";
          fontSizeTerminal = 14;
        };
      };
    darwin.workstation.home-manager.users.curtis.programs.t3code = { inherit clientSettings; };

    homeManager.agents =
      { pkgs, ... }:
      let
        agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      in
      {
        fleet.theme.apps.t3 = {
          render = theme: {
            "fleet.json" = builtins.toJSON (import ./_t3-theme.nix pkgs.lib theme);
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
          userSettings = {
            enableProviderUpdateChecks = false;
            defaultThreadEnvMode = "local";
            defaultAutoPull = false;
            pullRequestMergeMethod = "squash";
            sidebarAutoSettleAfterDays = null;
            sidebarAutoSettleOnMerge = false;
          };
        };
      };

    nixos.remote-server.home-manager.users.curtis =
      { config, ... }:
      {
        programs.t3code.server = {
          enable = true;
          extraArgs = [
            "--host"
            "0.0.0.0"
            "--port"
            "3773"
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
