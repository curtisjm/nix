{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.settings.window_rule = [
    {
      name = "shell-settings";
      match.class = "^dev[.]noctalia[.]Noctalia$";
      float = true;
      size = "monitor_w*0.56 monitor_h*0.85";
    }
    {
      name = "ignore-maximize";
      match.class = ".*";
      suppress_event = "maximize";
    }
  ];
}
