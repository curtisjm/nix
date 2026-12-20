{ inputs, ... }:
{
  flake.modules.nixos.noctalia = { pkgs, ... }: {
    fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
    services.gnome.gnome-keyring.enable = true;
    xdg.sounds.enable = true;
  };

  flake.modules.homeManager.noctalia =
    { pkgs, ... }:
    {
      programs.noctalia = {
        enable = true;
        package = inputs.noctalia-pkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.noctalia;
        systemd.enable = true;
        settings.shell = {
          animation.enabled = true;
          polkit_agent = true;
          setup_wizard_enabled = false;
          launch_apps_as_systemd_services = true;
        };
      };
    };
}
