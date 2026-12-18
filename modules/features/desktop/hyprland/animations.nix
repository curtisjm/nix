{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.settings.layer_rule = {
    name = "noctalia-animations";
    match.namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$";
    no_anim = true;
  };
}
