{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.extraLuaFiles."bindings.utilities" =
    ''
      local function launch(chord, description, command)
        hl.bind(chord, hl.dsp.exec_cmd(command), { description = description })
      end

      launch("SUPER + Return", "Open terminal", "ghostty")
      launch("SUPER + Space", "Search apps, windows and actions", "noctalia msg panel-toggle launcher")
      launch("SUPER + ALT + Space", "Open Control Center", "noctalia msg panel-toggle control-center")
      launch("SUPER + X", "Search clipboard", "noctalia msg panel-toggle clipboard")
      launch("SUPER + Escape", "Open session menu", "noctalia msg panel-toggle session")
      launch("SUPER + CTRL + SHIFT + L", "Lock screen", "noctalia msg session lock")
      launch("SUPER + CTRL + T", "Choose theme or toggle transparency", "fleet-picker")
      launch("SUPER + CTRL + W", "Next wallpaper", "fleet-theme cycle")
      launch("SUPER + comma", "Act on latest notification", "noctalia msg notification-invoke-latest")
      launch("SUPER + SHIFT + comma", "Dismiss notifications", "noctalia msg notification-clear-active")
      launch("SUPER + SHIFT + ALT + comma", "Notification history", "noctalia msg panel-open control-center notifications")
      launch("SUPER + CTRL + ALT + comma", "Toggle Do Not Disturb", "noctalia msg notification-dnd-toggle")
    '';
}
