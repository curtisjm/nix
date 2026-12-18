directory:
{ lib, ... }:
let
  shared = builtins.readFile (directory + "/shared.md");
  instructions =
    client:
    let
      addition = directory + "/${client}.md";
    in
    if builtins.pathExists addition then
      lib.removeSuffix "\n" shared + "\n\n" + builtins.readFile addition
    else
      shared;
in
{
  programs.claude-code.context = instructions "claude";
  programs.codex.context = instructions "codex";
  programs.antigravity-cli.context.GEMINI = instructions "antigravity";
  home.file.".grok/AGENTS.md".text = instructions "grok";

  # Grok's "agents" compatibility setting imports CLAUDE.md as a second global prompt.
  home.file.".grok/config.toml".text = ''
    [compat.claude]
    agents = false
  '';
}
