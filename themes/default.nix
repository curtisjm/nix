{ pkgs }:
let
  inherit (pkgs) lib;
  defaults = {
    font = "JetBrainsMono Nerd Font";
    size = 12;
    rounding = 10;
    gaps = 6;
    animations = true;
    surfaces = {
      active.opacity = 0.98;
      inactive.opacity = 0.94;
      fullscreen.opacity = 1.0;
      ghostty.opacity = 0.90;
      bar = {
        opacity = 0.88;
        blur = true;
      };
      dock = {
        opacity = 0.85;
        blur = true;
      };
      notification.opacity = 0.96;
      osd.opacity = 1.0;
      windows.blur = true;
      panel.mode = "soft";
    };
  };
  family =
    id: theme: variants:
    lib.mapAttrs (
      name: overrides:
      theme
      // {
        inherit name;
        wallpapers = import ./wallpapers.nix {
          inherit pkgs;
          inherit (theme) roles;
        };
        appearance = lib.recursiveUpdate (lib.recursiveUpdate defaults theme.appearance) overrides;
      }
    ) ({ ${id} = { }; } // variants);
in
family "tokyo-night-moon" (import ./tokyo-night-moon) { }
// family "everforest" (import ./everforest) { }
