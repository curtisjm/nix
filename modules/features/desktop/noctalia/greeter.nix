{
  flake.modules.nixos.noctalia = {
    services.displayManager.noctalia-greeter = {
      enable = true;
      passwordlessSyncUsers = [ "curtis" ];
      settings.session.default = "Hyprland";
    };
    environment.persistence."/persist".directories = [
      {
        directory = "/var/lib/noctalia-greeter";
        user = "greeter";
        group = "greeter";
        mode = "0750";
      }
    ];
    systemd.services.greetd.unitConfig = {
      RequiresMountsFor = [
        "/persist"
        "/var/lib/noctalia-greeter"
      ];
      AssertPathIsMountPoint = [
        "/persist"
        "/var/lib/noctalia-greeter"
      ];
    };
  };

  flake.modules.homeManager.noctalia.programs.noctalia.settings.shell.greeter_sync.auto_sync = true;
}
