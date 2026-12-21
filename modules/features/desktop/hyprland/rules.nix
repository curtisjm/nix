{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.settings.window_rule = [
    {
      name = "helium-activation";
      match.class = "^helium$";
      focus_on_activate = true;
    }
    {
      name = "dropdown-terminal";
      match.class = "^com[.]mitchellh[.]ghostty[.]Dropdown$";
      workspace = "special:dropdown";
      float = true;
      size = "monitor_w*0.94 monitor_h*0.48";
      move = "monitor_w*0.03 20";
    }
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
