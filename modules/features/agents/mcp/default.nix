{ lib, ... }:
let
  catalog = {
    shared = import ./_shared.nix;
    work = import ./_work.nix;
    personal = import ./_personal.nix;
  };
  groups = builtins.attrNames catalog;
  namesIn = group: builtins.attrNames catalog.${group};
  servers = lib.concatMap namesIn groups;
  choices =
    names:
    lib.mkOption {
      type = lib.types.listOf (lib.types.enum names);
      default = [ ];
    };
in
assert lib.assertMsg (lib.allUnique servers)
  "Each fleet MCP server must belong to exactly one group.";
{
  flake.modules.homeManager.agents =
    { config, pkgs, ... }:
    let
      cfg = config.fleet.agents.mcp;
      requested = lib.concatMap namesIn ([ "shared" ] ++ cfg.groups) ++ cfg.include;
      selected = lib.subtractLists cfg.exclude (lib.unique requested);
      entries = lib.mergeAttrsList (lib.attrValues catalog);
    in
    {
      options.fleet.agents.mcp = {
        groups = choices groups;
        include = choices servers;
        exclude = choices servers;
      };

      config.home.packages = lib.optional (builtins.elem "convex" selected) pkgs.nodejs;
      config._module.args.fleetMcpServers = lib.genAttrs selected (name: entries.${name});
    };
}
