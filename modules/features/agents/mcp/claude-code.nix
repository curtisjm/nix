{ inputs, ... }:
{
  flake.modules.homeManager.agents =
    {
      config,
      pkgs,
      fleetMcpServers,
      lib,
      ...
    }:
    let
      cfg = config.programs.claude-code;
      servers = lib.mapAttrs (
        name: server:
        server
        // lib.optionalAttrs (name == "slack") {
          # Public plugin metadata from https://docs.slack.dev/ai/slack-mcp-server/connect-to-claude/
          oauth = {
            clientId = "1601185624273.8899143856786";
            callbackPort = 3118;
          };
        }
      ) fleetMcpServers;
    in
    {
      programs.claude-code = {
        enable = true;
        package = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code;
        mutableSettings = false;
        enableMcpIntegration = false;
        settings = {
          disableClaudeAiConnectors = true;
          syncClaudeAiPlugins = false;
        };
        mcpServers = servers;
      };

      assertions = [
        {
          assertion =
            cfg.mcpServers == servers
            && cfg.settings.disableClaudeAiConnectors
            && !cfg.settings.syncClaudeAiPlugins
            && !cfg.enableMcpIntegration
            && !cfg.mutableSettings
            && cfg.plugins == { }
            && (cfg.settings.enabledPlugins or { }) == { }
            && !(cfg.settings ? mcpServers);
          message = "Claude Code MCP registrations must come only from fleet.agents.mcp, with connector and plugin sync disabled.";
        }
      ];
    };
}
