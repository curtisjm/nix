{ inputs, ... }:
{
  flake.modules.homeManager.agents = { pkgs, lib, ... }: {
    assertions = [
      {
        assertion = pkgs.tlaplus.version == "1.7.4";
        message = "Check the statechart runner against the new TLC output before changing its pinned version.";
      }
    ];
    home.packages = [
      (pkgs.writeShellApplication {
        name = "statechart";
        runtimeEnv = {
          TLA2TOOLS = "${pkgs.tlaplus.src}";
          JAVA = "${pkgs.jre_headless}/bin/java";
        };
        text = ''
          exec ${lib.getExe pkgs.nodejs} --disable-warning=ExperimentalWarning \
            ${inputs.cursor-plugins}/pstack/skills/statechart/scripts/statechart.ts "$@"
        '';
      })
    ];
  };
}
