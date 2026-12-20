{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.settings = {
    config.input = {
      kb_layout = "us";
      repeat_rate = 50;
      repeat_delay = 300;
      scroll_factor = 0.8;
      touchpad = {
        natural_scroll = true;
        scroll_factor = 0.65;
        clickfinger_behavior = true;
      };
    };
    device = {
      name = "tpps/2-elan-trackpoint";
      sensitivity = -0.65;
    };
  };
}
