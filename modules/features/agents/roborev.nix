{ self, lib, ... }:
let
  package = pkgs: self.packages.${pkgs.stdenv.hostPlatform.system}.roborev;
in
{
  perSystem = { pkgs, ... }: {
    packages.roborev = pkgs.callPackage ../../../packages/roborev { };
  };

  flake.modules = {
    homeManager.agents =
      { config, pkgs, ... }:
      let
        roborev = package pkgs;
        managed = lib.boolToString (config ? systemd.user.services.roborev);
      in
      {
        home.file.".roborev/config.toml".text = ''
          default_agent = "codex"
          server_addr = "127.0.0.1:7373"
          daemon_managed = ${managed}
        '';
        home.packages = [
          roborev
          (pkgs.writeShellApplication {
            name = "roborev-enroll";
            runtimeInputs = [
              roborev
              pkgs.git
              pkgs.gnugrep
              pkgs.jq
            ];
            runtimeEnv.ROBOREV_MANAGED = managed;
            text = builtins.readFile ./roborev-enroll.sh;
          })
        ];
      };

    nixos.remote-server.home-manager.users.curtis =
      { config, pkgs, ... }:
      {
        systemd.user.services.roborev = {
          Unit.Description = "Roborev review daemon";
          Service = {
            ExecStart = "${lib.getExe (package pkgs)} daemon run";
            Environment = [ "PATH=${config.home.profileDirectory}/bin:/run/current-system/sw/bin" ];
            Restart = "on-failure";
            RestartSec = 5;
          };
          Install.WantedBy = [ "default.target" ];
        };
      };
  };
}
