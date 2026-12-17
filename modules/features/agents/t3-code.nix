{ inputs, ... }:
{
  flake.modules = {
    homeManager.agents =
      { pkgs, ... }:
      let
        agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      in
      {
        home.packages = [ agents.grok ];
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
