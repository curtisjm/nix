{
  flake.modules.homeManager.hyprland =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    {
      wayland.windowManager.hyprland.extraLuaFiles.fleet =
        let
          catalog = config.xdg.dataFile."fleet/themes".source;
          default = config.fleet.theme.default;
        in
        lib.replaceStrings [ "@defaultTheme@" ] [ "${catalog}/${default}/false/primary/hyprland.lua" ] (
          builtins.readFile ./fleet.lua
        );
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
            # Home Manager activation can run outside the graphical session.
            instance=$(${pkgs.hyprland}/bin/hyprctl instances -j | ${pkgs.jq}/bin/jq -r 'if length == 1 then .[0].instance else empty end')
            if [ -z "$instance" ]; then
              echo "hyprland: next launch" >&2
              exit 0
            fi
            export HYPRLAND_INSTANCE_SIGNATURE="$instance"
          fi
          ${pkgs.hyprland}/bin/hyprctl reload
        '';
      };
    };
}
