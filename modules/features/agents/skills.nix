{ inputs, ... }:
{
  flake.modules.homeManager.agents = { pkgs, ... }: {
    home.packages = [ inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.plannotator ];
    imports = [
      (import ./_resources.nix {
        root = ../../../agents;
        bin = pkgs.callPackage ./_helpers.nix { src = ../../../agents/bin; };
        upstreams = {
          pstack = {
            root = "${inputs.cursor-plugins}/pstack/skills";
            names = [
              "architect"
              "bro"
              "in-your-own-words"
              "sharpen"
            ];
          };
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
      })
    ];
  };
}
