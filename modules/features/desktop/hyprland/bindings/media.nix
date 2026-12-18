{
  flake.modules.homeManager.hyprland.wayland.windowManager.hyprland.extraLuaFiles."bindings.media" =
    ''
      local function media(key, action, description, repeatable)
        hl.bind("XF86" .. key, hl.dsp.exec_cmd("noctalia msg " .. action), {
          description = description, locked = true, repeating = repeatable or false,
        })
      end
      media("AudioRaiseVolume", "volume-up", "Raise volume", true)
      media("AudioLowerVolume", "volume-down", "Lower volume", true)
      media("AudioMute", "volume-mute", "Toggle mute")
      media("AudioMicMute", "mic-mute", "Toggle microphone mute")
      media("AudioPlay", "media toggle", "Play or pause")
      media("AudioPause", "media pause", "Pause playback")
      media("AudioNext", "media next", "Next track")
      media("AudioPrev", "media previous", "Previous track")
      media("MonBrightnessUp", "brightness-up", "Increase brightness", true)
      media("MonBrightnessDown", "brightness-down", "Decrease brightness", true)
    '';
}
