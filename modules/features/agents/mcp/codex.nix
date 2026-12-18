{ inputs, ... }:
let
  policy.environment.etc."codex/requirements.toml".text = ''
    [features]
    apps = false
  '';
in
{
  flake.modules = {
    nixos.development = policy;
    darwin.development = policy;

    homeManager.agents =
      {
        config,
        pkgs,
        fleetMcpServers,
        lib,
        ...
      }:
      let
        cfg = config.programs.codex;
        # Slack requires a registered OAuth client and a secret in Codex's config.
        servers = removeAttrs fleetMcpServers [ "slack" ];
      in
      {
        programs.codex = {
          enable = true;
          package = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex;
          mutableSettings = false;
          enableMcpIntegration = false;
          settings = {
            features.apps = false;
            mcp_servers = servers;
          };
        };

        assertions = [
          {
            assertion =
              cfg.settings.mcp_servers == servers
              && !cfg.settings.features.apps
              && !cfg.enableMcpIntegration
              && !cfg.mutableSettings
              && cfg.plugins == [ ]
              && (cfg.settings.plugins or { }) == { }
              && !(cfg.settings ? profiles)
              && lib.all (
                profile: !(profile ? mcp_servers) && !(profile.features.apps or false) && !(profile ? plugins)
              ) (lib.attrValues cfg.profiles);
            message = "Codex MCP registrations must come only from fleet.agents.mcp, with account apps disabled.";
          }
        ];
      };
  };
}
