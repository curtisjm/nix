{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.settings = {
    config.input = {
      kb_layout = "us";
      repeat_rate = 50;
      repeat_delay = 300;
      scroll_factor = 0.8;
      touchpad = {
        natural_scroll = true;
        scroll_factor = 0.5;
        clickfinger_behavior = true;
      };
    };
    device = [
      {
        name = "tpps/2-elan-trackpoint";
        accel_profile = "flat";
        sensitivity = -0.25;
      }
      {
        name = "keychron-keychron-ultra-link-8k";
        accel_profile = "flat";
        sensitivity = -0.15;
        scroll_factor = 1.5;
      }
    ];
  };
}
