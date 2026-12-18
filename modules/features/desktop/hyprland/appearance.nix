{
  flake.modules.homeManager.hyprland =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    {
      wayland.windowManager.hyprland.extraLuaFiles.fleet = ''
        dofile("${config.xdg.stateHome}/fleet/current/hyprland.lua")
      '';
      fleet.theme.apps.hyprland = {
        events = [
          "select"
          "toggle"
        ];
        render =
          {
            appearance,
            surfaces,
            roles,
            ...
          }:
          {
            "hyprland.lua" = ''
              hl.config({
                general = {
                  gaps_in = ${toString appearance.gaps},
                  col = { active_border = "rgb(${lib.removePrefix "#" roles.accent})",
                          inactive_border = "rgb(${lib.removePrefix "#" roles.border})" },
                },
                decoration = {
                  rounding = ${toString appearance.rounding},
                  active_opacity = ${toString surfaces.active.opacity},
                  inactive_opacity = ${toString surfaces.inactive.opacity},
                  fullscreen_opacity = ${toString surfaces.fullscreen.opacity},
                  blur = { enabled = ${lib.boolToString surfaces.windows.blur} },
                },
                animations = { enabled = ${lib.boolToString appearance.animations} },
              })
              local function shell_layer(name, namespace, blur)
                hl.layer_rule({
                  name = name, match = { namespace = "^noctalia-" .. namespace .. "$" },
                  ignore_alpha = 0.5, blur = blur, blur_popups = blur,
                })
              end
              shell_layer("bar", "bar-.+", ${lib.boolToString surfaces.bar.blur})
              shell_layer("dock", "dock", ${lib.boolToString surfaces.dock.blur})
              shell_layer("panels", "(panel|attached-panel|window-switcher)", ${
                lib.boolToString (surfaces.panel.mode != "solid")
              })
              shell_layer("notifications", "notification", ${
                lib.boolToString (surfaces.notification.opacity < 1)
              })
              hl.window_rule({ name = "ghostty-opacity", match = { class = "^com[.]mitchellh[.]ghostty([.]Dropdown)?$" },
                               opacity = "1 override 1 override 1 override" })
            '';
          };
        reload = ''
          if [ -z "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
            echo "hyprland: next launch" >&2
            exit 0
          fi
          ${pkgs.hyprland}/bin/hyprctl reload
        '';
      };
    };
}
