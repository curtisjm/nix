{ lib, ... }:
let
  spaceKeys = lib.stringToCharacters "1234tbcionvadfeg";
  spaceBindings = lib.imap1 (index: key: ''
    alt - ${key} : yabai -m space --focus ${toString index}
    shift + alt - ${key} : yabai -m window --space ${toString index}
  '') spaceKeys;
in
{
  flake.modules.darwin.workstation =
    { config, ... }:
    {
      services.yabai = {
        enable = true;
        enableScriptingAddition = true;
        config = {
          layout = "bsp";
          window_animation_duration = "0.0";
          window_placement = "second_child";
          top_padding = 5;
          bottom_padding = 20;
          left_padding = 20;
          right_padding = 20;
          window_gap = 20;
          auto_balance = "off";
          split_ratio = "0.5";
          mouse_modifier = "alt";
          mouse_action1 = "move";
          mouse_action2 = "resize";
          window_shadow = "float";
          window_opacity = "off";
          active_window_opacity = "1.0";
        };
        extraConfig = ''
          # nix-darwin loads the addition at startup. Use its exact sudoers path on Dock restart.
          yabai -m signal --add label=dock_did_restart event=dock_did_restart \
            action="sudo -n ${config.services.yabai.package}/bin/yabai --load-sa"
          yabai -m rule --add label=float_utility_apps \
            app="^(Calculator|Software Update|Dictionary|VLC|System Preferences|System Settings|zoom.us|Photo Booth|Archive Utility|Python|App Store)$" manage=off
        '';
      };

      services.skhd = {
        enable = true;
        skhdConfig = ''
          alt - h : yabai -m window --focus west
          alt - j : yabai -m window --focus south
          alt - k : yabai -m window --focus north
          alt - l : yabai -m window --focus east

          shift + alt - h : yabai -m window --warp west
          shift + alt - j : yabai -m window --warp south
          shift + alt - k : yabai -m window --warp north
          shift + alt - l : yabai -m window --warp east

          ctrl + alt - h : yabai -m display --focus west
          ctrl + alt - l : yabai -m display --focus east
          shift + alt - up : yabai -m window --grid 1:1:0:0:1:1
          shift + alt - r : yabai -m space --rotate 270
          ctrl + alt - y : yabai -m space --mirror y-axis
          shift + alt - x : yabai -m space --mirror x-axis
          shift + alt - z : yabai -m window --toggle float --grid 4:4:1:1:2:2
          alt - z : yabai -m window --toggle float --grid 4:4:1:1:2:2
          alt - w : yabai -m window --toggle sticky --toggle pip
          shift + alt - w : yabai -m space --balance

          ${lib.concatStrings spaceBindings}
          shift + alt - y : launchctl kickstart -k "gui/''${UID}/org.nixos.yabai"
          shift + alt - s : launchctl kickstart -k "gui/''${UID}/org.nixos.skhd"
          alt - 0 : open -na "Claude"
        '';
      };
    };
}
