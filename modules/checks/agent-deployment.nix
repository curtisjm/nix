{
  inputs,
  lib,
  self,
  ...
}:
{
  perSystem =
    { pkgs, system, ... }:
    let
      host =
        if pkgs.stdenv.hostPlatform.isDarwin then
          self.darwinConfigurations.mbp
        else
          self.nixosConfigurations.office-server;
      files = host.config.home-manager.users.curtis.home.file;
      rendered = lib.filterAttrs (
        _: file: builtins.match "[.](claude|codex)/agents/.*" file.target != null
      ) files;
      fixtures = ./_agent-fixtures;
      vendor = {
        root = fixtures + "/vendor";
        names = [ "selected" ];
      };
      personal = fixtures + "/first/skills";
      discover =
        upstreams:
        import ../features/agents/_skills.nix {
          inherit lib personal upstreams;
        };
      rejected = upstreams: !(builtins.tryEval (builtins.attrNames (discover upstreams))).success;

      generation =
        root: upstreams: instructions:
        let
          home = inputs.home-manager.lib.homeManagerConfiguration {
            inherit pkgs;
            modules = [
              self.modules.homeManager.grok
              { _module.args.fleetMcpServers = import ../features/agents/mcp/_shared.nix; }
              (import ../features/agents/_instructions.nix instructions)
              (import ../features/agents/_resources.nix {
                inherit root upstreams;
                bin = root + "/bin";
              })
              {
                home = {
                  username = "fixture";
                  homeDirectory = "/home/fixture";
                  stateVersion = "26.11";
                };
                programs = lib.genAttrs [ "claude-code" "codex" "antigravity-cli" ] (_: {
                  enable = true;
                  package = null;
                });
              }
            ];
          };
          inherit (home) config;
        in
        pkgs.linkFarm "agent-generation" {
          inherit (config) home-files;
          home-path = config.home.path;
          install = pkgs.writeShellScript "install-fixture" ''
            set -e
            ${config.lib.bash.initHomeManagerLib}
            newGenPath=$1
            oldGenPath=$2
            ${config.home.activation.checkLinkTargets.data}
            ${config.home.activation.linkGeneration.data}
          '';
        };
    in
    {
      checks.agent-deployment =
        assert builtins.attrNames (discover { }) == [ "personal" ];
        assert
          builtins.attrNames (discover {
            inherit vendor;
          }) == [
            "personal"
            "selected"
          ];
        assert
          (discover { inherit vendor; }).selected == builtins.path {
            path = vendor.root + "/selected";
            name = "selected";
          };
        assert rejected {
          missing = vendor // {
            names = [ "absent" ];
          };
        };
        assert rejected {
          incomplete = {
            root = fixtures + "/first";
            names = [ "bin" ];
          };
        };
        assert rejected {
          collision = {
            root = personal;
            names = [ "personal" ];
          };
        };
        assert rejected {
          inherit vendor;
          other = vendor;
        };
        assert rejected {
          repeated = vendor // {
            names = [
              "selected"
              "selected"
            ];
          };
        };
        assert rejected {
          traversal = vendor // {
            names = [ "../first/skills/personal" ];
          };
        };
        pkgs.runCommand "agent-deployment"
          {
            nativeBuildInputs = [
              pkgs.gettext
              pkgs.diffutils
              pkgs.findutils
              pkgs.jq
              inputs.llm-agents.packages.${system}.grok
            ];
            definitions = pkgs.writeText "definitions.json" (
              builtins.toJSON (import ../features/agents/_definitions.nix lib)
            );
            clients = pkgs.linkFarm "client-definitions" (
              lib.mapAttrsToList (_: file: {
                name = file.target;
                path = file.source;
              }) rendered
            );
            resources = files.".local/share/agents".source;
            first = generation (fixtures + "/first") { inherit vendor; } (fixtures + "/first/instructions");
            second = generation (fixtures + "/second") { } (fixtures + "/second/instructions");
            claudeOnly = generation (fixtures + "/second") { } (fixtures + "/claude-only");
            allClients = generation (fixtures + "/second") { } (fixtures + "/all-clients");
          }
          ''
            ${lib.getExe (pkgs.python3.withPackages (ps: [ ps.pyyaml ]))} ${./agent-definitions.py}
            bash ${./agent-deployment.sh}
            touch "$out"
          '';
    };
}
