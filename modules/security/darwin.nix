{
  flake.modules.darwin.baseline = {
    networking.applicationFirewall.enable = true;
    system.defaults.loginwindow.GuestEnabled = false;
    security.pam.services.sudo_local.touchIdAuth = true;
  };
}
