{
  flake.modules.nixos.hyprland.programs.hyprland.enable = true;

  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland = {
    enable = true;
    package = null;
    portalPackage = null;
    configType = "lua";
    extraLuaFiles = {
      displays = {
        autoLoad = false;
        content = builtins.readFile ./displays.lua;
      };
      workspaces = {
        autoLoad = false;
        content = builtins.readFile ./workspaces.lua;
      };
      "bindings.capture" = builtins.readFile ./bindings/capture.lua;
      "bindings.media" = builtins.readFile ./bindings/media.lua;
      "bindings.navigation" = builtins.readFile ./bindings/navigation.lua;
      "bindings.pin" = builtins.readFile ./bindings/pin.lua;
      "bindings.utilities" = builtins.readFile ./bindings/utilities.lua;
      "bindings.workspaces" = builtins.readFile ./bindings/workspaces.lua;
    };
    settings.config = {
      animations.enabled = true;
      general = {
        gaps_out = 10;
        resize_on_border = true;
      };
      dwindle = {
        preserve_split = true;
        force_split = 2;
      };
      misc.disable_hyprland_logo = true;
      render.cm_auto_hdr = 0;
    };
  };
}
