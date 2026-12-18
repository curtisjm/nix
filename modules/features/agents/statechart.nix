{ inputs, ... }:
{
  flake.modules.homeManager.agents = { pkgs, lib, ... }: {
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
