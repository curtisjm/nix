{
  flake.modules.nixos.hyprland.programs.hyprland.enable = true;

  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland = {
    enable = true;
    package = null;
    portalPackage = null;
    configType = "lua";
    settings.config = {
      general = {
        border_size = 2;
        gaps_out = 10;
        resize_on_border = true;
      };
      dwindle.preserve_split = true;
      misc.disable_hyprland_logo = true;
    };
  };
}
