let
  shared = builtins.readFile ../../../agents/instructions/shared.md;
in
{
  flake.modules.homeManager.agents = {
    programs.claude-code.context = shared;
    programs.codex.context = shared;
  };
}
