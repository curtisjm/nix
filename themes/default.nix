{ pkgs }:
let
  inherit (pkgs) lib;
  defaults = {
    font = "JetBrainsMono Nerd Font";
    size = 12;
    mode = "dark";
    rounding = 10;
    gaps = 6;
    borderSize = 2;
    blur = { };
    bar = {
      margin = 4;
      thickness = 34;
    };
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
        appearance = lib.recursiveUpdate (lib.recursiveUpdate defaults theme.appearance) overrides;
      }
    ) ({ ${id} = { }; } // variants);
in
family "tokyo-night-moon" (import ./tokyo-night-moon) { }
// family "everforest" (import ./everforest) { }
// family "ayu-dark" (import ./ayu-dark) { }
// family "catppuccin-mocha" (import ./catppuccin-mocha) { }
// family "flexoki-dark" (import ./flexoki-dark) { }
// family "gruvbox-dark" (import ./gruvbox-dark) { }
// family "hazy-peak" (import ./hazy-peak) { }
// family "kanagawa-wave" (import ./kanagawa-wave) { }
// family "nord" (import ./nord) { }
// family "one-dark" (import ./one-dark) { }
// family "rose-pine-main" (import ./rose-pine-main) { }
