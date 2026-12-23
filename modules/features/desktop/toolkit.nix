{
  flake.modules.nixos.workstation.home-manager.users.curtis =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      buttonLayout = ":";
      icons = {
        name = "Adwaita";
        package = pkgs.adwaita-icon-theme;
      };
      colors = r: {
        inherit (r) accent error;
        accent_bg = r.accent;
        accent_fg = r.bg;
        window_bg = r.bg;
        window_fg = r.fg;
        view_bg = r.bg;
        view_fg = r.fg;
        headerbar_bg = r.raised;
        headerbar_fg = r.fg;
        sidebar_bg = r.raised;
        sidebar_fg = r.fg;
        popover_bg = r.raised;
        popover_fg = r.fg;
        dialog_bg = r.bg;
        dialog_fg = r.fg;
      };
      css = format: roles: lib.concatMapAttrsStringSep "\n" format (colors roles);
      themeName = id: "fleet-${id}-${config.fleet.theme.themes.${id}.appearance.mode}";
    in
    {
      dconf.settings."org/gnome/desktop/wm/preferences".button-layout = buttonLayout;
      fonts.fontconfig.defaultFonts.sansSerif = [ config.gtk.font.name ];
      gtk = {
        enable = true;
        iconTheme = icons;
        font = {
          name = "Inter";
          package = pkgs.inter;
          size = 11;
        };
        gtk3.extraConfig.gtk-decoration-layout = buttonLayout;
        gtk4.extraConfig.gtk-decoration-layout = buttonLayout;
        gtk4.extraCss = ''
          @import url("file://${config.xdg.stateHome}/fleet/current/gtk4.css");
        '';
      };
      home.pointerCursor = icons // {
        enable = true;
        size = 24;
        gtk.enable = true;
      };
      qt = {
        enable = true;
        platformTheme.name = "gtk3";
      };

      # A named theme change makes GTK 3 reload its provider in running clients.
      xdg.dataFile = lib.mapAttrs' (
        id: theme:
        lib.nameValuePair "themes/${themeName id}/gtk-3.0/gtk.css" {
          # adw-gtk3 uses white text on suggested buttons, even with pale accents.
          text = ''
            @import url("file://${pkgs.adw-gtk3}/share/themes/adw-gtk3${
              lib.optionalString (theme.appearance.mode == "dark") "-dark"
            }/gtk-3.0/gtk.css");
            ${css (key: value: "@define-color ${key}_color ${value};") theme.roles}
            button.suggested-action:not(.flat):not(:disabled) { color: @accent_fg_color; }
          '';
        }
      ) config.fleet.theme.themes;

      fleet.theme.apps.toolkit = {
        render = { name, roles, ... }: {
          "gtk-theme" = themeName name;
          "gtk4.css" = ''
            :root {
              ${css (key: value: "--${lib.replaceStrings [ "_" ] [ "-" ] key}-color: ${value};") roles}
            }
          '';
        };
        reload = ''
          session=()
          if [ -z "''${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
            export XDG_DATA_DIRS=${pkgs.dconf}/share:''${XDG_DATA_DIRS:-}
            session=(${pkgs.dbus}/bin/dbus-run-session --dbus-daemon=${pkgs.dbus}/bin/dbus-daemon \
              --config-file=${pkgs.dbus}/share/dbus-1/session.conf)
          fi
          theme=$(<"$1/gtk-theme")
          "''${session[@]}" ${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/gtk-theme "'$theme'"
          echo "libadwaita: next launch" >&2
        '';
      };
    };
}
