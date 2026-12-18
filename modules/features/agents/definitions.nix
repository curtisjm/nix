{ lib, ... }:
let
  definitions = import ./_definitions.nix lib;
  forClient = client: lib.filterAttrs (_: definition: builtins.hasAttr client definition) definitions;
in
{
  flake.modules.homeManager.agents = { pkgs, ... }: {
    programs.claude-code.agents = lib.mapAttrs (name: definition: ''
      ---
      name: ${name}
      description: ${builtins.toJSON definition.description}
      ${lib.optionalString (definition.claude ? model) "model: ${definition.claude.model}"}
      ---
      ${builtins.readFile definition.prompt}
    '') (forClient "claude");

    home.file = lib.mapAttrs' (
      name: definition:
      lib.nameValuePair ".codex/agents/${name}.toml" {
        source = (pkgs.formats.toml { }).generate "${name}.toml" {
          inherit name;
          inherit (definition) description;
          developer_instructions = builtins.readFile definition.prompt;
        };
      }
    ) (forClient "codex");
  };
}
