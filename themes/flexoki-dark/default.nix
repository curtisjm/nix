let
  p = import ./palette.nix;
  roles = with p; {
    bg = black;
    fg = base200;
    accent = cyan-400;
    secondary = orange-400;
    tertiary = purple-400;
    error = red-400;
    border = base700;
    raised = base950;
    selection = base850;
    ansi = [
      base950
      red-600
      green-600
      yellow-600
      blue-600
      magenta-600
      cyan-600
      base200
      base500
      red-400
      green-400
      yellow-400
      blue-400
      magenta-400
      cyan-400
      paper
    ];
  };
in
{
  inherit roles;
  palette = p;
  editor = {
    colorscheme = "flexoki-dark";
    normal = { inherit (roles) bg fg; };
  };
  wallpapers = {
    primary = ./village.jpg;
    secondary = ./berries.jpg;
  };
  appearance = {
    rounding = 2;
    gaps = 5;
    borderSize = 1;
    animations = false;
    bar.thickness = 32;
    surfaces = {
      active.opacity = 1.00;
      inactive.opacity = 1.00;
      ghostty.opacity = 1.00;
      bar.opacity = 1.00;
      dock.opacity = 1.00;
      windows.blur = false;
      bar.blur = false;
      dock.blur = false;
      panel.mode = "solid";
      notification.opacity = 1.0;
    };
  };
}
