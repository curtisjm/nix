{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.settings = {
    config.gestures.workspace_swipe_create_new = false;
    gesture = {
      fingers = 3;
      direction = "horizontal";
      action = "workspace";
    };
  };
}
