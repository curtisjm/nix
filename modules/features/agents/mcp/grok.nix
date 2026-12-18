{ self, ... }:
{
  flake.modules.homeManager.agents.imports = [ self.modules.homeManager.grok ];
  flake.modules.homeManager.grok =
    { pkgs, fleetMcpServers, ... }:
    {
      home.file.".grok/config.toml".source = (pkgs.formats.toml { }).generate "grok-config.toml" {
        compat.claude = {
          agents = false;
          mcps = false;
        };
        compat.cursor.mcps = false;
        mcp_servers = removeAttrs fleetMcpServers [ "slack" ];
      };
    };
}
