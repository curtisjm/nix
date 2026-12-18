{
  root,
  upstreams,
  llm-agents ? null,
}:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  skills = import ./_skills.nix {
    inherit lib upstreams;
    personal = root + "/skills";
  };
  shared = lib.mapAttrs (name: _: root + "/${name}") (
    removeAttrs (builtins.readDir root) [ "skills" ]
  );
  plannotator = llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.plannotator;
  bin =
    if llm-agents == null then
      shared.bin
    else
      pkgs.callPackage ./_helpers.nix {
        inherit plannotator;
        src = shared.bin;
      };
  tree = pkgs.linkFarm "agent-resources" (
    shared
    // {
      inherit bin;
      skills = pkgs.linkFarm "agent-skills" skills;
    }
  );

  # Own each skill directory as a unit. Recursive links could merge into a user's skill.
  entries =
    directory:
    lib.mapAttrs' (name: source: lib.nameValuePair "${directory}/${name}" { inherit source; }) skills;
in
{
  home = {
    packages = [
      (pkgs.linkFarm "agent-helpers" { inherit bin; })
    ]
    ++ lib.optional (llm-agents != null) plannotator;
    file = {
      ".local/share/agents".source = tree;
    }
    // entries "${config.programs.claude-code.configDir}/skills"
    # T3's isolated Antigravity profile shares this directory with the CLI.
    // entries ".gemini/config/skills";
  };
  programs.codex.skills = skills;
}
