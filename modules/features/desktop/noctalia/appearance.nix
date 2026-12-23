{
  flake.modules.homeManager.noctalia =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.fleet.theme;
      uiScale = 0.9;
      ansiColors =
        colors:
        lib.listToAttrs (
          lib.imap0 (i: name: lib.nameValuePair name (builtins.elemAt colors i)) [
            "black"
            "red"
            "green"
            "yellow"
            "blue"
            "magenta"
            "cyan"
            "white"
          ]
        );
      palette =
        r:
        builtins.toJSON {
          version = 2;
          # Noctalia requires a dark entry and reuses it when light is absent.
          dark = with r; {
            primary = accent;
            on_primary = bg;
            inherit secondary tertiary error;
            on_secondary = bg;
            on_tertiary = bg;
            on_error = bg;
            surface = bg;
            on_surface = fg;
            surface_container = raised;
            on_surface_variant = fg;
            outline_variant = border;
            hover = selection;
            on_hover = fg;
            terminal = {
              normal = ansiColors r.ansi;
              bright = ansiColors (lib.drop 8 r.ansi);
              background = bg;
              foreground = fg;
              cursor = fg;
              cursor_text = bg;
              selection_bg = selection;
              selection_fg = fg;
            };
          };
        };
    in
    {
      xdg.configFile = {
        "noctalia/fleet.toml".text = ''
          [include]
          files = ["${config.xdg.stateHome}/fleet/current/noctalia.toml"]
        '';
      }
      // lib.mapAttrs' (
        id: theme: lib.nameValuePair "noctalia/palettes/fleet-${id}.json" { text = palette theme.roles; }
      ) cfg.themes;
      home.packages = [
        (pkgs.writeShellScriptBin "fleet-picker" ''
          set -eu
          cli=${cfg.package}/bin/fleet-theme
          state=$("$cli" status | ${pkgs.jq}/bin/jq -r 'if .transparency then "On" else "Off" end')
          choice=$({ "$cli" list; echo "Transparency ($state)"; } | ${config.programs.noctalia.package}/bin/noctalia dmenu -p Theme)
          case "$choice" in
            "Transparency ($state)") "$cli" toggle ;;
            "") exit 0 ;;
            *) "$cli" select "$choice" ;;
          esac
        '')
      ];
      fleet.theme.apps.noctalia = {
        events = [
          "select"
          "toggle"
          "cycle"
        ];
        render =
          {
            name,
            surfaces,
            wallpaper,
            filename,
            appearance,
            ...
          }:
          {
            "noctalia.toml" = ''
              [theme]
              mode = "${appearance.mode}"
              source = "custom"
              custom_palette = "fleet-${name}"
              [shell]
              font_family = "${config.gtk.font.name}"
              corner_radius_scale = ${toString (appearance.rounding / 10.0)}
              [accessibility]
              ui_scale = ${toString uiScale}
              font_scale = 1.0
              [shell.panel]
              transparency_mode = "${surfaces.panel.mode}"
              border_width = ${toString appearance.borderSize}
              [bar.main]
              margin_ends = ${toString appearance.bar.margin}
              margin_edge = ${toString appearance.bar.margin}
              thickness = ${toString (builtins.floor (appearance.bar.thickness * uiScale + 0.5))}
              border_width = ${toString (appearance.bar.borderSize or appearance.borderSize)}
              ${lib.concatStringsSep "\n" (
                lib.mapAttrsToList (key: value: "${key} = ${builtins.toJSON value}") (appearance.bar.widgets or { })
              )}
              radius = ${toString appearance.rounding}
              capsule_radius = ${toString appearance.rounding}
              background_opacity = ${toString surfaces.bar.opacity}
              compositor_blur = ${lib.boolToString surfaces.bar.blur}
              [dock]
              radius = ${toString appearance.rounding}
              background_opacity = ${toString surfaces.dock.opacity}
              compositor_blur = ${lib.boolToString surfaces.dock.blur}
              [notification]
              background_opacity = ${toString surfaces.notification.opacity}
              [osd]
              background_opacity = ${toString surfaces.osd.opacity}
              [wallpaper.default]
              path = "${config.xdg.dataHome}/fleet/themes/${name}/true/${wallpaper}/${filename}"
            '';
          };
        reload = ''
          if [ -z "''${WAYLAND_DISPLAY:-}" ]; then
            echo "noctalia: next launch" >&2
            exit 0
          fi
          noctalia=${config.programs.noctalia.package}/bin/noctalia
          "$noctalia" msg config-reload
          ${pkgs.python3}/bin/python3 ${./check-theme.py} "$noctalia" "$1/noctalia.toml"
        '';
      };
    };
}
