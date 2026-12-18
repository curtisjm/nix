{ inputs, ... }:
{
  flake.modules.homeManager.agents = import ./_resources.nix {
    inherit (inputs) llm-agents;
    root = ../../../agents;
    upstreams = {
      matt-engineering = {
        root = "${inputs.matt-skills}/skills/engineering";
        names = [
          "codebase-design"
          "domain-modeling"
        ];
      };
      matt-productivity = {
        root = "${inputs.matt-skills}/skills/productivity";
        names = [
          "grilling"
          "writing-for-agents"
        ];
      };
    };
  };
}
