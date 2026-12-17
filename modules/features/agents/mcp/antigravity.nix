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
      cfg = config.programs.antigravity-cli;
      # Neither Slack nor Vercel lists Antigravity CLI as a supported OAuth client.
      supported = removeAttrs fleetMcpServers [
        "slack"
        "vercel"
      ];
      servers = lib.mapAttrs (
        _: server: if server ? url then { serverUrl = server.url; } else server
      ) supported;
    in
    {
      programs.antigravity-cli = {
        enable = true;
        package = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli;
        mutableSettings = false;
        enableMcpIntegration = false;
        mcpServers = servers;
      };

      assertions = [
        {
          assertion =
            cfg.mcpServers == servers
            && !(cfg.settings ? mcpServers)
            && !cfg.enableMcpIntegration
            && !cfg.mutableSettings
            && !cfg.useLegacyGeminiConfig;
          message = "Antigravity CLI MCP registrations must come only from fleet.agents.mcp in the native configuration.";
        }
      ];
    };
}
