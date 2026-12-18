{
  flake.modules.nixos.laptop-power = {
    services = {
      tuned.enable = true;
      upower.enable = true;
      logind.settings.Login = {
        HandleLidSwitch = "suspend";
        HandleLidSwitchExternalPower = "suspend";
        HandleLidSwitchDocked = "ignore";
      };
    };
    systemd.sleep.settings.Sleep.AllowHibernation = false;
  };
}
