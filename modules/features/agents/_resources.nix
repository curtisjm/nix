{
  root,
  upstreams,
  bin,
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
    removeAttrs (builtins.readDir root) [
      "skills"
      "evals"
    ]
  );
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
    ];
    file = {
      ".local/share/agents".source = tree;
    }
    // entries "${config.programs.claude-code.configDir}/skills"
    # T3's isolated Antigravity profile shares this directory with the CLI.
    // entries ".gemini/config/skills";
  };
  programs.codex.skills = skills;
}
