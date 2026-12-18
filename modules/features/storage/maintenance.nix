{ lib, ... }:
let
  retention = [
    "--keep"
    "5"
    "--no-gcroots"
  ];
in
{
  flake.modules.nixos.maintenance = {
    environment.persistence."/persist".directories = [ "/var/lib/systemd/timers" ];
    programs.nh = {
      enable = true;
      clean = {
        enable = true;
        dates = "weekly";
        extraArgs = lib.concatStringsSep " " retention;
      };
    };
    nix.gc.automatic = false;
  };

  flake.modules.darwin.maintenance = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.nh ];
    launchd.daemons.nh-clean.serviceConfig = {
      ProgramArguments = [
        (lib.getExe pkgs.nh)
        "clean"
        "all"
      ]
      ++ retention;
      StandardErrorPath = "/var/log/nh-clean.err";
      EnvironmentVariables.PATH = "/nix/var/nix/profiles/default/bin:/usr/bin:/bin:/usr/sbin:/sbin";
      StartCalendarInterval = [
        {
          Weekday = 1;
          Hour = 3;
          Minute = 0;
        }
      ];
    };
  };
}
