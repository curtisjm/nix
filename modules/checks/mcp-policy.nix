{ self, lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      hosts = self.nixosConfigurations // self.darwinConfigurations;
      native = lib.filterAttrs (_: host: host.pkgs.stdenv.hostPlatform.system == system) hosts;
      files =
        host:
        let
          hm = host.config.home-manager.users.curtis;
          claude = hm.programs.claude-code.configDir;
          source =
            path:
            let
              file = hm.home.file.${path} or null;
            in
            if file != null && file.enable then file.source else null;
        in
        lib.asserts.checkAssertWarn hm.assertions [ ] {
          inherit (hm.fleet.agents.mcp) groups include exclude;
          requirements = host.config.environment.etc."codex/requirements.toml".source;
          codex = source ".codex/config.toml";
          grok = source ".grok/config.toml";
          claudeSettings = source "${claude}/settings.json";
          claudePlugin = source "${claude}/skills/claude-code-home-manager";
          antigravity = source ".gemini/config/mcp_config.json";
        };
      fixture =
        groups: include: exclude:
        files (
          self.nixosConfigurations.thinkpad.extendModules {
            modules = [
              {
                home-manager.users.curtis.fleet.agents.mcp = {
                  groups = lib.mkForce groups;
                  include = lib.mkForce include;
                  exclude = lib.mkForce exclude;
                };
              }
            ];
          }
        );
      cases =
        lib.mapAttrs (_: files) native
        // lib.optionalAttrs (native ? thinkpad) {
          shared-default = fixture [ ] [ "asana" "asana" "vercel" ] [ "vercel" ];
          exclude-wins = fixture [ "personal" ] [ "linear" "convex" "asana" ] [ "linear" "convex" ];
        };
    in
    {
      checks.mcp-policy =
        pkgs.runCommand "mcp-policy"
          {
            manifest = pkgs.writeText "mcp-policy.json" (builtins.toJSON cases);
          }
          ''
            ${lib.getExe pkgs.python3} ${./mcp-policy.py} "$manifest"
            touch "$out"
          '';
    };
}
