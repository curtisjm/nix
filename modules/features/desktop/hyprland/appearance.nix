{
  flake.modules.homeManager.hyprland =
    {
      pkgs,
      lib,
      ...
    }:
    {
      wayland.windowManager.hyprland.extraLuaFiles.fleet = builtins.readFile ./fleet.lua;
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
            "hyprland.lua" =
              "return "
              + lib.generators.toLua { } {
                inherit (appearance)
                  gaps
                  rounding
                  animations
                  borderSize
                  ;
                blur = appearance.blur // {
                  enabled = surfaces.windows.blur;
                };
                accent = lib.removePrefix "#" roles.accent;
                border = lib.removePrefix "#" roles.border;
                inherit (surfaces)
                  active
                  inactive
                  fullscreen
                  bar
                  dock
                  ;
                blurPanels = surfaces.panel.mode != "solid";
                blurNotifications = surfaces.notification.opacity < 1;
              };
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
